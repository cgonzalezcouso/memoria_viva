/// Mensajes de error legibles para pantallas de autenticación.
String authErrorMessage(Object? error) {
  if (error == null) return 'Ha ocurrido un error. Inténtalo de nuevo.';

  final text = error.toString().toLowerCase();

  if (text.contains('host lookup') ||
      text.contains('socketexception') ||
      text.contains('socketfailed') ||
      text.contains('authretryablefetchexception') ||
      text.contains('clientexception') ||
      text.contains('failed host lookup') ||
      text.contains('no address associated') ||
      text.contains('errno = 7') ||
      text.contains('network is unreachable') ||
      text.contains('connection refused') ||
      text.contains('connection timed out') ||
      (text.contains('refresh_token') && text.contains('clientexception'))) {
    return 'No hay conexión con el servidor (DNS/red). '
        'Prueba: desactivar Wi‑Fi y usar solo datos; '
        'Ajustes → DNS privado → Desactivado; '
        'Apps → Memoria Viva → Datos móviles → Sin restricciones. '
        'Luego cierra la app y vuelve a entrar.';
  }

  if (text.contains('invalid login credentials') ||
      text.contains('invalid_credentials')) {
    return 'Correo o contraseña incorrectos.';
  }

  if (text.contains('user already registered') ||
      text.contains('already been registered')) {
    return 'Ya existe una cuenta con ese correo. Prueba a iniciar sesión.';
  }

  if (text.contains('email not confirmed') ||
      text.contains('email_not_confirmed')) {
    return 'Confirma tu correo antes de iniciar sesión '
        '(revisa la bandeja de entrada y spam).';
  }

  if (text.contains('password') &&
      (text.contains('weak') ||
          text.contains('pwned') ||
          text.contains('leaked') ||
          text.contains('hibp'))) {
    return 'Esa contraseña no es segura. Elige otra de al menos 8 caracteres '
        'que no haya aparecido en filtraciones.';
  }

  if (text.contains('signup_disabled') || text.contains('signups not allowed')) {
    return 'El registro no está disponible ahora mismo.';
  }

  return error.toString().replaceFirst('Exception: ', '');
}
