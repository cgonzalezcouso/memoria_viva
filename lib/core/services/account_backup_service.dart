import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/appointment.dart';
import '../models/daily_note.dart';
import '../models/errand.dart';
import '../models/family_memory.dart';
import '../models/family_message.dart';
import '../models/help_contact.dart';
import '../models/medication.dart';
import '../models/mood_entry.dart';
import '../models/routine_template.dart';
import '../models/sleep_entry.dart';

class AccountBackupPayload {
  const AccountBackupPayload({
    required this.exportedAt,
    required this.patientName,
    required this.medications,
    required this.templates,
    required this.appointments,
    required this.notes,
    required this.memories,
    required this.helpContacts,
    required this.errands,
    required this.messages,
    required this.mood,
    required this.sleep,
  });

  final DateTime exportedAt;
  final String? patientName;
  final List<Medication> medications;
  final List<RoutineTemplate> templates;
  final List<Appointment> appointments;
  final List<DailyNote> notes;
  final List<FamilyMemory> memories;
  final List<HelpContact> helpContacts;
  final List<Errand> errands;
  final List<FamilyMessage> messages;
  final MoodEntry? mood;
  final SleepEntry? sleep;

  Map<String, dynamic> toJson() {
    return {
      'app': 'Memoria Viva',
      'exported_at': exportedAt.toUtc().toIso8601String(),
      'patient_name': patientName,
      'medications': medications.map((item) => item.toLocalJson()).toList(),
      'routine_templates':
          templates.map((item) => item.toLocalJson()).toList(),
      'appointments': appointments.map((item) => item.toLocalJson()).toList(),
      'daily_notes': notes.map((item) => item.toLocalJson()).toList(),
      'family_memories': memories.map((item) => item.toLocalJson()).toList(),
      'help_contacts': helpContacts.map((item) => item.toLocalJson()).toList(),
      'errands': errands.map((item) => item.toLocalJson()).toList(),
      'family_messages': messages.map((item) => item.toLocalJson()).toList(),
      'mood_today': mood?.toLocalJson(),
      'sleep_today': sleep?.toLocalJson(),
    };
  }
}

class AccountBackupService {
  Future<void> shareBackup(AccountBackupPayload payload) async {
    final json = const JsonEncoder.withIndent('  ').convert(payload.toJson());
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filename = 'memoria_viva_copia_$stamp.json';

    if (kIsWeb) {
      await SharePlus.instance.share(
        ShareParams(text: json, subject: 'Copia de Memoria Viva'),
      );
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(json, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Copia de Memoria Viva',
        text: 'Copia de seguridad de Memoria Viva',
      ),
    );
  }
}
