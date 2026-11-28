import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/auth_deep_link.dart';
import '../../config/supabase_config.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';

class AuthFailure implements Exception {
  AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthService {
  SupabaseClient? get _client => SupabaseConfig.clientOrNull;

  Stream<AuthState> get authStateChanges {
    final client = _client;
    if (client == null) {
      return const Stream.empty();
    }
    return client.auth.onAuthStateChange.map((event) {
      return AuthState(session: event.session);
    });
  }

  Session? get currentSession => _client?.auth.currentSession;

  Future<UserProfile?> fetchProfile(String userId) async {
    final client = _client;
    if (client == null) return null;

    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) return null;
      return UserProfile.fromJson(response);
    } on PostgrestException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  UserProfile? _profileFromRpcResponse(dynamic response) {
    if (response is Map<String, dynamic>) {
      return UserProfile.fromJson(response);
    }
    if (response is List && response.isNotEmpty) {
      final first = response.first;
      if (first is Map<String, dynamic>) {
        return UserProfile.fromJson(first);
      }
    }
    return null;
  }

  /// Obtiene el perfil o lo crea a partir de los metadatos de registro si falta.
  Future<UserProfile?> ensureProfile(String userId) async {
    final existing = await fetchProfile(userId);
    if (existing != null) return existing;

    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || user.id != userId) return null;

