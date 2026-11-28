import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/cognitive_activity_type.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/cognitive_difficulty_provider.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/section_header.dart';

class DailySessionScreen extends ConsumerWidget {
  const DailySessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestion = ref.watch(dailySessionProvider);
    final difficulty = ref.watch(cognitiveDifficultyProvider);
    final adaptive = ref.watch(adaptiveDifficultySuggestionProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sesión de hoy')),
      body: suggestion.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBanner(message: 'No se pudo preparar la sesión de hoy.'),
        ),
        data: (item) {
          final route = CognitiveActivityType.routeFor(item.activityType);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SectionHeader(
                title: 'Una actividad, sin elegir',
                description:
                    'Cada día proponemos un ejercicio según lo que ya has practicado.',
              ),
              if (adaptive != null) ...[
                const SizedBox(height: 16),
                InfoBanner(
                  icon: Icons.tune_outlined,
                  message: adaptive.reason,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    onPressed: () => ref
                        .read(cognitiveDifficultyProvider.notifier)
                        .applySuggestion(adaptive),
                    child: Text('Usar nivel ${adaptive.recommended.label}'),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        CognitiveActivityType.icon(item.activityType),
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        CognitiveActivityType.label(item.activityType),
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(item.reason, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 8),
                      Text('Dificultad: ${difficulty.label}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: route == null ? null : () => context.push(route),
                  child: const Text('Empezar'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
