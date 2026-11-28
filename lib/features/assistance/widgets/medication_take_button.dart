import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/models/medication.dart';
import '../../../core/models/medication_intake.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/providers/auth_providers.dart';

MedicationIntake? intakeFor(List<MedicationIntake> intakes, String medicationId) {
  for (final intake in intakes) {
    if (intake.medicationId == medicationId && intake.isTaken) return intake;
  }
  return null;
}

class MedicationTakeButton extends ConsumerWidget {
  const MedicationTakeButton({
    super.key,
    required this.medication,
    required this.intake,
  });

  final Medication medication;
  final MedicationIntake? intake;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (intake != null) {
      final hour = DateFormat.Hm('es').format(intake!.recordedAt.toLocal());
      return Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF2E7D5A)),
          const SizedBox(width: 8),
          Text('Tomada a las $hour'),
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        onPressed: () => _markTaken(context, ref),
        icon: const Icon(Icons.check, size: 28),
        label: const Text('Ya la tomé'),
      ),
    );
  }

  Future<void> _markTaken(BuildContext context, WidgetRef ref) async {
    final patientId = ref.read(activePatientIdProvider);
    try {
      await ref.read(medicationIntakeServiceProvider).markTaken(
            patientId: patientId,
            medicationId: medication.id,
          );
      ref.invalidate(todayIntakesProvider);
      ref.invalidate(careAlertsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Toma de ${medication.name} registrada')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    }
  }
}
