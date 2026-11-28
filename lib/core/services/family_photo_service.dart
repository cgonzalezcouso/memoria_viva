import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import 'storage_mode.dart';

class FamilyPhotoService {
  static const _uuid = Uuid();
  static const bucket = 'family-memories';

  Future<String> storePhoto({
    required String patientId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de añadir una foto.');
    }

    final safeExt = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final ext = safeExt.isEmpty ? 'jpg' : safeExt;
    final fileName = '${_uuid.v4()}.$ext';

    if (storesLocally(patientId)) {
      return _storeLocal(
        patientId: PatientIds.local,
        bytes: bytes,
        fileName: fileName,
      );
    }

    try {
      final path = '$patientId/$fileName';
      await SupabaseConfig.client.storage.from(bucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
            ),
          );
      return SupabaseConfig.client.storage.from(bucket).getPublicUrl(path);
    } catch (_) {
      return _storeLocal(patientId: patientId, bytes: bytes, fileName: fileName);
    }
  }

  Future<String> _storeLocal({
    required String patientId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (kIsWeb) {
      throw StateError(
        'En web, usa un enlace de foto o configura Supabase Storage.',
      );
    }
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/family_memories/$patientId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