    try {
      final response = await client.rpc('ensure_my_profile');
      final fromRpc = _profileFromRpcResponse(response);
      if (fromRpc != null) return fromRpc;
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') {
        rethrow;
      }
      // RPC no desplegada: el trigger de auth debería haber creado el perfil.
    }

    return fetchProfile(userId);
  }

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  }) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    final trimmedEmail = email.trim();
    final response = await client.auth.signUp(
      email: trimmedEmail,
      password: password,
      emailRedirectTo: AuthDeepLink.redirectTo,
      data: {
        'full_name': fullName.trim(),
        'role': role.value,
      },
    );

    final user = response.user;
    if (user == null) {
      throw AuthFailure('No se pudo crear la cuenta.');
    }

    // Supabase oculta cuentas existentes devolviendo user sin identities.
    final identities = user.identities;
    if (identities != null && identities.isEmpty) {
      throw AuthFailure(
        'Ya existe una cuenta con ese correo. Prueba a iniciar sesión.',
      );
    }

    // Con "Confirm email" activo no hay sesión hasta confirmar el enlace.
    if (response.session == null) {
      return SignUpResult.needsEmailConfirmation(trimmedEmail);
    }

    final ensured = await ensureProfile(user.id);
    if (ensured != null) {
      return SignUpResult.ready(ensured);
    }

    // El trigger / RPC aún no están disponibles: perfil local provisional.
    return SignUpResult.ready(
      UserProfile(
        id: user.id,
        fullName: fullName.trim(),
        role: role,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> resendConfirmationEmail(String email) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    final trimmed = email.trim();
    if (trimmed.isEmpty || !trimmed.contains('@')) {
      throw AuthFailure('Correo no válido.');
    }

    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: trimmed,
        emailRedirectTo: AuthDeepLink.redirectTo,
      );
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    }
  }

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    try {
      await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    }

    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      throw AuthFailure('No se pudo iniciar sesión.');
    }

    final profile = await ensureProfile(userId);
    if (profile == null) {
      throw AuthFailure(
        'No se pudo cargar tu perfil. Cierra sesión e inténtalo de nuevo.',
      );
    }

    return profile;
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;

    // Invalida códigos de vinculación activos antes de cerrar sesión.
    try {
      await client.rpc('invalidate_my_link_codes').timeout(
            const Duration(seconds: 5),
          );
    } catch (_) {
      // Si falla (sin red / RPC no desplegada), seguimos con el logout.
    }

    try {
      await client.auth.signOut().timeout(const Duration(seconds: 8));
    } catch (_) {
      // Sin red el servidor no responde; limpiamos la sesión local igual.
      await client.auth.signOut(scope: SignOutScope.local);
    }
  }

  /// Genera un código de 8 caracteres, un solo uso, válido [minutes] minutos.
  Future<LinkCode> createLinkCode({int minutes = 30}) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    try {
      final response = await client.rpc(
        'create_my_link_code',
        params: {'p_minutes': minutes},
      );

      Map<String, dynamic>? row;
      if (response is List && response.isNotEmpty) {
        final first = response.first;
        if (first is Map<String, dynamic>) row = first;
      } else if (response is Map<String, dynamic>) {
        row = response;
      }

      final code = row?['code'] as String?;
      final expiresRaw = row?['expires_at'];
      if (code == null || expiresRaw == null) {
        throw AuthFailure('No se pudo generar el código.');
      }

      return LinkCode(
        code: code,
        expiresAt: DateTime.parse(expiresRaw.toString()),
      );
    } on PostgrestException catch (error) {
      throw AuthFailure(error.message);
    }
  }

  /// Vincula al cuidador actual usando un código temporal (no el UUID).
  Future<void> linkPatientWithCode(String rawCode) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    final code = rawCode.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (code.length != 8) {
      throw AuthFailure('El código debe tener 8 caracteres.');
    }

    try {
      await client.rpc('redeem_link_code', params: {'p_code': code});
    } on PostgrestException catch (error) {
      final message = error.message.toLowerCase();
      if (message.contains('ya fue utilizado') ||
          message.contains('ya utilizado')) {
        throw AuthFailure('Este código ya fue utilizado.');
      }
      if (message.contains('caducado') || message.contains('no válido')) {
        throw AuthFailure('Código no válido o caducado.');
      }
      if (message.contains('ya está vinculada')) {
        throw AuthFailure('Esta persona ya está vinculada.');
      }
      if (message.contains('máximo de 3') || message.contains('maximo de 3')) {
        throw AuthFailure(
          'Esta persona ya tiene el máximo de 3 cuidadores vinculados.',
        );
      }
      if (message.contains('contigo mismo')) {
        throw AuthFailure('No puedes vincularte contigo mismo.');
      }
      if (message.contains('solo cuidadores')) {
        throw AuthFailure('Solo los cuidadores pueden vincular personas.');
      }
      throw AuthFailure(error.message);
    }
  }

  Future<List<UserProfile>> fetchLinkedPatients(String caregiverId) async {
    final client = _client;
    if (client == null) return const [];

    final links = await client
        .from('patient_caregiver_links')
        .select('patient_id')
        .eq('caregiver_id', caregiverId);

    final patientIds = (links as List)
        .map((link) => link['patient_id'] as String)
        .toList();

    if (patientIds.isEmpty) return const [];

    final profiles = await client
        .from('profiles')
        .select()
        .inFilter('id', patientIds);

    return (profiles as List)
        .map((item) => UserProfile.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<UserProfile>> fetchLinkedCaregivers(String patientId) async {
    final client = _client;
    if (client == null) return const [];

    final links = await client
        .from('patient_caregiver_links')
        .select('caregiver_id')
        .eq('patient_id', patientId);

    final caregiverIds = (links as List)
        .map((link) => link['caregiver_id'] as String)
        .toList();

    if (caregiverIds.isEmpty) return const [];

    final profiles = await client
        .from('profiles')
        .select()
        .inFilter('id', caregiverIds);

    return (profiles as List)
        .map((item) => UserProfile.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> unlinkCaregiver({
    required String patientId,
    required String caregiverId,
  }) async {
    final client = _client;
    if (client == null) {
      throw AuthFailure('Supabase no está configurado.');
    }

    try {
      await client
          .from('patient_caregiver_links')
          .delete()
          .eq('patient_id', patientId)
          .eq('caregiver_id', caregiverId);
    } on PostgrestException catch (error) {
      throw AuthFailure(error.message);
    }
  }
}

class LinkCode {
  const LinkCode({
    required this.code,
    required this.expiresAt,
  });

  final String code;
  final DateTime expiresAt;
}

class SignUpResult {
  const SignUpResult.ready(this.profile) : pendingEmail = null;

  const SignUpResult.needsEmailConfirmation(this.pendingEmail) : profile = null;

  final UserProfile? profile;
  final String? pendingEmail;

  bool get needsEmailConfirmation => pendingEmail != null;
}

class AuthState {
  const AuthState({
    this.session,
    this.profile,
    this.isGuest = false,
    this.pendingConfirmationEmail,
  });

  final Session? session;
  final UserProfile? profile;
  final bool isGuest;
  final String? pendingConfirmationEmail;

  bool get isAuthenticated => isGuest || session != null;

  bool get needsProfile => session != null && profile == null;

  bool get needsEmailConfirmation =>
      pendingConfirmationEmail != null && session == null;

  UserRole? get role => profile?.role;

  String? get userId => profile?.id ?? session?.user.id;
}
