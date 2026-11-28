import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/widgets/info_banner.dart';

class HydrationScreen extends ConsumerStatefulWidget {
  const HydrationScreen({super.key});

  @override
  ConsumerState<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends ConsumerState<HydrationScreen> {
  int _interval = 2;

  @override
  void initState() {
    super.initState();
    _loadInterval();
  }

  Future<void> _loadInterval() async {
    final hours = await ref.read(hydrationServiceProvider).loadIntervalHours();
    if (mounted) setState(() => _interval = hours);
  }

  @override
  Widget build(BuildContext context) {
    final log = ref.watch(hydrationTodayProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Hidratación')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message:
                'Marca cada vaso. Si las notificaciones están activas, avisamos cada pocas horas.',
          ),
          const SizedBox(height: 20),
          log.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudo cargar.'),
            data: (item) => Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text('${item.glasses}', style: theme.textTheme.displaySmall),
                    const Text('vasos hoy'),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await ref.read(hydrationServiceProvider).addGlass(
                                patientId: ref.read(activePatientIdProvider),
                              );
                          ref.invalidate(hydrationTodayProvider);
                        },
                        icon: const Icon(Icons.water_drop_outlined),
                        label: const Text('Ya bebí'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Cada cuánto recordar', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [1, 2, 3, 4].map((hours) {
              return ChoiceChip(
                label: Text('$hours h'),
                selected: _interval == hours,
                onSelected: (_) async {
                  setState(() => _interval = hours);
                  await ref
                      .read(hydrationServiceProvider)
                      .saveIntervalHours(hours);
                  ref.invalidate(scheduledRemindersProvider);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
