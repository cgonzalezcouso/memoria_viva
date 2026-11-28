import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/adherence_day.dart';
import '../models/appointment.dart';
import '../models/care_alert.dart';
import '../models/cognitive_session.dart';
import '../models/daily_note.dart';
import '../models/day_summary.dart';
import '../models/errand.dart';
import '../models/family_message.dart';
import '../models/help_contact.dart';
import '../models/home_display_mode.dart';
import '../models/hydration_log.dart';
import '../models/medication.dart';
import '../models/medication_intake.dart';
import '../models/mood_entry.dart';
import '../models/routine_task.dart';
import '../models/routine_template.dart';
import '../models/sleep_entry.dart';
import '../models/user_role.dart';
import '../models/weekly_cognitive_report.dart';
import '../models/family_memory.dart';
import '../services/account_backup_service.dart';
import '../services/adherence_service.dart';
import '../services/appointment_service.dart';
import '../services/care_alert_service.dart';
import '../services/cognitive_service.dart';
import '../services/daily_note_service.dart';
import '../services/daily_session_planner.dart';
import '../services/day_pdf_service.dart';
import '../services/errand_service.dart';
import '../services/family_chat_service.dart';
import '../services/family_memory_service.dart';
import '../services/family_photo_service.dart';
import '../services/help_contact_service.dart';
import '../services/home_display_mode_service.dart';
import '../services/hydration_service.dart';
import '../services/local_care_storage.dart';
import '../services/medication_intake_service.dart';
import '../services/medication_service.dart';
import '../services/mood_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_report_service.dart';
import '../services/routine_service.dart';
import '../services/sleep_service.dart';
import '../services/speech_service.dart';
import '../services/widget_sync_service.dart';
import '../../shared/utils/calendar_utils.dart';
import 'auth_providers.dart';

final localCareStorageProvider = Provider<LocalCareStorage>(
  (ref) => LocalCareStorage(),
);

final speechServiceProvider = Provider<SpeechService>((ref) {
  final service = SpeechService();
  ref.onDispose(service.dispose);
  return service;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(localCareStorageProvider));
});

final userRoleProvider = Provider<UserRole?>((ref) {
  final auth = ref.watch(authControllerProvider).value;
  return auth?.profile?.role;
});

final isCaregiverProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == UserRole.caregiver;
});

final cognitiveServiceProvider = Provider<CognitiveService>((ref) {
  return CognitiveService(ref.watch(localCareStorageProvider));
});

final routineServiceProvider = Provider<RoutineService>((ref) {
  return RoutineService(ref.watch(localCareStorageProvider));
});

final medicationServiceProvider = Provider<MedicationService>((ref) {
  return MedicationService(ref.watch(localCareStorageProvider));
});

final familyMemoryServiceProvider = Provider<FamilyMemoryService>((ref) {
  return FamilyMemoryService(ref.watch(localCareStorageProvider));
});

final pdfReportServiceProvider = Provider<PdfReportService>(
  (ref) => PdfReportService(),
);

final medicationIntakeServiceProvider = Provider<MedicationIntakeService>((ref) {
  return MedicationIntakeService(ref.watch(localCareStorageProvider));
});

final careAlertServiceProvider = Provider<CareAlertService>((ref) {
  return CareAlertService(ref.watch(localCareStorageProvider));
});

final dailyNoteServiceProvider = Provider<DailyNoteService>((ref) {
  return DailyNoteService(ref.watch(localCareStorageProvider));
});

final appointmentServiceProvider = Provider<AppointmentService>((ref) {
  return AppointmentService(ref.watch(localCareStorageProvider));
});

final helpContactServiceProvider = Provider<HelpContactService>((ref) {
  return HelpContactService(ref.watch(localCareStorageProvider));
});

final adherenceServiceProvider = Provider<AdherenceService>((ref) {
  return AdherenceService(ref.watch(localCareStorageProvider));
});

final dayPdfServiceProvider = Provider<DayPdfService>((ref) => DayPdfService());

final familyPhotoServiceProvider = Provider<FamilyPhotoService>(
  (ref) => FamilyPhotoService(),
);

final homeDisplayModeServiceProvider = Provider<HomeDisplayModeService>((ref) {
  return HomeDisplayModeService(ref.watch(localCareStorageProvider));
});

