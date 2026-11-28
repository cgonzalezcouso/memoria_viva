import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class MemoryPhoto extends StatelessWidget {
  const MemoryPhoto({
    super.key,
    required this.emoji,
    this.photoUrl,
    this.fit = BoxFit.cover,
  });

  final String emoji;
  final String? photoUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    if (url == null || url.isEmpty) {
      return _EmojiFallback(emoji: emoji);
    }

    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: fit,
        errorBuilder: (_, _, _) => _EmojiFallback(emoji: emoji),
      );
    }

    if (!kIsWeb) {
      final file = File(url);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: (_, _, _) => _EmojiFallback(emoji: emoji),
        );
      }
    }

    return _EmojiFallback(emoji: emoji);
  }
}

class _EmojiFallback extends StatelessWidget {
  const _EmojiFallback({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(emoji, style: const TextStyle(fontSize: 96)));
  }
}
