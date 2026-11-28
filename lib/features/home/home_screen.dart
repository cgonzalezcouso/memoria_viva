import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/help_contact.dart';
import '../../core/models/home_display_mode.dart';
import '../../core/models/medication.dart';
import '../../core/models/medication_intake.dart';
import '../../core/models/routine_task.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/router/app_router.dart';
import '../../shared/utils/calendar_utils.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/account_entry_section.dart';
import '../../shared/widgets/active_patient_banner.dart';
import '../../shared/widgets/help_action_sheet.dart';
import '../../shared/widgets/section_header.dart';
import '../assistance/widgets/medication_take_button.dart';
import 'home_display_controls.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    final profileName = auth?.profile?.fullName;
    final greeting = profileName != null ? 'Hola, $profileName' : 'Hola';
    final todayLabel =
        DateFormat.EEEE('es').add_d().add_MMMM().format(DateTime.now());
    final alerts = ref.watch(careAlertsProvider).value ?? const [];
    final unread = alerts.where((alert) => alert.isUnread).length;
    final mode = ref.watch(homeDisplayModeProvider);
    final personOnly = mode == HomeDisplayMode.personOnly;
    final visit = mode == HomeDisplayMode.visit;
    final compact = personOnly || visit;
    final isCaregiver = auth?.profile?.role == UserRole.caregiver;
    final needsLink = isCaregiver && !ref.watch(hasLinkedPatientProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hoy'),
        actions: [
          IconButton(
            icon: Icon(
              visit
                  ? Icons.groups_outlined
                  : personOnly
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
            ),
            tooltip: 'Modo de Hoy',
            onPressed: () => showHomeDisplayModeSheet(context, ref),
          ),
          // En modos compactos ocultamos acciones secundarias (S1: demasiados iconos).
          if (!compact) ...[
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'Exportar el día',
              onPressed: () => _exportDay(context, ref),
            ),
            IconButton(
              icon: const Icon(Icons.ios_share_outlined),
              tooltip: 'Copia de seguridad',
              onPressed: () => exportAccountBackup(context, ref),
            ),
            IconButton(
              icon: const Icon(Icons.accessibility_new),
              tooltip: 'Accesibilidad',
              onPressed: () => context.push(AppRoutes.accessibility),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Mi perfil',
            onPressed: () => context.push(AppRoutes.profile),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!isCaregiver) const _SimplifiedModePrompt(),
            GestureDetector(
              onLongPress: () => showHomeDisplayModeSheet(context, ref),
              child: SectionHeader(
                title: greeting,
                description: mode == HomeDisplayMode.normal
                    ? _capitalize(todayLabel)
                    : '${_capitalize(todayLabel)} · ${mode.label}',
              ),
            ),
            const SizedBox(height: 20),
            if (auth?.isGuest ?? false) ...[
              const AccountEntrySection(),
              const SizedBox(height: 20),
            ],
            if (needsLink) ...[
              AccessibleCard(
                icon: Icons.link_off,
                title: 'Vincula a una persona',
                subtitle:
                    'Todavía no hay nadie vinculado. Genera o introduce el código para empezar.',
                color: const Color(0xFF8B3A3A),
                onTap: () => context.push(AppRoutes.linkPatient),
              ),
              const SizedBox(height: 16),
            ],
            if (!compact) const ActivePatientBanner(),
            if (!compact) const SizedBox(height: 16),
            if (!visit) const _HelpButton(),
            if (!compact && unread > 0) ...[
              const SizedBox(height: 16),
              AccessibleCard(
                icon: Icons.notifications_active_outlined,
                title: unread == 1 ? '1 aviso' : '$unread avisos',
                subtitle: 'Hay algo pendiente en la rutina, la medicación o las citas.',
                color: const Color(0xFF8B3A3A),
                onTap: () => context.push(AppRoutes.careAlerts),
              ),
            ],
            if (!visit) ...[
              const SizedBox(height: 24),
              const _MedicationNow(),
              const SizedBox(height: 16),
              const _RoutineNow(),
            ],
            const SizedBox(height: 16),
            const _SessionNow(),
            if (visit || !compact) ...[
              const SizedBox(height: 16),
              AccessibleCard(
                icon: Icons.photo_album_outlined,
                title: 'Álbum de recuerdos',
                subtitle: 'Fotos y frases de la familia.',
                color: const Color(0xFF2E7D5A),
                onTap: () => context.push(AppRoutes.album),
              ),
              const SizedBox(height: 16),
              const _NoteNow(),
            ],
            if (!compact) ...[
              const SizedBox(height: 16),
              const _MoodNow(),
              const SizedBox(height: 16),
              const _HydrationNow(),
              const SizedBox(height: 16),
              const _AppointmentsNow(),
              const SizedBox(height: 28),
              Text(
                'También puedes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              AccessibleCard(
                icon: Icons.chat_bubble_outline,
                title: 'Chat familiar',
                subtitle: 'Mensajes cortos con quien está vinculado.',
                onTap: () => context.push(AppRoutes.familyChat),
              ),
              const SizedBox(height: 16),
              AccessibleCard(
                icon: Icons.bedtime_outlined,
                title: 'Sueño',
                subtitle: 'Cómo dormiste anoche.',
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
                icon: Icons.insights_outlined,
                title: 'Historial de adherencia',
                subtitle: 'Tomas, rutina y sesiones de los últimos 7 días.',
                onTap: () => context.push(AppRoutes.adherence),
              ),
              const SizedBox(height: 16),
              AccessibleCard(
                icon: Icons.psychology_outlined,
                title: 'Estimulación cognitiva',
                subtitle: 'El resto de ejercicios, por si quieres elegir otro.',
                color: const Color(0xFF2E7D5A),
                onTap: () => context.push(AppRoutes.stimulation),
              ),
              const SizedBox(height: 16),
              AccessibleCard(
                icon: Icons.calendar_today_outlined,
                title: 'Asistencia y rutinas',
                subtitle: 'Rutina completa, medicación, citas y panel del cuidador.',
                color: const Color(0xFF8B5A2B),
                onTap: () => context.push(AppRoutes.routines),
              ),
            ] else ...[
              const SizedBox(height: 28),
              OutlinedButton(
                onPressed: () => showHomeDisplayModeSheet(context, ref),
                child: const Text('Cambiar modo de Hoy'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

Future<void> _exportDay(BuildContext context, WidgetRef ref) async {
  try {
    final summary = await ref.read(daySummaryProvider.future);
    final name = ref.read(authControllerProvider).value?.profile?.fullName;
    await ref.read(dayPdfServiceProvider).shareDaySummary(
          summary: summary,
          patientName: name,
        );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo exportar el día: $error')),
      );
    }
  }
}

class _SimplifiedModePrompt extends ConsumerStatefulWidget {
  const _SimplifiedModePrompt();

  @override
  ConsumerState<_SimplifiedModePrompt> createState() =>
      _SimplifiedModePromptState();
}

class _SimplifiedModePromptState extends ConsumerState<_SimplifiedModePrompt> {
  var _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checked) return;
    _checked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybePrompt());
  }

  Future<void> _maybePrompt() async {
    if (!mounted) return;
    final mode = ref.read(homeDisplayModeProvider);
    if (mode != HomeDisplayMode.normal) return;

    final service = ref.read(homeDisplayModeServiceProvider);
    if (await service.hasSeenSimplifiedPrompt()) return;
    if (!mounted) return;

    final useSimple = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('¿Pantalla más simple?'),
          content: const Text(
            'Puedes ver solo ayuda, medicación, rutina y la sesión de hoy. '
            'Así hay menos botones y es más fácil de usar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Dejar como está'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Usar modo simple'),
            ),
          ],
        );
      },
    );

    await service.markSimplifiedPromptSeen();
    if (!mounted) return;
    if (useSimple == true) {
      await ref
          .read(homeDisplayModeProvider.notifier)
          .setMode(HomeDisplayMode.personOnly);
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _HelpButton extends ConsumerWidget {
  const _HelpButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(helpContactsProvider).value ?? const [];
    final contact = primaryHelpContact(contacts);

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8B3A3A),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
        ),
        onPressed: () {
          if (contact == null) {
            context.push(AppRoutes.helpContact);
            return;
          }
          showHelpActionSheet(context, contact: contact);
        },
        icon: const Icon(Icons.phone_in_talk),
        label: Text(
          contact == null
              ? 'Configurar botón de ayuda'
              : 'Pedir ayuda a ${contact.displayName}',
        ),
      ),
    );
  }
}

