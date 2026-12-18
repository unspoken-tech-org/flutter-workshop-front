import 'package:flutter/foundation.dart';

import 'e2e_runtime_config_stub.dart'
    if (dart.library.js_interop) 'e2e_runtime_config_web.dart'
    as e2e_runtime;

/// Lido quando o `--dart-define(-from-file)` traz um valor inválido.
class AppConfigException implements Exception {
  const AppConfigException(this.message);

  final String message;

  @override
  String toString() => 'AppConfigException: $message';
}

/// Configuração de build, lida e validada uma única vez no boot.
///
/// Os valores vêm de `--dart-define(-from-file)`; nenhum arquivo `.env` entra
/// no bundle. A instância é criada no `main` e injetada pelo
/// `AppDependencies`: nenhuma outra classe lê `String.fromEnvironment`
/// (exceção: `MCP_TOOLKIT`, constante para o tree shaking do toolkit).
///
/// Fora do release (`flutter run` e `flutter build web --profile`), a Web ainda
/// aceita `window.__E2E_CONFIG__` no boot; ver [AppConfig.fromEnvironment].
@immutable
class AppConfig {
  const AppConfig._({
    required this.baseUri,
    required this.devApiKey,
    required this.updateFeedUrl,
    required this.githubOwner,
    required this.githubRepo,
    required this.releaseTag,
    required this.storageNamespace,
    required this.resetStorageOnBoot,
    required this.enableWebSemantics,
    required this.useMemorySecureStorage,
    this.fakeLabelCamera = false,
    this.fakeLabelFixture = 'FULL',
    this.fakeLabelProcessor = false,
    this.fakeCameraPermission = false,
  });

  /// Origem da API, já validada (ver [validateBaseUrl]).
  final Uri baseUri;

  /// Chave de provisionamento automático; vazia em release.
  final String devApiKey;

  /// Feed de releases alternativo (testes do updater); vazio usa o GitHub.
  final String updateFeedUrl;
  final String githubOwner;
  final String githubRepo;

  /// Tag completa do build (`vX.Y.Z-rc.N-qa`), gravada pelo workflow de release;
  /// vazia fora de tag. Define o canal do updater e, por isso, não aceita
  /// override de `window.__E2E_CONFIG__`.
  final String releaseTag;

  /// Fora do release: prefixo das chaves do secure storage. Runs de agente/E2E
  /// (`run_desktop_headless.sh`, `run_integration_tests.sh`) usam um
  /// namespace próprio para não ler nem sobrescrever o setup do dev, que
  /// divide o mesmo keyring. Em release fica sempre vazio.
  final String storageNamespace;

  /// Fora do release e só com [storageNamespace]: apaga a API key e os tokens
  /// do namespace no boot, para o app não reaproveitar a chave de outro run. O
  /// `bound_device_id` não tem namespace e fica (a chave se prende a ele).
  final bool resetStorageOnBoot;

  /// Fora do release e no web: força a árvore de semântica no boot para os
  /// seletores `id:` do Maestro e de ferramentas de DOM. Fora dos runs de
  /// ferramenta fica desligado (e em release sempre): forçar a semântica faz o
  /// `<input>` do campo de texto perder o foco quando um overlay de sugestões
  /// entra na árvore (Flutter 3.47).
  final bool enableWebSemantics;

  /// Fora do release: `--dart-define=SECURE_STORAGE=memory` troca o keyring do
  /// sistema por um armazenamento em memória do processo. Usado pelo E2E
  /// Linux para runs paralelos não competirem pelo keyring do dev. Em release
  /// fica sempre desligado.
  final bool useMemorySecureStorage;

  /// Hook de E2E (WORKS-167): câmera fake da leitura de etiqueta
  /// (`WORKSHOP_FAKE_LABEL_CAMERA=true`); sempre `false` em release.
  final bool fakeLabelCamera;

  /// Fixture do `FakeLabelExtractor` (`WORKSHOP_FAKE_LABEL_FIXTURE`, padrão
  /// `FULL`).
  final String fakeLabelFixture;

  /// Processador fake da leitura (`WORKSHOP_FAKE_LABEL_PROCESSOR=true`).
  /// Quando o define não é informado, acompanha [fakeLabelCamera] para manter
  /// compatível o E2E existente que só liga `WORKSHOP_FAKE_LABEL_CAMERA`;
  /// sempre `false` em release.
  final bool fakeLabelProcessor;

  /// Permissão de câmera sempre concedida
  /// (`WORKSHOP_FAKE_CAMERA_PERMISSION=true`). Quando o define não é
  /// informado, acompanha [fakeLabelCamera] para manter compatível o E2E
  /// existente que só liga `WORKSHOP_FAKE_LABEL_CAMERA`; sempre `false` em
  /// release.
  final bool fakeCameraPermission;

