import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/appointment.dart';
import '../models/medication.dart';
import 'local_care_storage.dart';

class NotificationService {
  NotificationService(this._storage);

  final LocalCareStorage _storage;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();
      await _configureLocalTimeZone();

      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );

      _initialized = true;
    } catch (error, stackTrace) {
      debugPrint('NotificationService.initialize failed: $error\n$stackTrace');
    }
  }

  Future<void> _configureLocalTimeZone() async {
    final timeZoneInfo = await FlutterTimezone.getLocalTimezone().timeout(
      const Duration(seconds: 3),
      onTimeout: () => throw StateError('timezone timeout'),
    );
    final candidates = _timeZoneCandidates(timeZoneInfo.identifier);

    for (final candidate in candidates) {
      try {
        tz.setLocalLocation(tz.getLocation(candidate));
        return;
      } catch (_) {
        continue;
      }
    }

    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  /// Algunos dispositivos/emuladores devuelven IDs no IANA (p. ej. "GMT").
  List<String> _timeZoneCandidates(String identifier) {
    const aliases = {
      'GMT': 'UTC',
      'GMT0': 'UTC',
      'Greenwich': 'UTC',
      'Etc/Greenwich': 'UTC',
      'GMT+0': 'UTC',
      'GMT-0': 'UTC',
    };

    final normalized = aliases[identifier] ?? identifier;
    return {
      identifier,
      normalized,
      if (normalized != 'UTC') 'UTC',
      'Etc/UTC',
    }.toList();
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb || !_initialized) return false;

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    final androidGranted =
        await androidPlugin?.requestNotificationsPermission() ?? true;
    final iosGranted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        true;

    return androidGranted && iosGranted;
  }

  Future<void> syncScheduledReminders({
    required List<Medication> medications,
    required List<Appointment> appointments,
    bool hasCognitiveSessionToday = false,
    int hydrationIntervalHours = 2,
  }) async {
    if (kIsWeb || !_initialized) return;

    final enabled = await _storage.areNotificationsEnabled();
    await _plugin.cancelAll();

    if (enabled) {
      for (final medication in medications.where((med) => med.active)) {
        await _scheduleMedication(medication);
      }
      if (!hasCognitiveSessionToday) {
        await _scheduleSessionReminder();
      }
      await _scheduleHydrationReminders(hydrationIntervalHours);
    }

    for (final appointment in appointments.where((item) => item.isPending)) {
      await _scheduleAppointment(appointment);
      await _scheduleCaregiverAppointmentReminder(appointment);
    }
  }

  Future<void> showCareAlert(String message) async {
    if (kIsWeb || !_initialized) return;
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;

    await _plugin.show(
      id: 400000 + (trimmed.hashCode.abs() % 80000),
      title: 'Aviso de Memoria Viva',
      body: trimmed,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'care_alerts_silent' : 'care_alerts',
          silent ? 'Avisos al cuidador (sin sonido)' : 'Avisos al cuidador',
          channelDescription: 'Avisos cuando falta una toma o la rutina va atrasada',
          importance: Importance.max,
          priority: Priority.high,
          playSound: !silent,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
        ),
      ),
    );
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    await _storage.setNotificationsEnabled(enabled);
  }

  Future<bool> areRemindersEnabled() => _storage.areNotificationsEnabled();

  Future<void> _scheduleMedication(Medication medication) async {
    final parts = medication.scheduledTime.split(':');
    if (parts.length != 2) return;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final notificationId = medication.id.hashCode.abs() % 100000;
    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;
    final channelId =
        silent ? 'medication_reminders_silent' : 'medication_reminders';
    final channelName = silent
        ? 'Recordatorios de medicación (sin sonido)'
        : 'Recordatorios de medicación';

    await _plugin.zonedSchedule(
      id: notificationId,
      title: 'Hora de tu medicación',
      body: '${medication.name} — ${medication.scheduledTime}',
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: silent
              ? 'Avisos visuales sin sonido para medicación'
              : 'Avisos diarios para tomar medicación a la hora indicada',
          importance: Importance.max,
          priority: Priority.high,
          playSound: !silent,
          enableVibration: true,
          styleInformation: BigTextStyleInformation(
            '${medication.name} — ${medication.scheduledTime}\n'
            'Es la hora de tomar tu medicación.',
          ),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleSessionReminder() async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      16,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;

    await _plugin.zonedSchedule(
      id: 310001,
      title: 'Sesión de hoy',
      body: 'Todavía puedes hacer un ejercicio corto de estimulación.',
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'session_reminders_silent' : 'session_reminders',
          silent ? 'Sesión cognitiva (sin sonido)' : 'Sesión cognitiva',
          channelDescription: 'Recordatorio suave si aún no hay sesión',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          playSound: !silent,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleAppointment(Appointment appointment) async {
    final now = tz.TZDateTime.now(tz.local);
    final start = tz.TZDateTime.from(appointment.scheduledAt.toLocal(), tz.local);
    if (!start.isAfter(now)) return;

    var when = start.subtract(const Duration(hours: 1));
    if (!when.isAfter(now)) {
      when = start.subtract(const Duration(minutes: 15));
    }
    if (!when.isAfter(now)) return;

    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;
    final clock = '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';

    await _plugin.zonedSchedule(
      id: 200000 + (appointment.id.hashCode.abs() % 80000),
      title: 'Cita próxima',
      body: '${appointment.title} — $clock',
      scheduledDate: when,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'appointment_reminders_silent' : 'appointment_reminders',
          silent ? 'Citas (sin sonido)' : 'Citas',
          channelDescription: 'Aviso antes de una cita',
          importance: Importance.max,
          priority: Priority.high,
          playSound: !silent,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _scheduleCaregiverAppointmentReminder(
    Appointment appointment,
  ) async {
    final now = tz.TZDateTime.now(tz.local);
    final start = tz.TZDateTime.from(appointment.scheduledAt.toLocal(), tz.local);
    if (!start.isAfter(now)) return;

    var when = start.subtract(const Duration(hours: 20));
    if (!when.isAfter(now)) {
      when = start.subtract(const Duration(hours: 4));
    }
    if (!when.isAfter(now)) return;

    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;
    final clock =
        '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';

    await _plugin.zonedSchedule(
      id: 250000 + (appointment.id.hashCode.abs() % 40000),
      title: 'Cita para el cuidador',
      body: '${appointment.title} — $clock',
      scheduledDate: when,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          silent ? 'caregiver_appointments_silent' : 'caregiver_appointments',
          silent ? 'Citas (cuidador, sin sonido)' : 'Citas (cuidador)',
          channelDescription: 'Aviso anticipado de citas para el entorno de apoyo',
          importance: Importance.high,
          priority: Priority.high,
          playSound: !silent,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _scheduleHydrationReminders(int intervalHours) async {
    final hours = intervalHours.clamp(1, 6);
    final now = tz.TZDateTime.now(tz.local);
    final accessibility = await _storage.loadAccessibilitySettings();
    final silent = accessibility.silentNotifications;

    for (var hour = 9; hour <= 21; hour += hours) {
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        id: 320000 + hour,
        title: 'Beber agua',
        body: 'Un vaso de agua mantiene el día más claro.',
        scheduledDate: scheduled,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            silent ? 'hydration_silent' : 'hydration',
            silent ? 'Hidratación (sin sonido)' : 'Hidratación',
            channelDescription: 'Recordatorios suaves para beber agua',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            playSound: !silent,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: !silent,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }
}
