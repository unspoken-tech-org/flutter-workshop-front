import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_download.dart';

import '../../../../support/fixtures/service_order_photo_list_fixture.dart';

void main() {
  final sep = Platform.pathSeparator;

  group('uniqueFilePath', () {
    test('nome livre fica como está', () {
      expect(
        uniqueFilePath('/dl', 'a.webp', exists: (_) => false),
        '/dl${sep}a.webp',
      );
    });

    test('não sobrescreve: a.webp → a (2).webp → a (3).webp', () {
      final existing = <String>{'/dl${sep}a.webp'};
      final second = uniqueFilePath('/dl', 'a.webp', exists: existing.contains);
      expect(second, '/dl${sep}a (2).webp');

      existing.add(second);
      expect(
        uniqueFilePath('/dl', 'a.webp', exists: existing.contains),
        '/dl${sep}a (3).webp',
      );
    });

    test('cria de verdade sem sobrescrever no disco', () async {
      final dir = await Directory.systemTemp.createTemp('photo_dl');
      addTearDown(() => dir.delete(recursive: true));
      File('${dir.path}${sep}a.webp').writeAsStringSync('1');

      final path = uniqueFilePath(
        dir.path,
        'a.webp',
        exists: (p) => File(p).existsSync(),
      );
      expect(path, '${dir.path}${sep}a (2).webp');
    });
  });

  group('filenameFromContentDisposition', () {
    test('lê filename entre aspas e sem aspas', () {
      expect(
        filenameFromContentDisposition(
          'attachment; filename="OS-1234-DEFEITO-1.webp"',
        ),
        'OS-1234-DEFEITO-1.webp',
      );
      expect(
        filenameFromContentDisposition('inline; filename=OS-1-PRONTO-2.jpg'),
        'OS-1-PRONTO-2.jpg',
      );
    });

    test("prefere filename* (UTF-8'')", () {
      expect(
        filenameFromContentDisposition(
          "attachment; filename=\"x.webp\"; filename*=UTF-8''OS-9-ENTRADA-1.webp",
        ),
        'OS-9-ENTRADA-1.webp',
      );
    });

    test('descarta pastas e caracteres proibidos', () {
      expect(
        filenameFromContentDisposition('attachment; filename="../../a?.webp"'),
        'a_.webp',
      );
      expect(filenameFromContentDisposition('attachment'), isNull);
      expect(filenameFromContentDisposition(null), isNull);
    });

    test('filename* mal codificado cai no filename= ou em null', () {
      expect(
        filenameFromContentDisposition(
          "attachment; filename=\"OS-1-PRONTO-1.webp\"; filename*=UTF-8''%E0%A4%A",
        ),
        'OS-1-PRONTO-1.webp',
      );
      expect(
        filenameFromContentDisposition("attachment; filename*=UTF-8''%FF%FE"),
        isNull,
      );
    });
  });

  test('photoFallbackFilename segue OS-{id}-{CAT}-{n}.{ext}', () {
    final photo = buildPhoto(id: 5, category: PhotoCategory.defeito);
    expect(
      photoFallbackFilename(orderId: 1234, photo: photo, position: 2),
      'OS-1234-DEFEITO-2.webp',
    );
  });
}