  /// Hosts aceitos com `http://` fora do release (E2E local contra a API).
  static const _localHttpHosts = {'localhost', '127.0.0.1'};

  /// Lê os `--dart-define` do build e valida.
  ///
  /// Fora do release, na Web, `window.__E2E_CONFIG__` (quando existir) é lido no
  /// boot e tem precedência sobre os defines — assim o harness E2E troca a URL
  /// da API ou a API key sem rebuildar. Chaves aceitas (camelCase canônico; o
  /// nome do define em caixa alta também é aceito):
  ///
  /// - `baseUrl` (`BASE_URL`): string não vazia;
  /// - `devApiKey` (`DEV_API_KEY`): string não vazia;
  /// - `storageNamespace` (`STORAGE_NAMESPACE`): string não vazia;
  /// - `resetStorageOnBoot` / `resetStorage` (`RESET_STORAGE`): `true`/`false`,
  ///   `1`/`0` ou a string correspondente;
  /// - `enableWebSemantics` / `webSemantics` (`WEB_SEMANTICS`): idem.
  ///
  /// O define `SECURE_STORAGE` também é lido (fora do release): o valor
  /// `memory` liga [AppConfig.useMemorySecureStorage]. Ele não é aceito em
  /// `runtimeOverrides`, porque a Web não usa esse flag.
  ///
  /// Chave ausente ou vazia cai para o define. Em release o objeto **não é
  /// lido** e todas as flags de ferramenta ficam desligadas.
  ///
  /// Lança [AppConfigException] com uma mensagem acionável se algo faltar.
  factory AppConfig.fromEnvironment() {
    const fakeLabelProcessorDefined = bool.hasEnvironment(
      'WORKSHOP_FAKE_LABEL_PROCESSOR',
    );
    const fakeCameraPermissionDefined = bool.hasEnvironment(
      'WORKSHOP_FAKE_CAMERA_PERMISSION',
    );
    return AppConfig.fromValues(
      baseUrl: const String.fromEnvironment('BASE_URL'),
      devApiKey: const String.fromEnvironment('DEV_API_KEY'),
      updateFeedUrl: const String.fromEnvironment('UPDATE_FEED_URL'),
      githubOwner: const String.fromEnvironment('GITHUB_OWNER'),
      githubRepo: const String.fromEnvironment('GITHUB_REPO'),
      releaseTag: const String.fromEnvironment('RELEASE_TAG'),
      storageNamespace: const String.fromEnvironment('STORAGE_NAMESPACE'),
      resetStorage: const bool.fromEnvironment('RESET_STORAGE'),
      enableWebSemantics: const bool.fromEnvironment('WEB_SEMANTICS'),
      secureStorage: const String.fromEnvironment('SECURE_STORAGE'),
      fakeLabelCamera: const bool.fromEnvironment('WORKSHOP_FAKE_LABEL_CAMERA'),
      fakeLabelFixture: const String.fromEnvironment(
        'WORKSHOP_FAKE_LABEL_FIXTURE',
      ),
      fakeLabelProcessor: fakeLabelProcessorDefined
          ? const bool.fromEnvironment('WORKSHOP_FAKE_LABEL_PROCESSOR')
          : null,
      fakeCameraPermission: fakeCameraPermissionDefined
          ? const bool.fromEnvironment('WORKSHOP_FAKE_CAMERA_PERMISSION')
          : null,
      isReleaseMode: kReleaseMode,
      // Em release nem chegamos a tocar em `window.__E2E_CONFIG__`.
      runtimeOverrides: kReleaseMode
          ? const <String, Object?>{}
          : e2e_runtime.readE2eRuntimeConfig(),
    );
  }

