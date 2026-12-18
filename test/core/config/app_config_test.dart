import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';

void main() {
  group('AppConfig.validateBaseUrl', () {
    test('aceita https em release e fora do release', () {
      for (final release in [true, false]) {
        final uri = AppConfig.validateBaseUrl(
          'https://api.eletroluk.com',
          isReleaseMode: release,
        );
        expect(uri.scheme, 'https');
        expect(uri.host, 'api.eletroluk.com');
      }
    });

    test('aceita https em subdomínio .localhost (E2E) em release e fora', () {
      for (final release in [true, false]) {
        final uri = AppConfig.validateBaseUrl(
          'https://api.localhost',
          isReleaseMode: release,
        );
        expect(uri.scheme, 'https');
        expect(uri.host, 'api.localhost');
      }
    });

    test('rejeita http em host remoto em release', () {
      expect(
        () => AppConfig.validateBaseUrl(
          'http://api.eletroluk.com',
          isReleaseMode: true,
        ),
        throwsA(isA<AppConfigException>()),
      );
    });

    test('rejeita http em host remoto mesmo fora do release', () {
      expect(
        () => AppConfig.validateBaseUrl(
          'http://api.eletroluk.com',
          isReleaseMode: false,
        ),
        throwsA(isA<AppConfigException>()),
      );
    });

    test('aceita http://localhost e http://127.0.0.1 fora do release', () {
      for (final url in ['http://localhost:8080', 'http://127.0.0.1:8080']) {
        expect(
          AppConfig.validateBaseUrl(url, isReleaseMode: false).scheme,
          'http',
          reason: url,
        );
      }
    });

    test('rejeita http://localhost e http://127.0.0.1 em release', () {
      for (final url in ['http://localhost:8080', 'http://127.0.0.1:8080']) {
        expect(
          () => AppConfig.validateBaseUrl(url, isReleaseMode: true),
          throwsA(isA<AppConfigException>()),
          reason: url,
        );
      }
    });

    test('rejeita URL vazia ou malformada', () {
      for (final release in [true, false]) {
        for (final url in [
          '',
          '   ',
          'api.eletroluk.com',
          '/api',
          'https://',
          'ftp://api.eletroluk.com',
          'ws://localhost:8080',
          'http://[::1',
        ]) {
          expect(
            () => AppConfig.validateBaseUrl(url, isReleaseMode: release),
            throwsA(isA<AppConfigException>()),
            reason: '"$url" release=$release',
          );
        }
      }
    });
  });

  group('AppConfig.fromValues', () {
    test('normaliza os valores e expõe a baseUri validada', () {
      final config = AppConfig.fromValues(
        baseUrl: ' https://api.eletroluk.com ',
        devApiKey: ' dev-key ',
        updateFeedUrl: ' https://feed.test/latest.json ',
        githubOwner: ' org ',
        githubRepo: ' repo ',
        releaseTag: ' v2.7.0-rc.1-qa ',
        isReleaseMode: false,
      );

      expect(config.baseUri, Uri.parse('https://api.eletroluk.com'));
      expect(config.devApiKey, 'dev-key');
      expect(config.updateFeedUrl, 'https://feed.test/latest.json');
      expect(config.githubOwner, 'org');
      expect(config.githubRepo, 'repo');
      expect(config.releaseTag, 'v2.7.0-rc.1-qa');
    });

    test('releaseTag é vazia por padrão', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        isReleaseMode: true,
      );

      expect(config.releaseTag, isEmpty);
    });

    test('flags de ferramenta valem em --profile (fora do release)', () {
      // `flutter build web --profile` roda com isDebugMode == false; o E2E
      // depende de DEV_API_KEY, STORAGE_NAMESPACE, RESET_STORAGE e
      // WEB_SEMANTICS nesse modo.
      final config = AppConfig.fromValues(
        baseUrl: 'http://localhost:8080',
        devApiKey: 'dev-key',
        storageNamespace: 'agent',
        resetStorage: true,
        enableWebSemantics: true,
        isReleaseMode: false,
        isDebugMode: false,
      );

      expect(config.baseUri.scheme, 'http');
      expect(config.devApiKey, 'dev-key');
      expect(config.storageNamespace, 'agent');
      expect(config.resetStorageOnBoot, isTrue);
      expect(config.enableWebSemantics, isTrue);
    });

    test('flags de ferramenta são descartadas em release', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        devApiKey: 'dev-key',
        storageNamespace: 'agent',
        resetStorage: true,
        enableWebSemantics: true,
        isReleaseMode: true,
        isDebugMode: false,
        secureStorage: 'memory',
      );

      expect(config.devApiKey, isEmpty);
      expect(config.storageNamespace, isEmpty);
      expect(config.resetStorageOnBoot, isFalse);
      expect(config.enableWebSemantics, isFalse);
      expect(config.useMemorySecureStorage, isFalse);
    });

    test('SECURE_STORAGE ausente mantém o store real', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        isReleaseMode: false,
      );

      expect(config.useMemorySecureStorage, isFalse);
    });

    test('SECURE_STORAGE=memory liga o store em memória fora do release', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        secureStorage: 'memory',
        isReleaseMode: false,
      );

      expect(config.useMemorySecureStorage, isTrue);
    });

    test('SECURE_STORAGE=memory é ignorado em release', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        secureStorage: 'memory',
        isReleaseMode: true,
      );

      expect(config.useMemorySecureStorage, isFalse);
    });

    test('SECURE_STORAGE com valor desconhecido mantém o store real', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        secureStorage: 'keyring',
        isReleaseMode: false,
      );

      expect(config.useMemorySecureStorage, isFalse);
    });

    test('SECURE_STORAGE não é aceito em runtimeOverrides (Web não muda)', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        isReleaseMode: false,
        runtimeOverrides: const {
          'secureStorage': 'memory',
          'SECURE_STORAGE': 'memory',
        },
      );

      expect(config.useMemorySecureStorage, isFalse);
    });

    test('RESET_STORAGE sem namespace não apaga o setup do dev', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://api.eletroluk.com',
        resetStorage: true,
        isReleaseMode: false,
      );

      expect(config.resetStorageOnBoot, isFalse);
    });

    test('BASE_URL inválida falha na criação, com mensagem acionável', () {
      expect(
        () => AppConfig.fromValues(baseUrl: '', isReleaseMode: false),
        throwsA(
          isA<AppConfigException>().having(
            (e) => e.message,
            'message',
            contains('--dart-define-from-file'),
          ),
        ),
      );
    });
  });

  group('flags fake da leitura de etiqueta', () {
    AppConfig build({
      bool release = false,
      bool fakeLabelCamera = false,
      bool? fakeLabelProcessor,
      bool? fakeCameraPermission,
    }) => AppConfig.fromValues(
      baseUrl: 'https://api.test',
      isReleaseMode: release,
      fakeLabelCamera: fakeLabelCamera,
      fakeLabelProcessor: fakeLabelProcessor,
      fakeCameraPermission: fakeCameraPermission,
    );

    test('tudo real por padrão', () {
      final config = build();
      expect(config.fakeLabelCamera, isFalse);
      expect(config.fakeLabelProcessor, isFalse);
      expect(config.fakeCameraPermission, isFalse);
      expect(config.fakeLabelFixture, 'FULL');
    });

    test('só WORKSHOP_FAKE_LABEL_CAMERA mantém o comportamento legado', () {
      final config = build(fakeLabelCamera: true);
      expect(config.fakeLabelCamera, isTrue);
      expect(config.fakeLabelProcessor, isTrue);
      expect(config.fakeCameraPermission, isTrue);
    });

    test('os novos defines podem desligar partes mesmo com câmera fake', () {
      final config = build(
        fakeLabelCamera: true,
        fakeLabelProcessor: false,
        fakeCameraPermission: false,
      );
      expect(config.fakeLabelCamera, isTrue);
      expect(config.fakeLabelProcessor, isFalse);
      expect(config.fakeCameraPermission, isFalse);
    });

    test('cada novo define pode ser ligado independente da câmera', () {
      final processorOnly = build(fakeLabelProcessor: true);
      expect(processorOnly.fakeLabelCamera, isFalse);
      expect(processorOnly.fakeLabelProcessor, isTrue);
      expect(processorOnly.fakeCameraPermission, isFalse);

      final permissionOnly = build(fakeCameraPermission: true);
      expect(permissionOnly.fakeLabelCamera, isFalse);
      expect(permissionOnly.fakeLabelProcessor, isFalse);
      expect(permissionOnly.fakeCameraPermission, isTrue);
    });

    test('todas as flags fake são desligadas em release', () {
      final config = build(
        release: true,
        fakeLabelCamera: true,
        fakeLabelProcessor: true,
        fakeCameraPermission: true,
      );
      expect(config.fakeLabelCamera, isFalse);
      expect(config.fakeLabelProcessor, isFalse);
      expect(config.fakeCameraPermission, isFalse);
    });
  });

  group('AppConfig.fromValues com runtimeOverrides (window.__E2E_CONFIG__)', () {
    test('sobrescreve todos os campos suportados fora do release', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        devApiKey: 'define-key',
        storageNamespace: 'define-ns',
        resetStorage: false,
        enableWebSemantics: false,
        isReleaseMode: false,
        runtimeOverrides: const {
          'baseUrl': 'http://localhost:9090',
          'devApiKey': 'runtime-key',
          'storageNamespace': 'runtime-ns',
          'resetStorageOnBoot': true,
          'enableWebSemantics': true,
        },
      );

      expect(config.baseUri, Uri.parse('http://localhost:9090'));
      expect(config.devApiKey, 'runtime-key');
      expect(config.storageNamespace, 'runtime-ns');
      expect(config.resetStorageOnBoot, isTrue);
      expect(config.enableWebSemantics, isTrue);
    });

    test('releaseTag não é sobrescrita em runtime', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        releaseTag: 'v2.7.0',
        isReleaseMode: false,
        runtimeOverrides: const {
          'releaseTag': 'v9.9.9-rc.1',
          'RELEASE_TAG': 'v9.9.9-rc.1',
        },
      );

      expect(config.releaseTag, 'v2.7.0');
    });

    test('chaves ausentes ou vazias caem para os --dart-define', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        devApiKey: 'define-key',
        storageNamespace: 'define-ns',
        resetStorage: true,
        enableWebSemantics: true,
        isReleaseMode: false,
        runtimeOverrides: const {
          'baseUrl': '   ',
          'devApiKey': '',
          'storageNamespace': '',
          'resetStorageOnBoot': null,
          'enableWebSemantics': null,
        },
      );

      expect(config.baseUri, Uri.parse('https://define.test'));
      expect(config.devApiKey, 'define-key');
      expect(config.storageNamespace, 'define-ns');
      expect(config.resetStorageOnBoot, isTrue);
      expect(config.enableWebSemantics, isTrue);
    });

    test(
      'aceita os nomes dos defines e os aliases resetStorage/webSemantics',
      () {
        final defineNames = AppConfig.fromValues(
          baseUrl: 'https://define.test',
          isReleaseMode: false,
          runtimeOverrides: const {
            'BASE_URL': 'https://upper.test',
            'DEV_API_KEY': 'upper-key',
            'STORAGE_NAMESPACE': 'upper-ns',
            'RESET_STORAGE': 'true',
            'WEB_SEMANTICS': '1',
          },
        );
        final aliases = AppConfig.fromValues(
          baseUrl: 'https://define.test',
          storageNamespace: 'define-ns',
          isReleaseMode: false,
          runtimeOverrides: const {'resetStorage': 1, 'webSemantics': true},
        );

        expect(defineNames.baseUri, Uri.parse('https://upper.test'));
        expect(defineNames.devApiKey, 'upper-key');
        expect(defineNames.storageNamespace, 'upper-ns');
        expect(defineNames.resetStorageOnBoot, isTrue);
        expect(defineNames.enableWebSemantics, isTrue);

        expect(aliases.resetStorageOnBoot, isTrue);
        expect(aliases.enableWebSemantics, isTrue);
      },
    );

    test('aceita booleano como string e como número (valor JS)', () {
      final enabled = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        isReleaseMode: false,
        storageNamespace: 'ns',
        runtimeOverrides: const {
          'resetStorageOnBoot': 'TRUE',
          'enableWebSemantics': 1,
        },
      );
      final disabled = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        isReleaseMode: false,
        storageNamespace: 'ns',
        runtimeOverrides: const {
          'resetStorageOnBoot': 0,
          'enableWebSemantics': 'false',
        },
      );

      expect(enabled.resetStorageOnBoot, isTrue);
      expect(enabled.enableWebSemantics, isTrue);
      expect(disabled.resetStorageOnBoot, isFalse);
      expect(disabled.enableWebSemantics, isFalse);
    });

    test('runtimeOverrides respeitam a validação de BASE_URL', () {
      expect(
        AppConfig.fromValues(
          baseUrl: 'https://define.test',
          isReleaseMode: false,
          runtimeOverrides: const {'baseUrl': 'http://localhost:8080'},
        ).baseUri.host,
        'localhost',
      );

      expect(
        () => AppConfig.fromValues(
          baseUrl: 'https://define.test',
          isReleaseMode: false,
          runtimeOverrides: const {'baseUrl': 'http://api.eletroluk.com'},
        ),
        throwsA(isA<AppConfigException>()),
      );
    });

    test('em release ignora runtimeOverrides por completo', () {
      final config = AppConfig.fromValues(
        baseUrl: 'https://define.test',
        devApiKey: 'define-key',
        storageNamespace: 'define-ns',
        resetStorage: false,
        enableWebSemantics: false,
        isReleaseMode: true,
        runtimeOverrides: const {
          'baseUrl': 'http://api.eletroluk.com',
          'devApiKey': 'runtime-key',
          'storageNamespace': 'runtime-ns',
          'resetStorageOnBoot': true,
          'enableWebSemantics': true,
        },
      );

      // Nem o `baseUrl` é sobrescrito: a URL inválida acima seria rejeitada se
      // o mapa de runtime fosse consultado.
      expect(config.baseUri, Uri.parse('https://define.test'));
      expect(config.devApiKey, isEmpty);
      expect(config.storageNamespace, isEmpty);
      expect(config.resetStorageOnBoot, isFalse);
      expect(config.enableWebSemantics, isFalse);
    });
  });
}
