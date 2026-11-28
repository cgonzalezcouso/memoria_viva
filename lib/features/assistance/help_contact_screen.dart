import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/help_contact.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../shared/widgets/help_action_sheet.dart';
import '../../shared/widgets/info_banner.dart';

class HelpContactScreen extends ConsumerStatefulWidget {
  const HelpContactScreen({super.key});

  @override
  ConsumerState<HelpContactScreen> createState() => _HelpContactScreenState();
}

class _HelpContactScreenState extends ConsumerState<HelpContactScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _relationshipController = TextEditingController();
  bool _primary = true;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(helpContactsProvider);
    final theme = Theme.of(context);
    final primary = primaryHelpContact(contacts.value ?? const []);

    return Scaffold(
      appBar: AppBar(title: const Text('Botón de ayuda')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const InfoBanner(
            message:
                'El botón rojo de Hoy llama a la persona principal. Elige a quien deba responder.',
          ),
          if (primary != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B3A3A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
                onPressed: () => showHelpActionSheet(context, contact: primary),
                icon: const Icon(Icons.phone_in_talk),
                label: Text('Ayuda: ${primary.displayName}'),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text('Nuevo contacto', style: theme.textTheme.titleLarge),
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
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Teléfono',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _relationshipController,
            decoration: const InputDecoration(
              labelText: 'Relación (opcional)',
              prefixIcon: Icon(Icons.family_restroom_outlined),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Es el contacto principal'),
            value: _primary,
            onChanged: (value) => setState(() => _primary = value),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _add,
              child: const Text('Guardar contacto'),
            ),
          ),
          const SizedBox(height: 28),
          Text('Contactos', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          contacts.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, _) => const Text('No se pudieron cargar los contactos.'),
            data: (items) {
              if (items.isEmpty) return const Text('Todavía no hay contactos.');
              return Column(
                children: items
                    .map(
                      (contact) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(contact.displayName),
                          subtitle: Text(
                            [
                              contact.phone,
                              if (contact.relationship != null) contact.relationship!,
                              if (contact.isPrimary) 'Principal',
                            ].join(' · '),
                          ),
                          trailing: IconButton(
                            tooltip: 'Eliminar',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await ref
                                  .read(helpContactServiceProvider)
                                  .deleteContact(contact);
                              ref.invalidate(helpContactsProvider);
                            },
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _add() async {
    try {
      await ref.read(helpContactServiceProvider).addContact(
            patientId: ref.read(activePatientIdProvider),
            displayName: _nameController.text,
            phone: _phoneController.text,
            relationship: _relationshipController.text,
            isPrimary: _primary,
          );
      _nameController.clear();
      _phoneController.clear();
      _relationshipController.clear();
      ref.invalidate(helpContactsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contacto guardado')),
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
}