final homeDisplayModeProvider =
    NotifierProvider<HomeDisplayModeController, HomeDisplayMode>(
  HomeDisplayModeController.new,
);

class HomeDisplayModeController extends Notifier<HomeDisplayMode> {
  @override
  HomeDisplayMode build() {
    _load();
    return HomeDisplayMode.normal;
  }

  Future<void> _load() async {
    state = await ref.read(homeDisplayModeServiceProvider).load();
  }

  Future<void> setMode(HomeDisplayMode mode) async {
    state = mode;
    await ref.read(homeDisplayModeServiceProvider).save(mode);
  }
}

final hydrationServiceProvider = Provider<HydrationService>((ref) {
  return HydrationService(ref.watch(localCareStorageProvider));
});

final moodServiceProvider = Provider<MoodService>((ref) {
  return MoodService(ref.watch(localCareStorageProvider));
});

final familyChatServiceProvider = Provider<FamilyChatService>((ref) {
  return FamilyChatService(ref.watch(localCareStorageProvider));
});

final sleepServiceProvider = Provider<SleepService>((ref) {
  return SleepService(ref.watch(localCareStorageProvider));
});

final errandServiceProvider = Provider<ErrandService>((ref) {
  return ErrandService(ref.watch(localCareStorageProvider));
});

final accountBackupServiceProvider = Provider<AccountBackupService>(
  (ref) => AccountBackupService(),
);

final widgetSyncServiceProvider = Provider<WidgetSyncService>(
  (ref) => WidgetSyncService(),
);

