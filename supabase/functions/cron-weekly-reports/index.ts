import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { corsHeadersFor, isOriginAllowed } from "../_shared/cors.ts";
import {
  buildReportHtml,
  buildWeeklyReport,
  getWeekBounds,
  sendReportEmail,
} from "../_shared/report_builder.ts";

Deno.serve(async (req: Request) => {
  const corsHeaders = corsHeadersFor(req);

  if (req.method === "OPTIONS") {
    if (!isOriginAllowed(req)) {
      return new Response("Forbidden", { status: 403, headers: corsHeaders });
    }
    return new Response("ok", { headers: corsHeaders });
  }

  // El cron no debe invocarse desde un navegador.
  if (!isOriginAllowed(req) || req.headers.get("Origin")) {
    return jsonResponse({ error: "Origen no permitido" }, 403, corsHeaders);
  }

  try {
    // Fail-closed: sin CRON_SECRET configurado, o secreto incorrecto → 401.
    const cronSecret = Deno.env.get("CRON_SECRET");
    const requestSecret = req.headers.get("x-cron-secret");

    if (!cronSecret || requestSecret !== cronSecret) {
      return jsonResponse({ error: "Cron secret inválido" }, 401, corsHeaders);
    }

    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!serviceKey) {
      return jsonResponse(
        { error: "SERVICE_ROLE_KEY no disponible" },
        503,
        corsHeaders,
      );
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      serviceKey,
    );

    const { data: settings, error: settingsError } = await supabase
      .from("report_email_settings")
      .select("*")
      .eq("auto_send_weekly", true);

    if (settingsError) {
      return jsonResponse({ error: settingsError.message }, 500, corsHeaders);
    }

    const { start, end } = getWeekBounds();
    const now = new Date();
    const results: Array<{ patient_id: string; status: string }> = [];

    for (const setting of settings ?? []) {
      const lastSent = setting.last_sent_at
        ? new Date(setting.last_sent_at)
        : null;

      if (
        lastSent &&
        (now.getTime() - lastSent.getTime()) < 6 * 24 * 60 * 60 * 1000
      ) {
        results.push({
          patient_id: setting.patient_id,
          status: "skipped_recent",
        });
        continue;
      }

      const { data: profile } = await supabase
        .from("profiles")
        .select("full_name")
        .eq("id", setting.patient_id)
        .single();

      const { data: sessions, error: sessionsError } = await supabase
        .from("cognitive_sessions")
        .select("activity_type, score, completed_at")
        .eq("patient_id", setting.patient_id)
        .gte("completed_at", start.toISOString())
        .lt("completed_at", end.toISOString());

      if (sessionsError) {
        results.push({
          patient_id: setting.patient_id,
          status: "error_sessions",
        });
        continue;
      }

      if (!sessions || sessions.length === 0) {
        results.push({
          patient_id: setting.patient_id,
          status: "skipped_no_data",
        });
        continue;
      }

      const report = buildWeeklyReport(sessions);
      const patientName = profile?.full_name ?? "Usuario";
      const periodLabel =
        `${report.weekStart.toLocaleDateString("es-ES")} – ${report.weekEnd.toLocaleDateString("es-ES")}`;
      const html = buildReportHtml(patientName, report);

      try {
        await sendReportEmail({
          to: setting.recipient_email,
          patientName,
          html,
          periodLabel,
        });

        await supabase
          .from("report_email_settings")
          .update({
            last_sent_at: now.toISOString(),
            updated_at: now.toISOString(),
          })
          .eq("patient_id", setting.patient_id);

        results.push({ patient_id: setting.patient_id, status: "sent" });
      } catch (sendError) {
        results.push({
          patient_id: setting.patient_id,
          status: `error_send: ${sendError}`,
        });
      }
    }

    return jsonResponse({
      success: true,
      processed: results.length,
      results,
    }, 200, corsHeaders);
  } catch (error) {
    return jsonResponse({ error: String(error) }, 500, corsHeaders);
  }
});

function jsonResponse(
  body: unknown,
  status = 200,
  corsHeaders: Record<string, string> = {},
) {
  return new Response(JSON.stringify(body), {
    headers: { ...corsHeaders, "Content-Type": "application/json" },
    status,
  });
}