class _MedicationNow extends ConsumerWidget {
  const _MedicationNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medications = ref.watch(medicationsProvider);
    final intakes =
        ref.watch(todayIntakesProvider).value ?? const <MedicationIntake>[];
    final theme = Theme.of(context);

    return medications.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        final next = _nextMedication(items, intakes, DateTime.now());
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Medicación', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                if (next == null)
                  const Text('No queda ninguna toma pendiente hoy.')
                else ...[
                  Text(
                    '${next.scheduledTime} · ${next.name}',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  MedicationTakeButton(
                    medication: next,
                    intake: intakeFor(intakes, next.id),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RoutineNow extends ConsumerWidget {
  const _RoutineNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(todayRoutineProvider);
    final theme = Theme.of(context);

    return tasks.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        final next = _nextTask(items, DateTime.now());
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rutina', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                if (next == null)
                  Text(
                    items.isEmpty
                        ? 'Hoy no hay actividades.'
                        : 'Rutina de hoy completada.',
                  )
                else
                  Text(
                    '${next.scheduledTime} · ${next.title}',
                    style: theme.textTheme.headlineSmall,
                  ),
                TextButton(
                  onPressed: () => context.push(AppRoutes.dailyRoutine),
                  child: const Text('Abrir la rutina'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SessionNow extends ConsumerWidget {
  const _SessionNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suggestion = ref.watch(dailySessionProvider);
    return suggestion.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (item) => AccessibleCard(
        icon: Icons.wb_sunny_outlined,
        title: 'Sesión de hoy',
        subtitle: item.reason,
        onTap: () => context.push(AppRoutes.dailySession),
      ),
    );
  }
}

class _MoodNow extends ConsumerWidget {
  const _MoodNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mood = ref.watch(moodTodayProvider);
    return mood.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (entry) => AccessibleCard(
        icon: Icons.sentiment_satisfied_alt_outlined,
        title: 'Estado de ánimo',
        subtitle: entry == null
            ? '¿Cómo te sientes hoy?'
            : '${entry.emoji} ${entry.label}',
        onTap: () => context.push(AppRoutes.mood),
      ),
    );
  }
}

class _HydrationNow extends ConsumerWidget {
  const _HydrationNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hydration = ref.watch(hydrationTodayProvider);
    return hydration.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (log) => AccessibleCard(
        icon: Icons.water_drop_outlined,
        title: 'Hidratación',
        subtitle: '${log.glasses} vaso(s) hoy',
        onTap: () => context.push(AppRoutes.hydration),
      ),
    );
  }
}

class _AppointmentsNow extends ConsumerWidget {
  const _AppointmentsNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentsProvider);
    final time = DateFormat.Hm('es');
    return appointments.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        final today = items
            .where((item) => DateKeys.isSameDay(item.scheduledAt, DateTime.now()))
            .toList();
        final next = today.isNotEmpty
            ? today.first
            : (items.isEmpty ? null : items.first);
        final subtitle = next == null
            ? 'No hay citas a la vista.'
            : '${DateFormat.MMMd('es').format(next.scheduledAt.toLocal())} · ${time.format(next.scheduledAt.toLocal())} · ${next.title}';
        return AccessibleCard(
          icon: Icons.event_outlined,
          title: 'Citas',
          subtitle: subtitle,
          color: const Color(0xFF8B5A2B),
          onTap: () => context.push(AppRoutes.appointments),
        );
      },
    );
  }
}

