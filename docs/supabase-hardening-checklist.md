# Checklist de endurecimiento Supabase (Memoria Viva)

El MCP de esta cuenta no administra el proyecto `memoria_viva` (`lstevooxegofrvlurosn`). Aplica estos pasos en el dashboard o con el CLI enlazado.

## Auth (obligatorio para el foco de confirmación)

1. **Authentication → Providers → Email**
   - Activa **Confirm email**.
   - Plantilla de confirmación en español (asunto claro: “Activa tu cuenta Memoria Viva”).
2. **Authentication → Policies / Password**
   - Longitud mínima ≥ 8 (alineada con el registro de la app).
   - Activa **Leaked password protection** (Have I Been Pwned) si el plan lo incluye.
3. **URL Configuration**
   - Redirect URLs: `io.supabase.memoriaviva://login-callback/`
   - Detalle: [`auth-deep-link.md`](auth-deep-link.md)
4. Tras activarlo, prueba:
   - registro → pantalla “Confirma tu correo”,
   - reenvío,
   - abrir el enlace del correo en el móvil → abre la app,
   - login sin confirmar → mensaje + reenvío.

## Storage

- Migración `20260530320000_private_family_memories.sql` (copia lista para pegar: `tooling/apply_private_storage.sql`).
- SQL Editor: https://supabase.com/dashboard/project/lstevooxegofrvlurosn/sql/new
- Efecto: bucket `family-memories` **privado** + SELECT solo con `can_manage_patient`.
- El CLI/MCP de esta cuenta puede devolver 403; en ese caso hay que ejecutar el SQL a mano con un usuario owner del proyecto.

## Edge Functions / secretos

- `CRON_SECRET` definido y distinto de access tokens `sbp_…`.
- `RESEND_API_KEY` solo en Secrets.
- Functions desplegadas: `send-weekly-report` (JWT) y `cron-weekly-reports` (fail-closed).

## Advisors

En el proyecto: **Database → Advisors** (security + performance). Corregir avisos de:

- políticas RLS demasiado abiertas,
- `search_path` mutable en funciones `SECURITY DEFINER`,
- extensiones en schema `public` si aparecen.

## Plan

En Free/Pro revisa cuotas de Auth emails, Storage y Edge Function invocations. El rate limit de informes (5/hora) ya mitiga abuso de correo desde la app.
