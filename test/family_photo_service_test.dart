import 'package:flutter_test/flutter_test.dart';
import 'package:memoria_viva/core/services/family_photo_service.dart';

void main() {
  test('extrae la ruta de una URL pública antigua del álbum', () {
    const url =
        'https://example.supabase.co/storage/v1/object/public/family-memories/'
        'patient-id/foto.jpg';
    expect(
      FamilyPhotoService.storageObjectPath(url),
      'patient-id/foto.jpg',
    );
  });

  test('acepta rutas relativas nuevas', () {
    expect(
      FamilyPhotoService.storageObjectPath('abc/def.webp'),
      'abc/def.webp',
    );
  });

  test('ignora rutas locales o externas', () {
    expect(FamilyPhotoService.storageObjectPath('/data/foto.jpg'), isNull);
    expect(
      FamilyPhotoService.storageObjectPath('https://cdn.example/foto.jpg'),
      isNull,
    );
  });
}
