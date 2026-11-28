import 'package:flutter/material.dart';

/// Banner visual persistente de acierto/error (no depende solo del color).
class AnswerFeedbackBanner extends StatelessWidget {
  const AnswerFeedbackBanner({
    super.key,
    required this.correct,
    this.message,
  });

  final bool correct;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = correct
        ? const Color(0xFFDFF5E8)
        : theme.colorScheme.errorContainer;
    final foreground = correct
        ? const Color(0xFF0F5132)
        : theme.colorScheme.onErrorContainer;
    final border = correct ? const Color(0xFF1B7A4E) : theme.colorScheme.error;
    final label = message ??
        (correct ? '¡Correcto!' : 'Incorrecto. Prueba otra vez.');

    return Semantics(
      liveRegion: true,
      label: label,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2),
        ),
        child: Row(
          children: [
            Icon(
              correct ? Icons.check_circle : Icons.cancel_outlined,
              color: border,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Etiqueta textual explícita (no solo color).
            Text(
              correct ? 'BIEN' : 'REVISAR',
              style: theme.textTheme.labelLarge?.copyWith(
                color: border,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
