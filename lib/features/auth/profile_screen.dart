import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/security_audit_event.dart';
import '../../core/models/user_profile.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/router/app_router.dart';
import '../../core/services/auth_service.dart';
import '../../features/home/home_display_controls.dart';
import '../../shared/utils/secure_clipboard.dart';
import '../../shared/widgets/account_entry_section.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/section_header.dart';
import 'auth_error_message.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    final theme = Theme.of(context);

    if (auth == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (auth.isGuest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SectionHeader(
              title: 'Modo local',
              description:
                  'Sin cuenta activa. Los datos se guardan solo '
                  'en este dispositivo.',
            ),
            const SizedBox(height: 20),
            const AccountEntrySection(),
            const SizedBox(height: 24),
            const _BackupButton(),
            const SizedBox(height: 12),
            const _AccessibilityButton(),
            const SizedBox(height: 12),
            const _AppLockButton(),
            const SizedBox(height: 12),
            const _UsabilityButton(),
          ],
        ),
      );
    }

    final profile = auth.profile;
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('No se pudo cargar el perfil.'),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authControllerProvider.notifier).signOut();
                      if (context.mounted) context.go(AppRoutes.login);
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              profile.role == UserRole.patient
                  ? Icons.person
                  : Icons.family_restroom,
              size: 40,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(profile.fullName, style: theme.textTheme.headlineMedium),
          Text(profile.role.label, style: theme.textTheme.titleMedium),
          if (auth.session?.user.email != null) ...[
            const SizedBox(height: 8),
            Text(
              auth.session!.user.email!,
              style: theme.textTheme.bodyLarge,
            ),
          ],
          const SizedBox(height: 24),
          if (profile.role == UserRole.patient) ...[
            const _LinkCodeSection(),
            const SizedBox(height: 24),
            const _LinkedCaregiversSection(),
          ],
          if (profile.role == UserRole.caregiver) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push(AppRoutes.linkPatient),
                icon: const Icon(Icons.link),
                label: const Text('Vincular persona'),
              ),
            ),
            const SizedBox(height: 12),
            const _LinkedPatientsSection(),
          ],
          const SizedBox(height: 24),
          const _SecurityAuditSection(),
          const SizedBox(height: 24),
          const _BackupButton(),
          const SizedBox(height: 12),
          const _AccessibilityButton(),
          const SizedBox(height: 12),
          const _AppLockButton(),
          const SizedBox(height: 12),
          const _UsabilityButton(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authControllerProvider.notifier).signOut();
                if (context.mounted) context.go(AppRoutes.login);
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupButton extends ConsumerWidget {
  const _BackupButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => exportAccountBackup(context, ref),
        icon: const Icon(Icons.ios_share_outlined),
        label: const Text('Copia de seguridad / exportar'),
      ),
    );
  }
}

class _UsabilityButton extends StatelessWidget {
  const _UsabilityButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => context.push(AppRoutes.usabilityFeedback),
        icon: const Icon(Icons.science_outlined),
        label: const Text('Notas de usabilidad'),
      ),
    );
  }
}

class _LinkCodeSection extends ConsumerStatefulWidget {
  const _LinkCodeSection();

  @override
  ConsumerState<_LinkCodeSection> createState() => _LinkCodeSectionState();
}

class _LinkCodeSectionState extends ConsumerState<_LinkCodeSection> {
  LinkCode? _code;
  bool _loading = false;

