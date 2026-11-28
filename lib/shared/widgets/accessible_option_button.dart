import 'package:flutter/material.dart';

/// Botón de opción con Semantics explícito para lectores de pantalla.
class AccessibleOptionButton extends StatelessWidget {
  const AccessibleOptionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.enabled = true,
    this.hint,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool enabled;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled && onPressed != null,
      selected: selected,
      label: label,
      hint: hint ?? 'Pulsa para seleccionar esta opción',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ElevatedButton(
          onPressed: enabled ? onPressed : null,
          child: Text(label),
        ),
      ),
    );
  }
}
