import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/services/family_photo_service.dart';

class MemoryPhoto extends StatefulWidget {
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
  State<MemoryPhoto> createState() => _MemoryPhotoState();
}

class _MemoryPhotoState extends State<MemoryPhoto> {
  late Future<String?> _resolved;

  @override
  void initState() {
    super.initState();
    _resolved = FamilyPhotoService().resolveDisplayUrl(widget.photoUrl);
  }

  @override
  void didUpdateWidget(covariant MemoryPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoUrl != widget.photoUrl) {
      _resolved = FamilyPhotoService().resolveDisplayUrl(widget.photoUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _resolved,
      builder: (context, snapshot) {
        final url = snapshot.data?.trim();
        if (url == null || url.isEmpty) {
          return _EmojiFallback(emoji: widget.emoji);
        }

        if (url.startsWith('http://') || url.startsWith('https://')) {
          return Image.network(
            url,
            fit: widget.fit,
            errorBuilder: (_, _, _) => _EmojiFallback(emoji: widget.emoji),
          );
        }

        if (!kIsWeb) {
          final file = File(url);
          if (file.existsSync()) {
            return Image.file(
              file,
              fit: widget.fit,
              errorBuilder: (_, _, _) => _EmojiFallback(emoji: widget.emoji),
            );
          }
        }

        return _EmojiFallback(emoji: widget.emoji);
      },
    );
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
