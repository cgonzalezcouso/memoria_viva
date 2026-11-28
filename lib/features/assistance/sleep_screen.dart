import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/utils/time_picker_utils.dart';
import '../../shared/widgets/info_banner.dart';

class SleepScreen extends ConsumerStatefulWidget {
  const SleepScreen({super.key});

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  String? _bedtime;
  String? _wakeTime;

  @override
  Widget build(BuildContext context) {
    final sleep = ref.watch(sleepTodayProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sueño')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message: 'Cómo dormiste anoche. Opcional: hora de acostarte y levantarte.',
          ),
          const SizedBox(height: 20),
          sleep.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudo cargar.'),
            data: (entry) => Text(
              entry == null
                  ? 'Todavía no hay registro de hoy.'
                  : 'Hoy: ${entry.qualityLabel}'
                      '${entry.bedtime != null ? ' · Acostarse ${entry.bedtime}' : ''}'
                      '${entry.wakeTime != null ? ' · Levantarse ${entry.wakeTime}' : ''}',
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 20),
          for (final quality in const ['bien', 'regular', 'mal'])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: () => _save(quality),
                child: Text(
                  quality == 'bien'
                      ? 'Bien'
                      : quality == 'mal'
                          ? 'Mal'
                          : 'Regular',
                ),
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hora de acostarse'),
            subtitle: Text(_bedtime ?? 'Opcional'),
            trailing: IconButton(
              icon: const Icon(Icons.schedule),
              onPressed: () async {
                final picked = await pickTime(context, initialTime: _bedtime ?? '22:30');
                if (picked != null) setState(() => _bedtime = picked);
              },
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hora de levantarse'),
            subtitle: Text(_wakeTime ?? 'Opcional'),
            trailing: IconButton(
              icon: const Icon(Icons.wb_sunny_outlined),
              onPressed: () async {
                final picked = await pickTime(context, initialTime: _wakeTime ?? '08:00');
                if (picked != null) setState(() => _wakeTime = picked);
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(String quality) async {
    await ref.read(sleepServiceProvider).saveToday(
          patientId: ref.read(activePatientIdProvider),
          quality: quality,
          bedtime: _bedtime,
          wakeTime: _wakeTime,
        );
    ref.invalidate(sleepTodayProvider);
  }
}
