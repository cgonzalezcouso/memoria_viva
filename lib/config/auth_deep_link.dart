/// Deep link de vuelta tras confirmar el correo (o recuperar contraseña).
///
/// Debe coincidir con:
/// - Android intent-filter / iOS CFBundleURLTypes
/// - Redirect URLs en Supabase Auth → URL Configuration
abstract final class AuthDeepLink {
  static const scheme = 'io.supabase.memoriaviva';
  static const host = 'login-callback';
  static const redirectTo = '$scheme://$host/';

  /// Site URL / redirect para el dashboard (copiar tal cual).
  static const dashboardRedirectUrls = [
    redirectTo,
    'http://localhost:3000/**',
  ];
}
