import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';

import '../../support/fixtures/service_order_photo_fixture.dart';

void main() {
  group('ServiceOrderPhotoList.fromJson', () {
    test('lê itens e exclusões (técnico nulo) com datas em UTC', () {
      final list = ServiceOrderPhotoList.fromJson(photoListJson());

      expect(list.count, 1);
      expect(list.max, 8);
      final item = list.items.single;
      expect(item.id, 41);
      expect(item.category, PhotoCategory.defeito);
      expect(item.technician!.name, 'Carlos');
      expect(item.createdAt, DateTime.utc(2026, 12, 8, 21, 58));
      expect(item.createdAt.isUtc, isTrue);
      expect(item.urlExpiresAt, DateTime.utc(2026, 12, 8, 22, 13));
      expect(item.thumbnailUrl, 'https://storage.test/t/41');
      expect(list.deletions, hasLength(2));
      expect(list.deletions.first.category, PhotoCategory.entrada);
      expect(list.deletions.first.technician!.id, 3);
      expect(list.deletions.last.technician, isNull);
      expect(list.deletions.last.deletedAt, DateTime.utc(2026, 12, 9, 11));
      expect(list.deletions.last.deletedAt.isUtc, isTrue);
    });
  });

  group('PhotoUploadIntent.fromJson', () {
    test('lê URLs, headers exigidos e expiresAt em UTC', () {
      final intent = PhotoUploadIntent.fromJson(photoIntentJson());

      expect(intent.photoId, 41);
      expect(intent.uploadUrl, 'https://storage.test/up/41');
      expect(intent.thumbnailUploadUrl, 'https://storage.test/up/41-thumb');
      expect(intent.requiredHeaders, {
        'Content-Type': 'image/webp',
        'Content-Length': '231044',
      });
      expect(intent.expiresAt, DateTime.utc(2026, 12, 8, 22, 10));
      expect(intent.expiresAt.isUtc, isTrue);
    });
  });

  group('ServiceOrderPhoto.fromJson', () {
    test('lê o item de confirmação', () {
      final photo = ServiceOrderPhoto.fromJson(
        photoItemJson(category: 'PRONTO'),
      );

      expect(photo.category, PhotoCategory.pronto);
      expect(photo.width, 1600);
      expect(photo.height, 1200);
      expect(photo.sizeBytes, 231044);
    });
  });

  group('PhotoIntentRequest.toJson', () {
    test('serializa no formato do contrato', () {
      const request = PhotoIntentRequest(
        category: PhotoCategory.entrada,
        technicianId: 3,
        contentType: 'image/webp',
        sizeBytes: 231044,
        thumbnailSizeBytes: 18210,
        width: 1600,
        height: 1200,
      );

      expect(request.toJson(), {
        'category': 'ENTRADA',
        'technicianId': 3,
        'contentType': 'image/webp',
        'sizeBytes': 231044,
        'thumbnailSizeBytes': 18210,
        'width': 1600,
        'height': 1200,
      });
    });
  });
}
