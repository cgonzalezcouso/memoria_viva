import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/daily_note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/utils/calendar_utils.dart';
import '../../shared/widgets/info_banner.dart';

class DailyNotesScreen extends ConsumerStatefulWidget {
  const DailyNotesScreen({super.key});

  @override
  ConsumerState<DailyNotesScreen> createState() => _DailyNotesScreenState();
}

class _DailyNotesScreenState extends ConsumerState<DailyNotesScreen> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(dailyNotesProvider);
    final auth = ref.watch(authControllerProvider).value;
    final authorId = auth?.profile?.id;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notas del día')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message:
                'Una frase breve para la familia. No es una historia clínica.',
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            maxLength: 500,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Nota',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : () => _save(authorId),
              child: Text(_saving ? 'Guardando…' : 'Guardar nota'),
            ),
          ),
          const SizedBox(height: 28),
          Text('Recientes', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          notes.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudieron cargar las notas.'),
            data: (items) {
              if (items.isEmpty) {
                return const Text('Todavía no hay notas.');
              }
              return Column(
                children: [
                  for (final note in items) _NoteTile(note: note, authorId: authorId),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _save(String? authorId) async {
    final patientId = ref.read(activePatientIdProvider);
    final profile = ref.read(authControllerProvider).value?.profile;
    setState(() => _saving = true);
    try {
      await ref.read(dailyNoteServiceProvider).addNote(
            patientId: patientId,
            authorId: authorId ?? patientId,
            authorName: profile?.fullName ?? 'En este dispositivo',
            body: _controller.text,
          );
      _controller.clear();
      ref.invalidate(dailyNotesProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _NoteTile extends ConsumerWidget {
  const _NoteTile({required this.note, required this.authorId});

  final DailyNote note;
  final String? authorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = authorId == null || note.authorId == authorId;
    final when = DateFormat.MMMd('es').add_Hm().format(note.createdAt.toLocal());
    final today = note.noteDate == DateKeys.today() ? 'Hoy · ' : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(note.body),
        subtitle: Text('$today$when · ${note.authorName}'),
        isThreeLine: true,
        trailing: mine
            ? IconButton(
                tooltip: 'Borrar nota',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await ref.read(dailyNoteServiceProvider).deleteNote(note);
                  ref.invalidate(dailyNotesProvider);
                },
              )
            : null,
      ),
    );
  }
}