class _NoteNow extends ConsumerWidget {
  const _NoteNow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(dailyNotesProvider);
    return notes.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (items) {
        final latest = items.isEmpty ? null : items.first;
        return AccessibleCard(
          icon: Icons.sticky_note_2_outlined,
          title: 'Notas del día',
          subtitle: latest == null
              ? 'Una frase corta para quien acompaña.'
              : '${latest.authorName}: ${latest.body}',
          onTap: () => context.push(AppRoutes.dailyNotes),
        );
      },
    );
  }
}

Medication? _nextMedication(
  List<Medication> medications,
  List<MedicationIntake> intakes,
  DateTime now,
) {
  final pending = medications
      .where((medication) => intakeFor(intakes, medication.id) == null)
      .toList()
    ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
  if (pending.isEmpty) return null;
  final upcoming = pending
      .where((medication) => !ScheduleTimes.isDue(medication.scheduledTime, now))
      .toList();
  return upcoming.isNotEmpty ? upcoming.first : pending.first;
}

RoutineTask? _nextTask(List<RoutineTask> tasks, DateTime now) {
  final pending = tasks.where((task) => !task.isCompleted).toList()
    ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
  if (pending.isEmpty) return null;
  final upcoming = pending
      .where((task) => !ScheduleTimes.isDue(task.scheduledTime, now))
      .toList();
  return upcoming.isNotEmpty ? upcoming.first : pending.first;
}
