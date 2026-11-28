import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/mood_entry.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/widgets/info_banner.dart';

class MoodScreen extends ConsumerWidget {
  const MoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mood = ref.watch(moodTodayProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Estado de ánimo')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message:
                'Una cara al día. También aparece en el resumen del día para la familia.',
          ),
          const SizedBox(height: 20),
          mood.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudo cargar.'),
            data: (entry) => Text(
              entry == null
                  ? 'Todavía no has marcado cómo te sientes hoy.'
                  : 'Hoy: ${entry.emoji} ${entry.label}',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final value in MoodEntry.labels.keys)
                SizedBox(
                  width: 150,
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref.read(moodServiceProvider).saveToday(
                            patientId: ref.read(activePatientIdProvider),
                            mood: value,
                          );
                      ref.invalidate(moodTodayProvider);
                    },
                    child: Text(
                      '${MoodEntry.emojis[value]} ${MoodEntry.labels[value]}',
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
