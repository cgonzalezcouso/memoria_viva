import 'dart:async';

import 'package:flutter/services.dart';

/// Copia texto y lo borra del portapapeles tras [clearAfter].
Future<void> copyEphemeral(
  String text, {
  Duration clearAfter = const Duration(seconds: 60),
}) async {
  await Clipboard.setData(ClipboardData(text: text));

  Timer(clearAfter, () async {
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == text) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  });
}