final todayRoutineProvider = FutureProvider<List<RoutineTask>>((ref) async {
  final service = ref.watch(routineServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchTodayTasks(patientId: patientId);
});

final medicationsProvider = FutureProvider<List<Medication>>((ref) async {
  final service = ref.watch(medicationServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  final medications = await service.fetchMedications(patientId: patientId);
  return medications;
});

final allMedicationsProvider = FutureProvider<List<Medication>>((ref) async {
  final service = ref.watch(medicationServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchAllMedications(patientId: patientId);
});

final familyMemoriesProvider = FutureProvider<List<FamilyMemory>>((ref) async {
  final service = ref.watch(familyMemoryServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchActiveMemories(patientId: patientId);
});

final allFamilyMemoriesProvider = FutureProvider<List<FamilyMemory>>((ref) async {
  final service = ref.watch(familyMemoryServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchAllMemories(patientId: patientId);
});

final notificationsEnabledProvider = FutureProvider<bool>((ref) async {
  return ref.read(notificationServiceProvider).areRemindersEnabled();
});

final recentSessionsProvider =
    FutureProvider<List<CognitiveSession>>((ref) async {
  final service = ref.watch(cognitiveServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchRecentSessions(patientId: patientId);
});

final weeklyReportProvider = FutureProvider<WeeklyCognitiveReport>((ref) async {
  final service = ref.watch(cognitiveServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.buildWeeklyReport(patientId: patientId);
});

final routineTemplatesProvider = FutureProvider<List<RoutineTemplate>>((ref) async {
  final service = ref.watch(routineServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchTemplates(patientId: patientId);
});

final todayIntakesProvider = FutureProvider<List<MedicationIntake>>((ref) async {
  final service = ref.watch(medicationIntakeServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchForDate(patientId: patientId);
});

final dailyNotesProvider = FutureProvider<List<DailyNote>>((ref) async {
  final service = ref.watch(dailyNoteServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchNotes(patientId: patientId);
});

final appointmentsProvider = FutureProvider<List<Appointment>>((ref) async {
  final service = ref.watch(appointmentServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchUpcoming(patientId: patientId);
});

final helpContactsProvider = FutureProvider<List<HelpContact>>((ref) async {
  final service = ref.watch(helpContactServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchContacts(patientId: patientId);
});

final dailySessionProvider = FutureProvider<DailySessionSuggestion>((ref) async {
  final sessions = await ref.watch(recentSessionsProvider.future);
  return DailySessionPlanner.suggest(sessions);
});

final careAlertsProvider = FutureProvider<List<CareAlert>>((ref) async {
  final patientId = ref.watch(activePatientIdProvider);
  final tasks = await ref.watch(todayRoutineProvider.future);
  final medications = await ref.watch(medicationsProvider.future);
  final intakes = await ref.watch(todayIntakesProvider.future);
  final appointments = await ref.watch(appointmentsProvider.future);
  final service = ref.watch(careAlertServiceProvider);
  await service.evaluate(
    patientId: patientId,
    medications: medications,
    intakes: intakes,
    tasks: tasks,
    appointments: appointments,
  );

  final alerts = await service.fetchRecent(patientId: patientId);
  if (ref.watch(isCaregiverProvider)) {
    final unseen = await service.unseenUnread(alerts);
    if (unseen.isNotEmpty) {
      final notifications = ref.read(notificationServiceProvider);
      final message = unseen.length == 1
          ? unseen.first.message
          : 'Hay ${unseen.length} avisos nuevos.';
      await notifications.showCareAlert(message);
      await service.rememberNotified(unseen);
    }
  }
  return alerts;
});

final hydrationTodayProvider = FutureProvider<HydrationLog>((ref) async {
  final service = ref.watch(hydrationServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchToday(patientId: patientId);
});

final moodTodayProvider = FutureProvider<MoodEntry?>((ref) async {
  final service = ref.watch(moodServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchToday(patientId: patientId);
});

final sleepTodayProvider = FutureProvider<SleepEntry?>((ref) async {
  final service = ref.watch(sleepServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchToday(patientId: patientId);
});

final familyMessagesProvider = FutureProvider<List<FamilyMessage>>((ref) async {
  final service = ref.watch(familyChatServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchMessages(patientId: patientId);
});

final errandsProvider = FutureProvider<List<Errand>>((ref) async {
  final service = ref.watch(errandServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  return service.fetchErrands(patientId: patientId);
});

final scheduledRemindersProvider = FutureProvider<void>((ref) async {
  try {
    final medications = await ref.watch(medicationsProvider.future);
    final appointments = await ref.watch(appointmentsProvider.future);
    final sessions = await ref.watch(recentSessionsProvider.future);
    final intakes = await ref.watch(todayIntakesProvider.future);
    final help = primaryHelpContact(
      await ref.watch(helpContactsProvider.future),
    );
    final hydrationHours =
        await ref.read(hydrationServiceProvider).loadIntervalHours();
    final hasSessionToday = sessions.any(
      (session) => DateKeys.isSameDay(session.completedAt, DateTime.now()),
    );
    await ref.read(notificationServiceProvider).syncScheduledReminders(
          medications: medications,
          appointments: appointments,
          hasCognitiveSessionToday: hasSessionToday,
          hydrationIntervalHours: hydrationHours,
        );
    await ref.read(widgetSyncServiceProvider).sync(
          medications: medications,
          intakes: intakes,
          helpContact: help,
        );
  } catch (_) {
    // El aviso local no debe impedir usar el resto de la app.
  }
});

final adherenceWeekProvider = FutureProvider<AdherenceWeek>((ref) async {
  final service = ref.watch(adherenceServiceProvider);
  final patientId = ref.watch(activePatientIdProvider);
  final medications = await ref.watch(medicationsProvider.future);
  return service.buildWeek(patientId: patientId, medications: medications);
});

final daySummaryProvider = FutureProvider<DaySummary>((ref) async {
  ref.watch(activePatientIdProvider);
  final tasks = await ref.watch(todayRoutineProvider.future);
  final medications = await ref.watch(medicationsProvider.future);
  final intakes = await ref.watch(todayIntakesProvider.future);
  final appointments = await ref.watch(appointmentsProvider.future);
  final notes = await ref.watch(dailyNotesProvider.future);
  final sessions = await ref.watch(recentSessionsProvider.future);
  final today = DateTime.now();
  final todayNotes = notes.where((note) => note.noteDate == DateKeys.today()).toList();
  final todayAppointments = appointments
      .where((item) => DateKeys.isSameDay(item.scheduledAt, today))
      .toList();
  final sessionCount = sessions
      .where((session) => DateKeys.isSameDay(session.completedAt, today))
      .length;

  return DaySummary(
    date: today,
    tasks: tasks,
    medications: medications,
    intakes: intakes,
    appointments: todayAppointments,
    notes: todayNotes,
    cognitiveSessionsCount: sessionCount,
  );
});
