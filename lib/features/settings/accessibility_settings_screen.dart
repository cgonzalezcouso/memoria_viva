import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/accessibility_settings.dart';
import '../../core/providers/accessibility_providers.dart';
import '../../shared/widgets/answer_feedback_banner.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/section_header.dart';

class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(accessibilitySettingsProvider);
    final theme = Theme.of(context);
    final controller = ref.read(accessibilitySettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Accesibilidad')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('No se pudieron cargar los ajustes.'),
        ),
        data: (settings) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SectionHeader(
                title: 'Adapta la app a tus necesidades',
                description:
                    'Opciones para visión y audición. Los cambios se '
                    'aplican al instante en este dispositivo.',
              ),
              const SizedBox(height: 20),
              const InfoBanner(
                icon: Icons.accessibility_new,
                message:
                    'Pensado para personas con baja visión, daltonismo '
                    'parcial, lectores de pantalla o pérdida auditiva.',
              ),
              const SizedBox(height: 28),
              Text('Visión', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Contraste, tamaño y movimiento',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.contrast),
                title: const Text('Alto contraste'),
                subtitle: const Text(
                  'Colores intensos y bordes marcados para mejor legibilidad.',
                ),
                value: settings.highContrast,
                onChanged: controller.setHighContrast,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.format_bold),
                title: const Text('Texto en negrita'),
                subtitle: const Text(
                  'Letras más gruesas para facilitar la lectura.',
                ),
                value: settings.boldText,
                onChanged: controller.setBoldText,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.motion_photos_off_outlined),
                title: const Text('Reducir movimiento'),
                subtitle: const Text(
                  'Quita animaciones de transición entre pantallas.',
                ),
                value: settings.reduceMotion,
                onChanged: controller.setReduceMotion,
              ),
              const SizedBox(height: 16),
              Text('Tamaño del texto', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              ...TextSizeOption.values.map((option) {
                final isSelected = settings.textSize == option;
                return Semantics(
                  selected: isSelected,
                  button: true,
                  label: 'Tamaño ${option.label}',
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outline,
                      ),
                      title: Text(option.label),
                      subtitle: Text('Escala ${option.scaleFactor}x'),
                      onTap: () => controller.setTextSize(option),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 28),
              Text('Audición', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Lectura en voz alta y avisos sin depender del sonido',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.record_voice_over_outlined),
                title: const Text('Leer en voz alta'),
                subtitle: const Text(
                  'La app lee enunciados y resultados de los ejercicios.',
                ),
                value: settings.readAloud,
                onChanged: controller.setReadAloud,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.visibility_outlined),
                title: const Text('Avisos visuales'),
                subtitle: const Text(
                  'Banners claros de acierto o error, con texto e icono.',
                ),
                value: settings.visualAlerts,
                onChanged: controller.setVisualAlerts,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.vibration),
                title: const Text('Vibración'),
                subtitle: const Text(
                  'Refuerzo táctil al responder o recibir avisos.',
                ),
                value: settings.hapticFeedback,
                onChanged: controller.setHapticFeedback,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.notifications_off_outlined),
                title: const Text('Notificaciones sin sonido'),
                subtitle: const Text(
                  'Recordatorios de medicación solo visuales (con vibración).',
                ),
                value: settings.silentNotifications,
                onChanged: controller.setSilentNotifications,
              ),
              const SizedBox(height: 28),
              Text('Vista previa', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ejemplo de título',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Este es un texto de ejemplo para comprobar '
                        'el tamaño, el contraste y la negrita.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 16),
                      const AnswerFeedbackBanner(correct: true),
                      const SizedBox(height: 12),
                      const AnswerFeedbackBanner(correct: false),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('Botón de ejemplo'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
