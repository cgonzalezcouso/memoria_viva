import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/router/app_router.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/section_header.dart';

class RoutinesHubScreen extends ConsumerWidget {
  const RoutinesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCaregiver = ref.watch(isCaregiverProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistencia y rutinas'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionHeader(
            title: 'Organiza el día',
            description:
                'Rutinas claras, recordatorios y apoyo para mantener '
                'la autonomía y coordinar a la familia.',
          ),
          const SizedBox(height: 24),
          AccessibleCard(
            icon: Icons.checklist_rtl,
            title: 'Rutina diaria',
            subtitle: 'Marca las actividades completadas del día.',
            onTap: () => context.push(AppRoutes.dailyRoutine),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.medication_outlined,
            title: 'Medicación',
            subtitle: 'Consulta horarios, confirma la toma y activa recordatorios.',
            onTap: () => context.push(AppRoutes.medication),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.event_outlined,
            title: 'Citas',
            subtitle: 'Médico, análisis y otros compromisos del calendario.',
            onTap: () => context.push(AppRoutes.appointments),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.sticky_note_2_outlined,
            title: 'Notas del día',
            subtitle: 'Una frase breve compartida con la familia.',
            onTap: () => context.push(AppRoutes.dailyNotes),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.water_drop_outlined,
            title: 'Hidratación',
            subtitle: 'Marca vasos y programa recordatorios.',
            onTap: () => context.push(AppRoutes.hydration),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.sentiment_satisfied_alt_outlined,
            title: 'Estado de ánimo',
            subtitle: 'Cómo se siente la persona hoy.',
            onTap: () => context.push(AppRoutes.mood),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.bedtime_outlined,
            title: 'Sueño',
            subtitle: 'Calidad y horarios de descanso.',
            onTap: () => context.push(AppRoutes.sleep),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.shopping_bag_outlined,
            title: 'Encargos y compra',
            subtitle: 'Lista compartida de recados.',
            onTap: () => context.push(AppRoutes.errands),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.chat_bubble_outline,
            title: 'Chat familiar',
            subtitle: 'Mensajes cortos entre persona y cuidadores.',
            onTap: () => context.push(AppRoutes.familyChat),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.photo_album_outlined,
            title: 'Álbum de recuerdos',
            subtitle: 'Mira y escucha los recuerdos de la familia.',
            color: const Color(0xFF2E7D5A),
            onTap: () => context.push(AppRoutes.album),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.phone_in_talk,
            title: 'Botón de ayuda',
            subtitle: 'Elige a quién llamar desde la pantalla de hoy.',
            color: const Color(0xFF8B3A3A),
            onTap: () => context.push(AppRoutes.helpContact),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.notifications_active_outlined,
            title: 'Avisos',
            subtitle: 'Tomas, rutinas y citas próximas.',
            onTap: () => context.push(AppRoutes.careAlerts),
          ),
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.insights_outlined,
            title: 'Historial de adherencia',
            subtitle: 'Tomas, rutina y sesiones de los últimos 7 días.',
            onTap: () => context.push(AppRoutes.adherence),
          ),
          if (isCaregiver) ...[
            const SizedBox(height: 16),
            AccessibleCard(
              icon: Icons.edit_calendar,
              title: 'Personalizar cuidados',
              subtitle: 'Configura rutinas y medicación de la persona.',
              color: const Color(0xFF5C4B8A),
              onTap: () => context.push(AppRoutes.manageCare),
            ),
          ],
          const SizedBox(height: 16),
          AccessibleCard(
            icon: Icons.family_restroom_outlined,
            title: 'Panel del cuidador',
            subtitle: 'Revisa progreso cognitivo y estado de rutinas.',
            onTap: () => context.push(AppRoutes.caregiver),
          ),
        ],
      ),
    );
  }
}
