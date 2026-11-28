import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../shared/widgets/section_header.dart';

class UsabilityFeedbackScreen extends StatefulWidget {
  const UsabilityFeedbackScreen({super.key});

  @override
  State<UsabilityFeedbackScreen> createState() =>
      _UsabilityFeedbackScreenState();
}

class _UsabilityFeedbackScreenState extends State<UsabilityFeedbackScreen> {
  final _participantController = TextEditingController();
  final _taskController = TextEditingController();
  final _observationController = TextEditingController();
  final _quoteController = TextEditingController();
  String _role = 'persona';
  String _severity = 'S2';
  String _outcome = 'con_pista';
  final List<_UsabilityNote> _notes = [];

  @override
  void dispose() {
    _participantController.dispose();
    _taskController.dispose();
    _observationController.dispose();
    _quoteController.dispose();
    super.dispose();
  }

  void _addNote() {
    final task = _taskController.text.trim();
    final observation = _observationController.text.trim();
    if (task.isEmpty || observation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Indica la tarea y la observación.')),
      );
      return;
    }

    setState(() {
      _notes.add(
        _UsabilityNote(
          at: DateTime.now(),
          participant: _participantController.text.trim().isEmpty
              ? 'Sin código'
              : _participantController.text.trim(),
          role: _role,
          task: task,
          observation: observation,
          quote: _quoteController.text.trim(),
          severity: _severity,
          outcome: _outcome,
        ),
      );
      _taskController.clear();
      _observationController.clear();
      _quoteController.clear();
    });
  }

  Future<void> _export() async {
    if (_notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aún no hay notas que exportar.')),
      );
      return;
    }

    final buffer = StringBuffer()
      ..writeln('Memoria Viva — notas de usabilidad')
      ..writeln('Exportado: ${DateFormat.yMd().add_Hm().format(DateTime.now())}')
      ..writeln('');

    for (final note in _notes) {
      buffer
        ..writeln('---')
        ..writeln('Hora: ${DateFormat.Hm().format(note.at)}')
        ..writeln('Participante: ${note.participant} (${note.role})')
        ..writeln('Tarea: ${note.task}')
        ..writeln('Resultado: ${note.outcome}')
        ..writeln('Severidad: ${note.severity}')
        ..writeln('Observación: ${note.observation}');
      if (note.quote.isNotEmpty) {
        buffer.writeln('Cita: "${note.quote}"');
      }
      buffer.writeln('');
    }

    await SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject: 'Notas usabilidad Memoria Viva',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notas de usabilidad'),
        actions: [
          IconButton(
            tooltip: 'Exportar',
            onPressed: _export,
            icon: const Icon(Icons.ios_share_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionHeader(
            title: 'Sesión de prueba',
            description:
                'Para el observador durante pruebas con usuarios reales. '
                'No sustituye el consentimiento ni el protocolo en docs/.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _participantController,
            decoration: const InputDecoration(
              labelText: 'Código de participante (P1, C2…)',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _role,
            decoration: const InputDecoration(labelText: 'Perfil'),
            items: const [
              DropdownMenuItem(value: 'persona', child: Text('Persona')),
              DropdownMenuItem(value: 'cuidador', child: Text('Cuidador')),
              DropdownMenuItem(value: 'ambos', child: Text('Pareja / ambos')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _role = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _taskController,
            decoration: const InputDecoration(
              labelText: 'Tarea (ej. Sesión de hoy)',
              prefixIcon: Icon(Icons.checklist_outlined),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _outcome,
            decoration: const InputDecoration(labelText: 'Resultado'),
            items: const [
              DropdownMenuItem(value: 'sola', child: Text('Completada sola')),
              DropdownMenuItem(
                value: 'con_pista',
                child: Text('Completada con pista'),
              ),
              DropdownMenuItem(value: 'fallida', child: Text('Fallida')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _outcome = value);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _severity,
            decoration: const InputDecoration(labelText: 'Severidad'),
            items: const [
              DropdownMenuItem(value: 'S1', child: Text('S1 · bloquea')),
              DropdownMenuItem(value: 'S2', child: Text('S2 · confusión')),
              DropdownMenuItem(value: 'S3', child: Text('S3 · roce')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _severity = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _observationController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Observación',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _quoteController,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Cita literal (opcional)',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _addNote,
              icon: const Icon(Icons.add),
              label: const Text('Añadir nota'),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _export,
            icon: const Icon(Icons.share_outlined),
            label: Text('Exportar ${_notes.length} nota(s)'),
          ),
          const SizedBox(height: 24),
          Text('Registro de la sesión', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_notes.isEmpty)
            Text(
              'Todavía no hay notas.',
              style: theme.textTheme.bodyMedium,
            )
          else
            ..._notes.reversed.map(
              (note) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text('${note.severity} · ${note.task}'),
                  subtitle: Text(
                    '${note.role} · ${note.outcome} · ${note.observation}',
                  ),
                  isThreeLine: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UsabilityNote {
  const _UsabilityNote({
    required this.at,
    required this.participant,
    required this.role,
    required this.task,
    required this.observation,
    required this.quote,
    required this.severity,
    required this.outcome,
  });

  final DateTime at;
  final String participant;
  final String role;
  final String task;
  final String observation;
  final String quote;
  final String severity;
  final String outcome;
}
