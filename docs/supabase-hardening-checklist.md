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
   - Site URL y Redirect URLs con el esquema de la app / deep link de confirmación cuando lo configures.
4. Tras activarlo, prueba:
   - registro → pantalla “Confirma tu correo”,
   - reenvío,
   - login sin confirmar → mensaje + reenvío,
   - login tras confirmar → acceso normal.

## Storage

- Migración `20260530320000_private_family_memories.sql`: bucket `family-memories` **privado** + SELECT solo con `can_manage_patient`.
- Aplicar con SQL Editor o `supabase db push` / migraciones del CLI.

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
