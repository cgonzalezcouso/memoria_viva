import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { corsHeadersFor, isOriginAllowed } from "../_shared/cors.ts";

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
/** ~1.5 MB en base64 ≈ PDF razonable para un informe semanal */
const MAX_PDF_BASE64_CHARS = 2_000_000;
/** Máximo de envíos por usuario en la ventana deslizante */
const MAX_SENDS_PER_HOUR = 5;
const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

interface SendReportPayload {
  patient_id: string;
  recipient_email: string;
  patient_name?: string;
  period_label: string;
  pdf_base64: string;
}

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

Deno.serve(async (req: Request) => {
  const corsHeaders = corsHeadersFor(req);

  if (req.method === "OPTIONS") {
    if (!isOriginAllowed(req)) {
      return new Response("Forbidden", { status: 403, headers: corsHeaders });
    }
    return new Response("ok", { headers: corsHeaders });
  }

  if (!isOriginAllowed(req)) {
    return jsonError("Origen no permitido", 403, corsHeaders);
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonError("No autorizado", 401, corsHeaders);
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: userData, error: userError } = await supabase.auth.getUser();
    if (userError || !userData.user) {
      return jsonError("Sesión no válida", 401, corsHeaders);
    }

    const body = (await req.json()) as SendReportPayload;
    const patientId = (body.patient_id ?? "").trim();
    const recipientEmail = body.recipient_email?.trim() ?? "";
    const periodLabel = (body.period_label ?? "").trim().slice(0, 120);
    const pdfBase64 = body.pdf_base64 ?? "";

    if (!UUID_RE.test(patientId)) {
      return jsonError("patient_id no válido", 400, corsHeaders);
    }

    if (!EMAIL_RE.test(recipientEmail) || !pdfBase64) {
      return jsonError("Datos incompletos", 400, corsHeaders);
    }

    if (pdfBase64.length > MAX_PDF_BASE64_CHARS) {
      return jsonError(
        "El PDF supera el tamaño máximo permitido",
        413,
        corsHeaders,
      );
    }

    const { data: canSend, error: authzError } = await supabase.rpc(
      "can_send_patient_report",
      { p_patient_id: patientId },
    );

    if (authzError) {
      return jsonError(
        "No se pudo verificar el permiso de envío",
        500,
        corsHeaders,
      );
    }

    if (canSend !== true) {
      return jsonError(
        "No tienes permiso para enviar el informe de esta persona",
        403,
        corsHeaders,
      );
    }

    const { data: patientProfile } = await supabase
      .from("profiles")
      .select("full_name")
      .eq("id", patientId)
      .maybeSingle();

    const patientName = (
      patientProfile?.full_name ??
        body.patient_name ??
        "Usuario"
    )
      .toString()
      .trim()
      .slice(0, 120);

    const userId = userData.user.id;
    const windowStart = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    const { count: recentCount, error: rateError } = await supabase
      .from("email_send_attempts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .gte("created_at", windowStart);

    if (rateError) {
      return jsonError(
        "No se pudo verificar el límite de envíos",
        500,
        corsHeaders,
      );
    }

    if ((recentCount ?? 0) >= MAX_SENDS_PER_HOUR) {
      return jsonError(
        "Has alcanzado el límite de envíos. Prueba de nuevo en una hora.",
        429,
        corsHeaders,
      );
    }

    const { error: attemptError } = await supabase
      .from("email_send_attempts")
      .insert({ user_id: userId });

    if (attemptError) {
      return jsonError(
        "No se pudo registrar el intento de envío",
        500,
        corsHeaders,
      );
    }

    const resendKey = Deno.env.get("RESEND_API_KEY");
    const fromEmail = Deno.env.get("REPORT_FROM_EMAIL") ??
      "Memoria Viva <onboarding@resend.dev>";

    if (!resendKey) {
      return jsonError(
        "RESEND_API_KEY no configurada en el proyecto Supabase",
        503,
        corsHeaders,
      );
    }

    const safeName = escapeHtml(patientName);
    const safePeriod = escapeHtml(periodLabel);

    const resendResponse = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${resendKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [recipientEmail],
        subject: `Informe semanal Memoria Viva — ${patientName}`,
        html: `
          <p>Hola,</p>
          <p>Adjuntamos el informe semanal de estimulación cognitiva de <strong>${safeName}</strong>.</p>
          <p><strong>Periodo:</strong> ${safePeriod}</p>
          <p>Este informe es orientativo y no sustituye evaluación clínica.</p>
          <p>— Memoria Viva</p>
        `,
        attachments: [
          {
            filename: "informe_semanal_memoria_viva.pdf",
            content: pdfBase64,
          },
        ],
      }),
    });

    if (!resendResponse.ok) {
      const errorText = await resendResponse.text();
      return jsonError(`Resend: ${errorText}`, 502, corsHeaders);
    }

    const recipientDomain = recipientEmail.includes("@")
      ? recipientEmail.slice(recipientEmail.indexOf("@") + 1)
      : null;
    await supabase.rpc("log_security_event", {
      p_event_type: "report_email_sent",
      p_patient_id: patientId,
      p_caregiver_id: userId === patientId ? null : userId,
      p_metadata: {
        recipient_domain: recipientDomain,
        period_label: periodLabel,
      },
    });

    return new Response(JSON.stringify({ success: true }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 200,
    });
  } catch (error) {
    return jsonError(String(error), 500, corsHeaders);
  }
});

function jsonError(
  message: string,
  status: number,
  corsHeaders: Record<string, string>,
) {
  return new Response(JSON.stringify({ error: message }), {
    headers: { ...corsHeaders, "Content-Type": "application/json" },
    status,
  });
}
