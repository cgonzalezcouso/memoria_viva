import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/widgets/info_banner.dart';

class CareAlertsScreen extends ConsumerWidget {
  const CareAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(careAlertsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: alerts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBanner(message: 'No se pudieron cargar los avisos.'),
        ),
        data: (items) {
          final unread = items.where((alert) => alert.isUnread).length;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const InfoBanner(
                message:
                    'Si pasa media hora sin confirmar una toma, o a partir de las 18:00 la rutina va por debajo de la mitad, queda un aviso aquí. En el móvil del cuidador también suena al abrir la app.',
              ),
              if (unread > 0) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      final patientId = ref.read(activePatientIdProvider);
                      await ref
                          .read(careAlertServiceProvider)
                          .markAllRead(patientId: patientId);
                      ref.invalidate(careAlertsProvider);
                    },
                    child: const Text('Marcar avisos como leídos'),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (items.isEmpty)
                Text('No hay avisos.', style: theme.textTheme.bodyLarge)
              else
                ...items.map(
                  (alert) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        alert.isUnread
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_none,
                      ),
                      title: Text(alert.message),
                      subtitle: Text(
                        DateFormat.MMMd('es').add_Hm().format(alert.createdAt.toLocal()),
                      ),
                      trailing: alert.isUnread
                          ? const Text('Nuevo')
                          : const Text('Leído'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
