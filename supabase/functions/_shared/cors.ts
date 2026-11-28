/** CORS para Edge Functions. Nativos (sin Origin) no se ven afectados. */

const BASE_HEADERS = {
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-cron-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function allowedOrigins(): string[] {
  return (Deno.env.get("ALLOWED_ORIGINS") ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter((value) => value.length > 0);
}

/**
 * - Sin Origin (app móvil / cron): no expone * a navegadores.
 * - Con Origin: solo si está en ALLOWED_ORIGINS (lista separada por comas).
 */
export function corsHeadersFor(req: Request): Record<string, string> {
  const origin = req.headers.get("Origin");
  if (!origin) {
    return { ...BASE_HEADERS };
  }

  const allowed = allowedOrigins();
  if (allowed.includes(origin)) {
    return {
      ...BASE_HEADERS,
      "Access-Control-Allow-Origin": origin,
      Vary: "Origin",
    };
  }

  return {
    ...BASE_HEADERS,
    "Access-Control-Allow-Origin": "null",
    Vary: "Origin",
  };
}

export function isOriginAllowed(req: Request): boolean {
  const origin = req.headers.get("Origin");
  if (!origin) return true;
  return allowedOrigins().includes(origin);
}
