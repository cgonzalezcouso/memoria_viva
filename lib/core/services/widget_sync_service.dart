import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/help_contact.dart';
import '../models/medication.dart';
import '../models/medication_intake.dart';

/// Actualiza el widget de Android con la siguiente toma y el contacto de ayuda.
class WidgetSyncService {
  static const androidName = 'MemoriaVivaWidgetProvider';

  Future<void> sync({
    required List<Medication> medications,
    required List<MedicationIntake> intakes,
    HelpContact? helpContact,
  }) async {
    if (kIsWeb) return;
    try {
      final taken = {
        for (final intake in intakes)
          if (intake.isTaken) intake.medicationId,
      };
      final pending = medications
          .where((med) => med.active && !taken.contains(med.id))
          .toList()
        ..sort((a, b) => a.scheduledTime.compareTo(b.scheduledTime));
      final next = pending.isEmpty ? null : pending.first;

      await HomeWidget.saveWidgetData<String>(
        'title',
        next == null ? 'Memoria Viva' : 'Próxima toma',
      );
      await HomeWidget.saveWidgetData<String>(
        'message',
        next == null
            ? 'No queda medicación pendiente'
            : '${next.scheduledTime} · ${next.name}',
      );
      await HomeWidget.saveWidgetData<String>(
        'help',
        helpContact == null
            ? 'Configura el botón de ayuda'
            : 'Ayuda: ${helpContact.displayName}',
      );
      await HomeWidget.updateWidget(androidName: androidName);
    } catch (error, stackTrace) {
      debugPrint('WidgetSyncService failed: $error\n$stackTrace');
    }
  }
}
