import 'package:flutter/material.dart';

import '../../core/models/help_contact.dart';
import '../utils/phone_launch.dart';

Future<void> showHelpActionSheet(
  BuildContext context, {
  required HelpContact contact,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                contact.displayName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B3A3A),
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () async {
                    Navigator.pop(context);
                    final ok = await launchPhoneCall(contact.phone);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('No se pudo llamar a ${contact.phone}'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.phone_in_talk, size: 28),
                  label: const Text('Llamar ahora'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _send(
                  context,
                  contact: contact,
                  message: 'Estoy bien. Mensaje enviado desde Memoria Viva.',
                ),
                icon: const Icon(Icons.thumb_up_outlined),
                label: const Text('Mensaje: Estoy bien'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _send(
                  context,
                  contact: contact,
                  message: 'Necesito ayuda. Mensaje enviado desde Memoria Viva.',
                ),
                icon: const Icon(Icons.sos_outlined),
                label: const Text('Mensaje: Necesito ayuda'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _send(
  BuildContext context, {
  required HelpContact contact,
  required String message,
}) async {
  Navigator.pop(context);
  final choice = await showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Enviar mensaje'),
        content: const Text('¿Cómo quieres enviarlo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'sms'),
            child: const Text('SMS'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, 'whatsapp'),
            child: const Text('WhatsApp'),
          ),
        ],
      );
    },
  );

  if (choice == null || !context.mounted) return;
  final ok = choice == 'whatsapp'
      ? await launchWhatsAppMessage(contact.phone, message)
      : await launchSmsMessage(contact.phone, message);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir la app de mensajes')),
    );
  }
}
