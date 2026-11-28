import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/providers/app_providers.dart';
import '../../shared/widgets/info_banner.dart';

class AdherenceScreen extends ConsumerWidget {
  const AdherenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(adherenceWeekProvider);
    final theme = Theme.of(context);
    final dayFormat = DateFormat.E('es').add_d();

    return Scaffold(
      appBar: AppBar(title: const Text('Historial de adherencia')),
      body: week.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBanner(message: 'No se pudo cargar el historial.'),
        ),
        data: (report) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const InfoBanner(
                message:
                    'Últimos 7 días: tomas confirmadas, rutina marcada y sesiones cognitivas.',
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Resumen', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 12),
                      Text(
                        'Medicación: ${report.medicationsTaken} de ${report.medicationsDue}',
                      ),
                      Text(
                        'Rutina: ${report.routineCompleted} de ${report.routineTotal}',
                      ),
                      Text('Sesiones cognitivas: ${report.totalSessions}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ...report.days.reversed.map((day) {
                final date = DateTime.parse(day.dateKey);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dayFormat.format(date),
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          day.hasMedicationData
                              ? 'Medicación ${day.medicationsTaken}/${day.medicationsDue}'
                              : 'Sin medicación configurada',
                        ),
                        if (day.hasMedicationData) ...[
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: day.medicationRatio,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          day.hasRoutineData
                              ? 'Rutina ${day.routineCompleted}/${day.routineTotal}'
                              : 'Sin rutina ese día',
                        ),
                        if (day.hasRoutineData) ...[
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: day.routineRatio,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          day.cognitiveSessions == 0
                              ? 'Sin sesión cognitiva'
                              : '${day.cognitiveSessions} sesión(es)',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