  /// Valida valores crus; usado pelo [AppConfig.fromEnvironment] e por testes.
  ///
  /// [runtimeOverrides] simula `window.__E2E_CONFIG__` (mapa já convertido em
  /// valores Dart, com as mesmas chaves descritas em [AppConfig.fromEnvironment])
  /// e só tem efeito quando `!isReleaseMode`.
  ///
  /// [isDebugMode] é mantido só por compatibilidade da assinatura: não é mais
  /// consultado. O gate das flags de E2E/ferramenta é `!isReleaseMode`, para que
  /// `flutter build web --profile` também funcione; em release tudo fica
  /// bloqueado.
  factory AppConfig.fromValues({
    required String baseUrl,
    String devApiKey = '',
    String updateFeedUrl = '',
    String githubOwner = '',
    String githubRepo = '',
    String releaseTag = '',
    String storageNamespace = '',
    bool resetStorage = false,
    bool enableWebSemantics = false,
    String secureStorage = '',
    bool fakeLabelCamera = false,
    String fakeLabelFixture = '',
    bool? fakeLabelProcessor,
    bool? fakeCameraPermission,
    required bool isReleaseMode,
    bool isDebugMode = false,
    Map<String, Object?> runtimeOverrides = const <String, Object?>{},
  }) {
    // Defesa em profundidade: em release o mapa de runtime é descartado inteiro,
    // inclusive `baseUrl`.
    final overrides = isReleaseMode
        ? const <String, Object?>{}
        : runtimeOverrides;
    final resolvedBaseUrl = _stringOverride(overrides, _baseUrlKeys, baseUrl);
    final resolvedDevApiKey = _stringOverride(
      overrides,
      _devApiKeyKeys,
      devApiKey,
    );
    final resolvedNamespace = _stringOverride(
      overrides,
      _storageNamespaceKeys,
      storageNamespace,
    );
    final resolvedResetStorage = _boolOverride(
      overrides,
      _resetStorageKeys,
      resetStorage,
    );
    final resolvedWebSemantics = _boolOverride(
      overrides,
      _webSemanticsKeys,
      enableWebSemantics,
    );

    final allowToolFlags = !isReleaseMode;
    final namespace = allowToolFlags ? resolvedNamespace.trim() : '';
    return AppConfig._(
      baseUri: validateBaseUrl(resolvedBaseUrl, isReleaseMode: isReleaseMode),
      // Num build release a chave nunca é usada.
      devApiKey: allowToolFlags ? resolvedDevApiKey.trim() : '',
      updateFeedUrl: updateFeedUrl.trim(),
      githubOwner: githubOwner.trim(),
      githubRepo: githubRepo.trim(),
      releaseTag: releaseTag.trim(),
      storageNamespace: namespace,
      resetStorageOnBoot: namespace.isNotEmpty && resolvedResetStorage,
      enableWebSemantics: allowToolFlags && resolvedWebSemantics,
      useMemorySecureStorage:
          allowToolFlags && secureStorage.trim().toLowerCase() == 'memory',
      fakeLabelCamera: allowToolFlags && fakeLabelCamera,
      fakeLabelFixture: fakeLabelFixture.trim().isEmpty
          ? 'FULL'
          : fakeLabelFixture.trim().toUpperCase(),
      fakeLabelProcessor:
          allowToolFlags && (fakeLabelProcessor ?? fakeLabelCamera),
      fakeCameraPermission:
          allowToolFlags && (fakeCameraPermission ?? fakeLabelCamera),
    );
  }

  /// Chaves aceitas em `window.__E2E_CONFIG__` (camelCase + nome do define).
  static const _baseUrlKeys = <String>['baseUrl', 'BASE_URL'];
  static const _devApiKeyKeys = <String>['devApiKey', 'DEV_API_KEY'];
  static const _storageNamespaceKeys = <String>[
    'storageNamespace',
    'STORAGE_NAMESPACE',
  ];
  static const _resetStorageKeys = <String>[
    'resetStorageOnBoot',
    'resetStorage',
    'RESET_STORAGE',
  ];
  static const _webSemanticsKeys = <String>[
    'enableWebSemantics',
    'webSemantics',
    'WEB_SEMANTICS',
  ];

  /// Primeiro override não vazio; senão, o valor do `--dart-define`.
  static String _stringOverride(
    Map<String, Object?> overrides,
    List<String> keys,
    String fallback,
  ) {
    for (final key in keys) {
      final value = overrides[key];
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }
    }
    return fallback;
  }

  /// Primeiro override booleano reconhecível; senão, o valor do define.
  static bool _boolOverride(
    Map<String, Object?> overrides,
    List<String> keys,
    bool fallback,
  ) {
    for (final key in keys) {
      final parsed = _parseBool(overrides[key]);
      if (parsed != null) {
        return parsed;
      }
    }
    return fallback;
  }

  /// Aceita `true`/`false` JS, `1`/`0` e as strings equivalentes.
  static bool? _parseBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      switch (value.trim().toLowerCase()) {
        case 'true':
        case '1':
          return true;
        case 'false':
        case '0':
          return false;
      }
    }
    return null;
  }

  /// Valida o `BASE_URL` e falha com [AppConfigException].
  ///
  /// Em release exige `https://`; fora do release aceita também
  /// `http://localhost` e `http://127.0.0.1` (`scripts/set_env.sh local`).
  static Uri validateBaseUrl(String rawUrl, {required bool isReleaseMode}) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      throw const AppConfigException(
        'BASE_URL ausente: rode com --dart-define-from-file=.env (ver .env.example).',
      );
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const AppConfigException(
        'BASE_URL inválida: use uma URL absoluta http(s) com host.',
      );
    }

    if (uri.scheme == 'https') {
      return uri;
    }

    if (isReleaseMode) {
      throw const AppConfigException(
        'BASE_URL deve usar https:// em builds release.',
      );
    }

    if (!_localHttpHosts.contains(uri.host)) {
      throw const AppConfigException(
        'BASE_URL com http:// só é aceita para localhost/127.0.0.1 fora do release.',
      );
    }

    return uri;
  }
}
