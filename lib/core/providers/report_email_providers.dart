import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/patient_ids.dart';
import '../models/report_email_settings.dart';
import '../models/user_profile.dart';
import '../models/weekly_cognitive_report.dart';
import '../services/auth_service.dart';
import '../services/email_report_service.dart';
import '../services/report_email_settings_service.dart';
import '../services/report_email_storage.dart';
import 'app_providers.dart';
import 'auth_providers.dart';

final reportEmailStorageProvider = Provider<ReportEmailStorage>(
  (ref) => ReportEmailStorage(),
);

final reportEmailSettingsServiceProvider = Provider<ReportEmailSettingsService>(
  (ref) => ReportEmailSettingsService(ref.watch(reportEmailStorageProvider)),
);

final emailReportServiceProvider = Provider<EmailReportService>(
  (ref) => EmailReportService(ref.watch(pdfReportServiceProvider)),
);

final reportEmailSettingsProvider =
    FutureProvider<ReportEmailSettings>((ref) async {
  final patientId = ref.watch(activePatientIdProvider);
  return ref.read(reportEmailSettingsServiceProvider).fetch(patientId);
});

/// Comprueba y envía el informe semanal si corresponde (al abrir la app).
final autoSendWeeklyReportProvider = FutureProvider<void>((ref) async {
  final patientId = ref.watch(activePatientIdProvider);
  if (!PatientIds.canSyncToSupabase(patientId)) return;

  final settings = await ref.read(reportEmailSettingsProvider.future);
  if (!settings.shouldSendAutomatically(DateTime.now())) return;

  final report = await ref.read(weeklyReportProvider.future);
  if (!report.hasData) return;

  final patientName = await _resolvePatientName(ref, patientId);

  await ref.read(emailReportServiceProvider).sendWeeklyReport(
        report: report,
        patientId: patientId,
        recipientEmail: settings.recipientEmail,
        patientName: patientName,
      );

  await ref.read(reportEmailSettingsServiceProvider).markSent(patientId);
  ref.invalidate(reportEmailSettingsProvider);
  ref.invalidate(recentSecurityAuditProvider);
});

Future<void> sendWeeklyReportByEmail(
  WidgetRef ref, {
  required WeeklyCognitiveReport report,
  required String recipientEmail,
  String? patientName,
}) async {
  final patientId = ref.read(activePatientIdProvider);
  final resolvedName =
      patientName ?? await _resolvePatientName(ref, patientId);

  await ref.read(emailReportServiceProvider).sendWeeklyReport(
        report: report,
        patientId: patientId,
        recipientEmail: recipientEmail,
        patientName: resolvedName,
      );

  await ref.read(reportEmailSettingsServiceProvider).markSent(patientId);
  ref.invalidate(reportEmailSettingsProvider);
  ref.invalidate(recentSecurityAuditProvider);
}

Future<String?> _resolvePatientName(dynamic ref, String patientId) async {
  final auth = ref.read(authControllerProvider).value as AuthState?;
  final profile = auth?.profile;
  if (profile != null && profile.id == patientId) {
    return profile.fullName;
  }

  final linked =
      await ref.read(linkedPatientsProvider.future) as List<UserProfile>;
  for (final patient in linked) {
    if (patient.id == patientId) return patient.fullName;
  }

  return profile?.fullName;
}
