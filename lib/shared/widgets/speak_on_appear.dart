import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/accessibility_providers.dart';
import '../../core/services/accessibility_feedback.dart';

/// Cuando [readAloud] está activo, lee [text] al aparecer o cambiar.
class SpeakOnAppear extends ConsumerStatefulWidget {
  const SpeakOnAppear({
    super.key,
    required this.text,
    this.child,
  });

  final String text;
  final Widget? child;

  @override
  ConsumerState<SpeakOnAppear> createState() => _SpeakOnAppearState();
}

class _SpeakOnAppearState extends ConsumerState<SpeakOnAppear> {
  String? _lastSpoken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakIfNeeded());
  }

  @override
  void didUpdateWidget(covariant SpeakOnAppear oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _speakIfNeeded());
    }
  }

  Future<void> _speakIfNeeded() async {
    final settings = ref.read(accessibilitySettingsProvider).value;
    if (settings == null || !settings.readAloud) return;
    if (widget.text.trim().isEmpty || widget.text == _lastSpoken) return;

    _lastSpoken = widget.text;
    await AccessibilityFeedback.speakPrompt(ref, widget.text);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(accessibilitySettingsProvider, (previous, next) {
      final enabled = next.value?.readAloud ?? false;
      final wasEnabled = previous?.value?.readAloud ?? false;
      if (enabled && !wasEnabled) {
        _lastSpoken = null;
        _speakIfNeeded();
      }
    });

    return widget.child ?? const SizedBox.shrink();
  }
}
