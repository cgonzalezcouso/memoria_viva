# Deep link de confirmación de email

Tras activar **Confirm email** en Supabase Auth, el enlace del correo debe abrir la app y completar la sesión (flujo PKCE).

## Valor a configurar

```text
io.supabase.memoriaviva://login-callback/
```

## Dashboard Supabase

1. **Authentication → URL Configuration**
2. **Redirect URLs**: añade exactamente `io.supabase.memoriaviva://login-callback/`
3. (Opcional) Site URL: la URL de tu web o el mismo deep link en desarrollo

## Qué hace la app

- Android: intent-filter en `AndroidManifest.xml` (`scheme` + `host`).
- iOS: `CFBundleURLTypes` en `Info.plist`.
- `signUp` / `resend` envían `emailRedirectTo` con ese valor.
- `Supabase.initialize` usa PKCE + `detectSessionInUri: true` (supabase_flutter escucha el deep link).

## Prueba rápida

1. Regístrate con un correo real.
2. Abre el enlace del correo en el mismo dispositivo con la app instalada.
3. La app debe abrirse, crear sesión y dejar entrar a **Hoy** (sin quedarse en “Confirma tu correo”).
