import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/accessibility_settings.dart';
import '../providers/accessibility_providers.dart';
import '../providers/app_providers.dart';

/// Feedback multimodal (visual + háptico + TTS + anuncio a lectores).
abstract final class AccessibilityFeedback {
  static AppAccessibilitySettings _settings(WidgetRef ref) {
    return ref.read(accessibilitySettingsProvider).value ??
        const AppAccessibilitySettings();
  }

  static void _announceForScreenReaders(BuildContext context, String text) {
    if (!context.mounted) return;
    final view = View.maybeOf(context);
    if (view == null) return;

    SemanticsService.sendAnnouncement(
      view,
      text,
      Directionality.of(context),
      assertiveness: Assertiveness.assertive,
    );
  }

  /// Anuncia el resultado de una respuesta en ejercicios.
  static Future<void> notifyAnswer(
    BuildContext context,
    WidgetRef ref, {
    required bool correct,
    String? message,
  }) async {
    final settings = _settings(ref);
    final text = message ??
        (correct ? '¡Muy bien! Respuesta correcta.' : 'Casi. Inténtalo de nuevo.');

    _announceForScreenReaders(context, text);

    if (settings.hapticFeedback) {
      await HapticFeedback.mediumImpact();
      if (correct) {
        await HapticFeedback.lightImpact();
      }
    }

    if (settings.visualAlerts && context.mounted) {
      final scheme = Theme.of(context).colorScheme;
      final background = correct ? const Color(0xFF1B7A4E) : scheme.error;
      final foreground = correct ? Colors.white : scheme.onError;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: Duration(milliseconds: settings.reduceMotion ? 900 : 1800),
            backgroundColor: background,
            content: Row(
              children: [
                Icon(
                  correct ? Icons.check_circle : Icons.info_outline,
                  color: foreground,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    }

    if (settings.readAloud) {
      await ref.read(speechServiceProvider).speak(text);
    }
  }

  /// Lee un enunciado o texto de ayuda.
  static Future<void> speakPrompt(WidgetRef ref, String text) async {
    final settings = _settings(ref);
    if (!settings.readAloud) return;
    await ref.read(speechServiceProvider).speak(text);
  }

  /// Anuncio genérico (p. ej. sesión completada).
  static Future<void> announce(
    BuildContext context,
    WidgetRef ref,
    String text, {
    bool asSnackBar = false,
  }) async {
    final settings = _settings(ref);

    _announceForScreenReaders(context, text);

    if (asSnackBar && settings.visualAlerts && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(text, style: const TextStyle(fontSize: 18)),
          ),
        );
    }

    if (settings.hapticFeedback) {
      await HapticFeedback.selectionClick();
    }

    if (settings.readAloud) {
      await ref.read(speechServiceProvider).speak(text);
    }
  }
}
