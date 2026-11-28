import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:image_picker/image_picker.dart';

import '../../core/models/family_memory.dart';
import '../../core/models/routine_template.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/utils/time_picker_utils.dart';
import '../../shared/widgets/info_banner.dart';

class ManageCareScreen extends ConsumerWidget {
  const ManageCareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCaregiver = ref.watch(isCaregiverProvider);

    if (!isCaregiver) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gestionar rutinas')),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: InfoBanner(
            message: 'Solo los cuidadores pueden personalizar rutinas y medicación.',
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Personalizar cuidados'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Rutina diaria', icon: Icon(Icons.checklist_rtl)),
              Tab(text: 'Medicación', icon: Icon(Icons.medication_outlined)),
              Tab(text: 'Familia', icon: Icon(Icons.family_restroom_outlined)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ManageRoutinesTab(),
            _ManageMedicationsTab(),
            _ManageFamilyMemoriesTab(),
          ],
        ),
      ),
    );
  }
}

class _ManageRoutinesTab extends ConsumerStatefulWidget {
  const _ManageRoutinesTab();

  @override
  ConsumerState<_ManageRoutinesTab> createState() => _ManageRoutinesTabState();
}

class _ManageRoutinesTabState extends ConsumerState<_ManageRoutinesTab> {
  final _titleController = TextEditingController();
  String _scheduledTime = '09:00';
  bool _repeats = false;
  final Set<int> _days = {1, 2, 3, 4, 5, 6, 7};

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _addTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final patientId = ref.read(activePatientIdProvider);
    final service = ref.read(routineServiceProvider);
    try {
      if (_repeats) {
        await service.addTemplate(
          patientId: patientId,
          title: title,
          scheduledTime: _scheduledTime,
          daysOfWeek: _days.toList(),
        );
        ref.invalidate(routineTemplatesProvider);
      } else {
        await service.addTask(
          patientId: patientId,
          title: title,
          scheduledTime: _scheduledTime,
        );
      }
      ref.invalidate(todayRoutineProvider);
      _titleController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _repeats
                  ? 'La actividad se repetirá cada semana'
                  : 'Actividad añadida para hoy',
            ),
          ),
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

  Future<void> _deleteTask(String taskId) async {
    final patientId = ref.read(activePatientIdProvider);
    await ref.read(routineServiceProvider).deleteTask(
          patientId: patientId,
          taskId: taskId,
        );
    ref.invalidate(todayRoutineProvider);
  }

  Future<void> _deleteTemplate(String templateId) async {
    final patientId = ref.read(activePatientIdProvider);
    await ref.read(routineServiceProvider).deleteTemplate(
          patientId: patientId,
          templateId: templateId,
        );
    ref.invalidate(routineTemplatesProvider);
    ref.invalidate(todayRoutineProvider);
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(todayRoutineProvider);
    final templatesAsync = ref.watch(routineTemplatesProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const InfoBanner(
          message:
              'Puedes añadir algo solo para hoy o una actividad que se repite '
              'los días que elijas. La de hoy se crea sola cada mañana.',
        ),
        const SizedBox(height: 20),
        Text('Nueva actividad', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _titleController,
          decoration: const InputDecoration(
            labelText: 'Nombre de la actividad',
            prefixIcon: Icon(Icons.edit_outlined),
          ),
        ),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hora'),
          subtitle: Text(_scheduledTime, style: theme.textTheme.titleMedium),
          trailing: IconButton(
            icon: const Icon(Icons.schedule),
            onPressed: () async {
              final picked = await pickTime(context, initialTime: _scheduledTime);
              if (picked != null) setState(() => _scheduledTime = picked);
            },
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Repetir cada semana'),
          value: _repeats,
          onChanged: (value) => setState(() => _repeats = value),
        ),
        if (_repeats) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final day in RoutineTemplate.dayLabels.entries)
                FilterChip(
                  label: Text(day.value),
                  selected: _days.contains(day.key),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _days.add(day.key);
                      } else {
                        _days.remove(day.key);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _addTask,
            child: Text(_repeats ? 'Guardar rutina semanal' : 'Añadir solo hoy'),
          ),
        ),
        const SizedBox(height: 28),
        Text('Se repite', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        templatesAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => const Text('No se pudieron cargar las rutinas.'),
          data: (templates) {
            if (templates.isEmpty) {
              return const Text('Todavía no hay actividades que se repitan.');
            }
            return Column(
              children: templates
                  .map(
                    (template) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(template.title),
                        subtitle: Text(
                          '${template.scheduledTime} · ${template.daysLabel}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Eliminar',
                          onPressed: () => _deleteTemplate(template.id),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        Text('Actividades de hoy', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        tasksAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => const Text('No se pudo cargar la rutina.'),
          data: (tasks) {
            if (tasks.isEmpty) {
              return const Text('No hay actividades configuradas.');
            }

            return Column(
              children: tasks
                  .map(
                    (task) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(task.title),
                        subtitle: Text('Hora: ${task.scheduledTime}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Eliminar',
                          onPressed: () => _deleteTask(task.id),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ManageMedicationsTab extends ConsumerStatefulWidget {
  const _ManageMedicationsTab();

  @override
  ConsumerState<_ManageMedicationsTab> createState() =>
      _ManageMedicationsTabState();
}

class _ManageMedicationsTabState extends ConsumerState<_ManageMedicationsTab> {
  final _nameController = TextEditingController();
  final _instructionsController = TextEditingController();
  final Set<String> _times = {'09:00'};

  @override
  void dispose() {
    _nameController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _addMedication() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    if (_times.isEmpty) return;

    final patientId = ref.read(activePatientIdProvider);
    final created = await ref.read(medicationServiceProvider).addMedicationDoses(
          patientId: patientId,
          name: name,
          scheduledTimes: _times.toList(),
          instructions: _instructionsController.text.trim().isEmpty
              ? null
              : _instructionsController.text.trim(),
        );

    ref.invalidate(medicationsProvider);
    ref.invalidate(allMedicationsProvider);
    ref.invalidate(scheduledRemindersProvider);
    _nameController.clear();
    _instructionsController.clear();
    setState(() {
      _times
        ..clear()
        ..add('09:00');
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            created.length == 1
                ? 'Medicamento añadido'
                : 'Medicamento añadido con ${created.length} tomas',
          ),
        ),
      );
    }
  }

  Future<void> _deleteMedication(String medicationId) async {
    final patientId = ref.read(activePatientIdProvider);
    final all = await ref.read(medicationServiceProvider).fetchAllMedications(
          patientId: patientId,
        );
    final medication = all.firstWhere((med) => med.id == medicationId);

    await ref.read(medicationServiceProvider).deleteMedication(medication);
    ref.invalidate(medicationsProvider);
    ref.invalidate(allMedicationsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final medsAsync = ref.watch(allMedicationsProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const InfoBanner(
          message:
              'Puedes marcar varias horas para el mismo medicamento '
              '(por ejemplo mañana y noche). Cada hora es una toma.',
        ),
        const SizedBox(height: 20),
        Text('Nuevo medicamento', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Nombre del medicamento',
            prefixIcon: Icon(Icons.medication_outlined),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _instructionsController,
          decoration: const InputDecoration(
            labelText: 'Instrucciones (opcional)',
            prefixIcon: Icon(Icons.notes_outlined),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        Text('Horas de toma', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final time in (_times.toList()..sort()))
              InputChip(
                label: Text(time),
                onDeleted: () => setState(() => _times.remove(time)),
              ),
            ActionChip(
              avatar: const Icon(Icons.add),
              label: const Text('Añadir hora'),
              onPressed: () async {
                final picked = await pickTime(
                  context,
                  initialTime: _times.isEmpty ? '09:00' : _times.first,
                );
                if (picked != null) setState(() => _times.add(picked));
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _addMedication,
            child: const Text('Añadir medicamento'),
          ),
        ),
        const SizedBox(height: 28),
        Text('Medicamentos configurados', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        medsAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => const Text('No se pudo cargar la medicación.'),
          data: (medications) {
            final active = medications.where((med) => med.active).toList();
            if (active.isEmpty) {
              return const Text('No hay medicamentos configurados.');
            }

            return Column(
              children: active
                  .map(
                    (med) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(med.name),
                        subtitle: Text(
                          'Hora: ${med.scheduledTime}'
                          '${med.instructions != null ? '\n${med.instructions}' : ''}',
                        ),
                        isThreeLine: med.instructions != null,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Eliminar',
                          onPressed: () => _deleteMedication(med.id),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _ManageFamilyMemoriesTab extends ConsumerStatefulWidget {
  const _ManageFamilyMemoriesTab();

  @override
  ConsumerState<_ManageFamilyMemoriesTab> createState() =>
      _ManageFamilyMemoriesTabState();
}

class _ManageFamilyMemoriesTabState extends ConsumerState<_ManageFamilyMemoriesTab> {
  final _nameController = TextEditingController();
  final _relationshipController = TextEditingController();
  final _storyController = TextEditingController();
  final _photoController = TextEditingController();
  String _emoji = '👤';

  static const _emojiOptions = ['👤', '👩', '👨', '👵', '👴', '👦', '👧', '👩‍🦳', '👨‍🦳'];

  @override
  void dispose() {
    _nameController.dispose();
    _relationshipController.dispose();
    _storyController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final patientId = ref.read(activePatientIdProvider);
      final extension = picked.name.contains('.')
          ? picked.name.split('.').last
          : 'jpg';
      final url = await ref.read(familyPhotoServiceProvider).storePhoto(
            patientId: patientId,
            bytes: bytes,
            extension: extension,
          );
      setState(() => _photoController.text = url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto lista para el recuerdo')),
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

  Future<void> _addMemory() async {
    final name = _nameController.text.trim();
    final relationship = _relationshipController.text.trim();
    if (name.isEmpty || relationship.isEmpty) return;

    final patientId = ref.read(activePatientIdProvider);
    await ref.read(familyMemoryServiceProvider).addMemory(
          patientId: patientId,
          displayName: name,
          relationship: relationship,
          emoji: _emoji,
          story: _storyController.text,
          photoUrl: _photoController.text,
        );

    ref.invalidate(familyMemoriesProvider);
    ref.invalidate(allFamilyMemoriesProvider);
    _nameController.clear();
    _relationshipController.clear();
    _storyController.clear();
    _photoController.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recuerdo familiar añadido')),
      );
    }
  }

  Future<void> _editMemory(FamilyMemory memory) async {
    final storyController = TextEditingController(text: memory.story ?? '');
    final photoController = TextEditingController(text: memory.photoUrl ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(memory.displayName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: storyController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Frase para el álbum',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: photoController,
                decoration: const InputDecoration(
                  labelText: 'Enlace de la foto (opcional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                try {
                  final picked = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1600,
                    imageQuality: 85,
                  );
                  if (picked == null) return;
                  final bytes = await picked.readAsBytes();
                  final patientId = ref.read(activePatientIdProvider);
                  final extension = picked.name.contains('.')
                      ? picked.name.split('.').last
                      : 'jpg';
                  final url = await ref.read(familyPhotoServiceProvider).storePhoto(
                        patientId: patientId,
                        bytes: bytes,
                        extension: extension,
                      );
                  photoController.text = url;
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$error')),
                    );
                  }
                }
              },
              child: const Text('Foto'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      final story = storyController.text.trim();
      final photo = photoController.text.trim();
      await ref.read(familyMemoryServiceProvider).updateMemory(
            memory.withStory(
              story: story.isEmpty ? null : story,
              photoUrl: photo.isEmpty ? null : photo,
            ),
          );
      ref.invalidate(familyMemoriesProvider);
      ref.invalidate(allFamilyMemoriesProvider);
    }
    storyController.dispose();
    photoController.dispose();
  }

  Future<void> _deleteMemory(String memoryId) async {
    final patientId = ref.read(activePatientIdProvider);
    final all = await ref.read(familyMemoryServiceProvider).fetchAllMemories(
          patientId: patientId,
        );
    final memory = all.firstWhere((m) => m.id == memoryId);

    await ref.read(familyMemoryServiceProvider).deleteMemory(memory);
    ref.invalidate(familyMemoriesProvider);
    ref.invalidate(allFamilyMemoriesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final memoriesAsync = ref.watch(allFamilyMemoriesProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const InfoBanner(
          message:
              'Estos recuerdos alimentan el álbum y el ejercicio de familia. '
              'Añade una frase corta y una foto de la galería o un enlace.',
        ),
        const SizedBox(height: 20),
        Text('Nueva persona', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _relationshipController,
          decoration: const InputDecoration(
            labelText: 'Relación (ej. hija, nieto)',
            prefixIcon: Icon(Icons.people_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _storyController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Frase para el álbum',
            prefixIcon: Icon(Icons.chat_bubble_outline),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _photoController,
          decoration: const InputDecoration(
            labelText: 'Foto o enlace (opcional)',
            prefixIcon: Icon(Icons.photo_outlined),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickPhoto,
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Elegir foto del dispositivo'),
        ),
        const SizedBox(height: 12),
        Text('Icono', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _emojiOptions.map((emoji) {
            final selected = emoji == _emoji;
            return ChoiceChip(
              label: Text(emoji, style: const TextStyle(fontSize: 24)),
              selected: selected,
              onSelected: (_) => setState(() => _emoji = emoji),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _addMemory,
            child: const Text('Añadir persona'),
          ),
        ),
        const SizedBox(height: 28),
        Text('Personas configuradas', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        memoriesAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => const Text('No se pudieron cargar los recuerdos.'),
          data: (memories) {
            if (memories.isEmpty) {
              return const Text('No hay personas configuradas.');
            }

            return Column(
              children: memories
                  .map(
                    (memory) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Text(memory.emoji, style: const TextStyle(fontSize: 32)),
                        title: Text(memory.displayName),
                        subtitle: Text(
                          memory.story == null || memory.story!.trim().isEmpty
                              ? memory.relationship
                              : '${memory.relationship}\n${memory.story}',
                        ),
                        isThreeLine: memory.story != null && memory.story!.trim().isNotEmpty,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Editar frase',
                              onPressed: () => _editMemory(memory),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Eliminar',
                              onPressed: () => _deleteMemory(memory.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}
