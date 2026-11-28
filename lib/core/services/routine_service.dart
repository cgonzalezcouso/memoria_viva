import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/routine_task.dart';
import '../models/routine_template.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class RoutineService {
  RoutineService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  static const _defaultTasks = [
    RoutineTask(
      id: '1',
      title: 'Desayunar',
      scheduledTime: '08:00',
      isCompleted: false,
    ),
    RoutineTask(
      id: '2',
      title: 'Tomar medicación de la mañana',
      scheduledTime: '09:00',
      isCompleted: false,
    ),
    RoutineTask(
      id: '3',
      title: 'Caminata corta',
      scheduledTime: '11:00',
      isCompleted: false,
    ),
    RoutineTask(
      id: '4',
      title: 'Almorzar',
      scheduledTime: '13:30',
      isCompleted: false,
    ),
    RoutineTask(
      id: '5',
      title: 'Actividad de memoria',
      scheduledTime: '16:00',
      isCompleted: false,
    ),
  ];

  Future<List<RoutineTemplate>> fetchTemplates({
    required String patientId,
  }) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      final rows = await _storage.loadJsonMaps(_templateKey(PatientIds.local));
      return rows.map(RoutineTemplate.fromJson).toList();
    }

    try {
      final response = await SupabaseConfig.client
          .from('routine_templates')
          .select()
          .eq('patient_id', patientId)
          .eq('active', true)
          .order('scheduled_time');

      return (response as List)
          .map((item) => RoutineTemplate.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<RoutineTemplate> addTemplate({
    required String patientId,
    required String title,
    required String scheduledTime,
    required List<int> daysOfWeek,
    String? notes,
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de guardar la rutina.');
    }
    if (daysOfWeek.isEmpty) {
      throw StateError('Elige al menos un día de la semana.');
    }

    final days = [...daysOfWeek]..sort();
    final template = RoutineTemplate(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      title: title.trim(),
      scheduledTime: scheduledTime,
      notes: notes?.trim(),
      daysOfWeek: days,
    );

    final saved = storesLocally(patientId)
        ? await _saveLocalTemplate(template)
        : await _insertRemoteTemplate(template);

    if (saved.daysOfWeek.contains(DateTime.now().weekday)) {
      final dateKey = DateKeys.today();
      final generated = await _isGenerated(patientId, dateKey);
      if (generated) {
        await _insertTask(
          patientId: patientId,
          dateKey: dateKey,
          task: _taskFromTemplate(saved),
        );
      }
    }

    return saved;
  }

  Future<void> deleteTemplate({
    required String patientId,
    required String templateId,
  }) async {
    if (storesLocally(patientId)) {
      final templates = await fetchTemplates(patientId: PatientIds.local);
      await _storage.saveJsonMaps(
        _templateKey(PatientIds.local),
        templates
            .where((item) => item.id != templateId)
            .map((item) => item.toLocalJson())
            .toList(),
      );
      return;
    }

    await SupabaseConfig.client
        .from('routine_templates')
        .delete()
        .eq('id', templateId);
  }

  Future<List<RoutineTask>> fetchTodayTasks({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];
    final dateKey = DateKeys.today();

    try {
      final templates = await fetchTemplates(patientId: patientId);
      final active = templates.where((item) => item.active).toList();
      if (active.isEmpty) {
        final stored = await _loadTasks(patientId, dateKey);
        if (stored.isNotEmpty) return _sorted(stored);
        return _defaultTasks;
      }

      final generated = await _isGenerated(patientId, dateKey);
      if (!generated) {
        final weekday = DateTime.now().weekday;
        for (final template in active) {
          if (!template.daysOfWeek.contains(weekday)) continue;
          await _insertTask(
            patientId: patientId,
            dateKey: dateKey,
            task: _taskFromTemplate(template),
          );
        }
        await _markGenerated(patientId, dateKey);
      }

      return _sorted(await _loadTasks(patientId, dateKey));
    } catch (_) {
      final stored = await _loadTasks(patientId, dateKey);
      if (stored.isNotEmpty) return _sorted(stored);
      return _defaultTasks;
    }
  }

  Future<void> toggleTask({
    required String patientId,
    required String taskId,
    required bool isCompleted,
  }) async {
    final dateKey = DateKeys.today();

    if (storesLocally(patientId)) {
      final tasks = await _storage.loadRoutineTasks(PatientIds.local, dateKey);
      final base = tasks.isNotEmpty ? tasks : List<RoutineTask>.from(_defaultTasks);
      final updated = base
          .map(
            (task) => task.id == taskId
                ? task.copyWith(isCompleted: isCompleted)
                : task,
          )
          .toList();
      await _saveLocalTasks(dateKey, updated);
      return;
    }

    try {
      await SupabaseConfig.client
          .from('routine_tasks')
          .update({'is_completed': isCompleted})
          .eq('id', taskId);
    } catch (_) {
      // Silenciar errores de red.
    }
  }

  Future<RoutineTask> addTask({
    required String patientId,
    required String title,
    required String scheduledTime,
    String? notes,
  }) async {
    final dateKey = DateKeys.today();
    final task = RoutineTask(
      id: _uuid.v4(),
      title: title.trim(),
      scheduledTime: scheduledTime,
      isCompleted: false,
      notes: notes?.trim(),
    );

    await _insertTask(patientId: patientId, dateKey: dateKey, task: task);
    return task;
  }

  Future<void> deleteTask({
    required String patientId,
    required String taskId,
  }) async {
    final dateKey = DateKeys.today();

    if (storesLocally(patientId)) {
      final existing = await _loadTasks(patientId, dateKey);
      await _saveLocalTasks(
        dateKey,
        existing.where((task) => task.id != taskId).toList(),
      );
      return;
    }

    await SupabaseConfig.client.from('routine_tasks').delete().eq('id', taskId);
  }

  RoutineTask _taskFromTemplate(RoutineTemplate template) {
    return RoutineTask(
      id: _uuid.v4(),
      title: template.title,
      scheduledTime: template.scheduledTime,
      isCompleted: false,
      notes: template.notes,
      templateId: template.id,
    );
  }

  Future<RoutineTemplate> _saveLocalTemplate(RoutineTemplate template) async {
    final templates = await fetchTemplates(patientId: PatientIds.local);
    await _storage.saveJsonMaps(
      _templateKey(PatientIds.local),
      [...templates, template].map((item) => item.toLocalJson()).toList(),
    );
    return template;
  }

  Future<RoutineTemplate> _insertRemoteTemplate(RoutineTemplate template) async {
    final response = await SupabaseConfig.client
        .from('routine_templates')
        .insert(template.toInsertJson())
        .select()
        .single();
    return RoutineTemplate.fromJson(response);
  }

  Future<void> _insertTask({
    required String patientId,
    required String dateKey,
    required RoutineTask task,
  }) async {
    if (storesLocally(patientId)) {
      final existing = await _loadTasks(patientId, dateKey);
      if (task.templateId != null &&
          existing.any((item) => item.templateId == task.templateId)) {
        return;
      }
      final updated = [...existing, task]..sort(
          (a, b) => a.scheduledTime.compareTo(b.scheduledTime),
        );
      await _saveLocalTasks(dateKey, updated);
      return;
    }

    try {
      await SupabaseConfig.client.from('routine_tasks').insert(
            task.toInsertJson(patientId: patientId, taskDate: dateKey),
          );
    } catch (error) {
      if (isDuplicateError(error)) return;
      rethrow;
    }
  }

  Future<List<RoutineTask>> _loadTasks(String patientId, String dateKey) async {
    if (storesLocally(patientId)) {
      return _storage.loadRoutineTasks(PatientIds.local, dateKey);
    }

    final response = await SupabaseConfig.client
        .from('routine_tasks')
        .select()
        .eq('patient_id', patientId)
        .eq('task_date', dateKey)
        .order('scheduled_time');

    return (response as List)
        .map((item) => RoutineTask.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveLocalTasks(
    String dateKey,
    List<RoutineTask> tasks,
  ) {
    return _storage.saveRoutineTasks(PatientIds.local, dateKey, tasks);
  }

  Future<bool> _isGenerated(String patientId, String dateKey) async {
    if (storesLocally(patientId)) {
      return _storage.loadFlag(_generatedKey(PatientIds.local, dateKey));
    }

    final response = await SupabaseConfig.client
        .from('routine_day_generations')
        .select('task_date')
        .eq('patient_id', patientId)
        .eq('task_date', dateKey);

    return (response as List).isNotEmpty;
  }

  Future<void> _markGenerated(String patientId, String dateKey) async {
    if (storesLocally(patientId)) {
      await _storage.saveFlag(_generatedKey(PatientIds.local, dateKey), true);
      return;
    }

    try {
      await SupabaseConfig.client.from('routine_day_generations').insert({
        'patient_id': patientId,
        'task_date': dateKey,
      });
    } catch (error) {
      if (isDuplicateError(error)) return;
      rethrow;
    }
  }

  List<RoutineTask> _sorted(List<RoutineTask> tasks) {
    final copy = [...tasks]..sort(
        (a, b) => a.scheduledTime.compareTo(b.scheduledTime),
      );
    return copy;
  }

  String _templateKey(String patientId) => 'routine_templates:$patientId';

  String _generatedKey(String patientId, String dateKey) =>
      'routine_generated:$patientId:$dateKey';
}
