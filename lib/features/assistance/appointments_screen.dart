import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/appointment.dart';
import '../../core/models/appointment_status.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/utils/time_picker_utils.dart';
import '../../shared/widgets/info_banner.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _date = DateTime.now();
  String _time = '10:00';

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appointments = ref.watch(appointmentsProvider);
    final theme = Theme.of(context);
    final dateLabel = DateFormat.yMMMEd('es').format(_date);

    return Scaffold(
      appBar: AppBar(title: const Text('Citas')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message:
                'Médico, análisis u otra cita. Confirma si se asistió o se aplazó. '
                'Avisamos en este dispositivo una hora antes.',
          ),
          const SizedBox(height: 20),
          Text('Nueva cita', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Qué es',
              prefixIcon: Icon(Icons.event_outlined),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Día'),
            subtitle: Text(dateLabel),
            trailing: IconButton(
              icon: const Icon(Icons.calendar_month),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  helpText: 'Día de la cita',
                  cancelText: 'Cancelar',
                  confirmText: 'Aceptar',
                );
                if (picked != null) setState(() => _date = picked);
              },
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hora'),
            subtitle: Text(_time),
            trailing: IconButton(
              icon: const Icon(Icons.schedule),
              onPressed: () async {
                final picked = await pickTime(context, initialTime: _time);
                if (picked != null) setState(() => _time = picked);
              },
            ),
          ),
          TextField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Lugar (opcional)',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'Notas (opcional)',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _add,
              child: const Text('Guardar cita'),
            ),
          ),
          const SizedBox(height: 28),
          Text('Próximas', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          appointments.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudieron cargar las citas.'),
            data: (items) {
              if (items.isEmpty) return const Text('No hay citas pendientes.');
              final format = DateFormat.yMMMd('es').add_Hm();
              return Column(
                children: items
                    .map((item) => _AppointmentCard(appointment: item, format: format))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _add() async {
    final parts = _time.split(':');
    final scheduled = DateTime(
      _date.year,
      _date.month,
      _date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    try {
      await ref.read(appointmentServiceProvider).addAppointment(
            patientId: ref.read(activePatientIdProvider),
            title: _titleController.text,
            scheduledAt: scheduled,
            location: _locationController.text,
            notes: _notesController.text,
          );
      _titleController.clear();
      _locationController.clear();
      _notesController.clear();
      ref.invalidate(appointmentsProvider);
      ref.invalidate(scheduledRemindersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cita guardada')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    }
  }
}

class _AppointmentCard extends ConsumerWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.format,
  });

  final Appointment appointment;
  final DateFormat format;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(appointment.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              [
                format.format(appointment.scheduledAt.toLocal()),
                AppointmentStatus.label(appointment.status),
                if (appointment.location != null) appointment.location!,
                if (appointment.notes != null) appointment.notes!,
              ].join(' · '),
            ),
            if (appointment.isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _confirm(
                        ref,
                        AppointmentStatus.attended,
                      ),
                      child: const Text('Ya fui'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _confirm(
                        ref,
                        AppointmentStatus.postponed,
                      ),
                      child: const Text('Se aplazó'),
                    ),
                  ),
                ],
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Eliminar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await ref
                      .read(appointmentServiceProvider)
                      .deleteAppointment(appointment);
                  ref.invalidate(appointmentsProvider);
                  ref.invalidate(scheduledRemindersProvider);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(WidgetRef ref, String status) async {
    await ref.read(appointmentServiceProvider).confirmAppointment(
          appointment: appointment,
          status: status,
        );
    ref.invalidate(appointmentsProvider);
    ref.invalidate(scheduledRemindersProvider);
  }
}