  Future<void> _generate() async {
    setState(() => _loading = true);
    try {
      final code =
          await ref.read(authControllerProvider.notifier).createLinkCode();
      if (!mounted) return;
      setState(() => _code = code);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expiresLabel = _code == null
        ? null
        : DateFormat.Hm('es').add_yMMMd().format(_code!.expiresAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(
          icon: Icons.share_outlined,
          message:
              'Genera un código temporal y compártelo con tu cuidador. '
              'Caduca en 30 minutos y solo se puede usar una vez.',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Código de vinculación',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (_code == null)
                  Text(
                    'Aún no has generado un código.',
                    style: theme.textTheme.bodyMedium,
                  )
                else ...[
                  SelectableText(
                    _code!.code,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Válido hasta $expiresLabel',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _generate,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(
                          _code == null ? 'Generar código' : 'Nuevo código',
                        ),
                      ),
                    ),
                    if (_code != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Copiar código',
                        onPressed: () async {
                          await copyEphemeral(_code!.code);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Código copiado. Se borrará del portapapeles en 1 minuto.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AccessibilityButton extends StatelessWidget {
  const _AccessibilityButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => context.push(AppRoutes.accessibility),
        icon: const Icon(Icons.accessibility_new),
        label: const Text('Accesibilidad'),
      ),
    );
  }
}

class _AppLockButton extends StatelessWidget {
  const _AppLockButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => context.push(AppRoutes.appLock),
        icon: const Icon(Icons.lock_outline),
        label: const Text('Bloqueo de la app'),
      ),
    );
  }
}

class _SecurityAuditSection extends ConsumerWidget {
  const _SecurityAuditSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(recentSecurityAuditProvider);
    final theme = Theme.of(context);
    final dateFormat = DateFormat.yMMMd('es').add_Hm();

    return events.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Actividad de seguridad', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Vínculos, códigos e informes recientes.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ...items.take(8).map(
              (event) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(_iconFor(event.type)),
                  title: Text(event.type.label),
                  subtitle: Text(
                    dateFormat.format(event.createdAt.toLocal()),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _iconFor(SecurityAuditEventType type) {
    switch (type) {
      case SecurityAuditEventType.linkCreated:
        return Icons.link;
      case SecurityAuditEventType.linkRemoved:
        return Icons.link_off;
      case SecurityAuditEventType.reportEmailSent:
        return Icons.mail_outline;
      case SecurityAuditEventType.linkCodeCreated:
        return Icons.qr_code_2_outlined;
      case SecurityAuditEventType.linkCodesInvalidated:
        return Icons.block;
      case SecurityAuditEventType.unknown:
        return Icons.security;
    }
  }
}

class _LinkedCaregiversSection extends ConsumerWidget {
  const _LinkedCaregiversSection();

  Future<void> _confirmUnlink(
    BuildContext context,
    WidgetRef ref,
    UserProfile caregiver,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar cuidador'),
        content: Text(
          '¿Dejar de compartir tu progreso con ${caregiver.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .unlinkAsPatient(caregiver.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuidador desvinculado')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authErrorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final caregivers = ref.watch(linkedCaregiversProvider);
    final theme = Theme.of(context);

    return caregivers.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const Text('No se pudieron cargar los cuidadores.'),
      data: (items) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cuidadores vinculados', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Máximo 3. Puedes revocar el acceso en cualquier momento.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Text('Todavía no hay cuidadores vinculados.')
            else
              ...items.map(
                (caregiver) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.family_restroom),
                    title: Text(caregiver.fullName),
                    trailing: IconButton(
                      tooltip: 'Desvincular',
                      icon: const Icon(Icons.link_off),
                      onPressed: () => _confirmUnlink(context, ref, caregiver),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LinkedPatientsSection extends ConsumerWidget {
  const _LinkedPatientsSection();

  Future<void> _confirmUnlink(
    BuildContext context,
    WidgetRef ref,
    UserProfile patient,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desvincular persona'),
        content: Text(
          '¿Dejar de ver el progreso de ${patient.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .unlinkAsCaregiver(patient.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Persona desvinculada')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authErrorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linkedPatients = ref.watch(linkedPatientsProvider);
    final theme = Theme.of(context);
    final selectedId = ref.watch(selectedPatientIdProvider);

    return linkedPatients.when(
      loading: () => const CircularProgressIndicator(),
      error: (_, _) => const SizedBox.shrink(),
      data: (patients) {
        if (patients.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Persona activa', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            ...patients.map(
              (patient) {
                final isSelected =
                    (selectedId ?? patients.first.id) == patient.id;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                    ),
                    title: Text(patient.fullName),
                    trailing: IconButton(
                      tooltip: 'Desvincular',
                      icon: const Icon(Icons.link_off),
                      onPressed: () => _confirmUnlink(context, ref, patient),
                    ),
                    onTap: () {
                      ref
                          .read(selectedPatientIdProvider.notifier)
                          .select(patient.id);
                    },
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
