import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/home_display_mode.dart';
import '../../core/providers/app_lock_providers.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/services/account_backup_service.dart';

Future<void> showHomeDisplayModeSheet(BuildContext context, WidgetRef ref) {
  final current = ref.read(homeDisplayModeProvider);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cómo se ve Hoy',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final mode in HomeDisplayMode.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(mode.label),
                    subtitle: Text(mode.description),
                    selected: mode == current,
                    onTap: () async {
                      Navigator.pop(context);
                      if (mode == HomeDisplayMode.normal &&
                          current != HomeDisplayMode.normal) {
                        final unlocked = await _unlockIfNeeded(context, ref);
                        if (!unlocked) return;
                      }
                      await ref
                          .read(homeDisplayModeProvider.notifier)
                          .setMode(mode);
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<bool> _unlockIfNeeded(BuildContext context, WidgetRef ref) async {
  final lock = ref.read(appLockControllerProvider);
  if (!lock.hasPin) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Mostrar vista completa'),
          content: const Text('Se mostrarán todas las opciones de Hoy.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  final pin = await showDialog<String>(
    context: context,
    builder: (context) {
      final controller = TextEditingController();
      return AlertDialog(
        title: const Text('Desbloquear vista'),
        content: TextField(
          controller: controller,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN de la app'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Continuar'),
          ),
        ],
      );
    },
  );
  if (pin == null) return false;
  final ok = await ref.read(appLockServiceProvider).verifyPin(pin);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PIN incorrecto')),
    );
  }
  return ok;
}

Future<void> exportAccountBackup(BuildContext context, WidgetRef ref) async {
  try {
    final name = ref.read(authControllerProvider).value?.profile?.fullName;
    final payload = AccountBackupPayload(
      exportedAt: DateTime.now(),
      patientName: name,
      medications: await ref.read(medicationsProvider.future),
      templates: await ref.read(routineTemplatesProvider.future),
      appointments: await ref.read(appointmentsProvider.future),
      notes: await ref.read(dailyNotesProvider.future),
      memories: await ref.read(familyMemoriesProvider.future),
      helpContacts: await ref.read(helpContactsProvider.future),
      errands: await ref.read(errandsProvider.future),
      messages: await ref.read(familyMessagesProvider.future),
      mood: await ref.read(moodTodayProvider.future),
      sleep: await ref.read(sleepTodayProvider.future),
    );
    await ref.read(accountBackupServiceProvider).shareBackup(payload);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copia lista para compartir')),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo exportar: $error')),
      );
    }
  }
}
