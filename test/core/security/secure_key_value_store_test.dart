import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/security/secure_key_value_store.dart';

void main() {
  setUp(MemorySecureKeyValueStore.clearForTesting);
  tearDown(MemorySecureKeyValueStore.clearForTesting);

  group('MemorySecureKeyValueStore', () {
    test('grava, lê, apaga e limpa tudo', () async {
      const store = MemorySecureKeyValueStore();

      expect(await store.read('api_key'), isNull);

      await store.write('api_key', 'key-1');
      await store.write('access_token', 'token-1');
      expect(await store.read('api_key'), 'key-1');
      expect(await store.read('access_token'), 'token-1');

      await store.delete('api_key');
      expect(await store.read('api_key'), isNull);
      expect(await store.read('access_token'), 'token-1');

      await store.deleteAll();
      expect(await store.read('access_token'), isNull);
    });

    test(
      'o conteúdo é compartilhado entre instâncias no mesmo processo',
      () async {
        await const MemorySecureKeyValueStore().write('api_key', 'key-1');

        expect(
          await const MemorySecureKeyValueStore().read('api_key'),
          'key-1',
        );
      },
    );

    test('as dependências recriadas no mesmo processo leem os dados', () async {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.test',
        isReleaseMode: false,
      );
      final first = AppDependencies.create(
        config,
        const MemorySecureKeyValueStore(),
      );
      await first.storage.saveApiKey('key-1');

      final second = AppDependencies.create(
        config,
        const MemorySecureKeyValueStore(),
      );

      expect(await second.storage.getApiKey(), 'key-1');
      expect(await second.authService.apiKey, 'key-1');
    });
  });

  group('createSecureKeyValueStore', () {
    AppConfig config({String secureStorage = '', bool isReleaseMode = false}) =>
        AppConfig.fromValues(
          baseUrl: 'https://api.test',
          secureStorage: secureStorage,
          isReleaseMode: isReleaseMode,
        );

    test('config padrão usa o FlutterSecureKeyValueStore', () {
      expect(
        createSecureKeyValueStore(config()),
        isA<FlutterSecureKeyValueStore>(),
      );
    });

    test('config com SECURE_STORAGE=memory usa o store em memória', () {
      expect(
        createSecureKeyValueStore(config(secureStorage: 'memory')),
        isA<MemorySecureKeyValueStore>(),
      );
    });

    test('em release SECURE_STORAGE=memory ainda usa o store real', () {
      expect(
        createSecureKeyValueStore(
          config(secureStorage: 'memory', isReleaseMode: true),
        ),
        isA<FlutterSecureKeyValueStore>(),
      );
    });
  });
}
