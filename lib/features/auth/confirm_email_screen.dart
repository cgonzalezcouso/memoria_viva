import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/auth_providers.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/section_header.dart';
import 'auth_error_message.dart';

class ConfirmEmailScreen extends ConsumerStatefulWidget {
  const ConfirmEmailScreen({super.key, this.email});

  final String? email;

  @override
  ConsumerState<ConfirmEmailScreen> createState() => _ConfirmEmailScreenState();
}

class _ConfirmEmailScreenState extends ConsumerState<ConfirmEmailScreen> {
  bool _sending = false;

  String? get _email {
    return widget.email ??
        ref.read(authControllerProvider).value?.pendingConfirmationEmail;
  }

  Future<void> _resend() async {
    final email = _email;
    if (email == null || email.isEmpty) return;

    setState(() => _sending = true);
    try {
      await ref.read(authControllerProvider.notifier).resendConfirmationEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Te hemos reenviado el correo de confirmación.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _goToLogin() async {
    await ref.read(authControllerProvider.notifier).clearPendingConfirmation();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final email = _email;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Confirma tu correo')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.mark_email_unread_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'Revisa tu bandeja',
              description:
                  'Te hemos enviado un enlace para activar la cuenta. '
                  'Ábrelo en este móvil: la app se abrirá sola. '
                  'Sin confirmar el correo no podrás iniciar sesión.',
            ),
            if (email != null && email.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                email,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Si no lo ves, mira también spam o correo no deseado. '
              'Si el enlace abre el navegador, elige Abrir con Memoria Viva.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sending ? null : _resend,
                child: _sending
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Reenviar correo'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _sending ? null : _goToLogin,
              child: const Text('Ya lo confirmé · Iniciar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
