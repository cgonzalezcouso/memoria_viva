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
  static const signedUrlTtlSeconds = 60 * 60;

  Future<String> storePhoto({
    required String patientId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de añadir una foto.');
    }

    final safeExt =
        extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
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
              contentType: ext == 'png'
                  ? 'image/png'
                  : ext == 'webp'
                      ? 'image/webp'
                      : 'image/jpeg',
            ),
          );
      // Guardamos la ruta del objeto; la UI pide URL firmada al mostrar.
      return path;
    } catch (_) {
      return _storeLocal(patientId: patientId, bytes: bytes, fileName: fileName);
    }
  }

  /// Convierte ruta de Storage, URL pública antigua o ruta local en URL usable.
  Future<String?> resolveDisplayUrl(String? stored) async {
    final value = stored?.trim();
    if (value == null || value.isEmpty) return null;

    if (!value.contains('://') && !value.startsWith('/') && !kIsWeb) {
      final local = File(value);
      if (local.existsSync()) return value;
    }

    final objectPath = storageObjectPath(value);
    if (objectPath != null) {
      final client = SupabaseConfig.clientOrNull;
      if (client == null) return null;
      try {
        return await client.storage.from(bucket).createSignedUrl(
              objectPath,
              signedUrlTtlSeconds,
            );
      } catch (_) {
        return null;
      }
    }

    return value;
  }

  /// Extrae la ruta del objeto en el bucket a partir de un valor guardado.
  static String? storageObjectPath(String stored) {
    final value = stored.trim();
    if (value.isEmpty) return null;

    const publicMarker = '/object/public/$bucket/';
    const signMarker = '/object/sign/$bucket/';
    const authMarker = '/object/authenticated/$bucket/';

    for (final marker in [publicMarker, signMarker, authMarker]) {
      final index = value.indexOf(marker);
      if (index >= 0) {
        final raw = value.substring(index + marker.length);
        return raw.split('?').first;
      }
    }

    // Ruta relativa tipo "uuid/archivo.jpg"
    if (!value.contains('://') &&
        value.contains('/') &&
        !value.startsWith('/') &&
        (value.endsWith('.jpg') ||
            value.endsWith('.jpeg') ||
            value.endsWith('.png') ||
            value.endsWith('.webp'))) {
      return value;
    }

    return null;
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
