import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';

import '../../support/in_memory_secure_key_value_store.dart';

void main() {
  AppConfig config() => AppConfig.fromValues(
    baseUrl: 'https://api.test',
    devApiKey: 'dev-key',
    isReleaseMode: false,
    isDebugMode: true,
  );

  test(
    'monta o grafo sem estado global: duas instâncias são independentes',
    () {
      final a = AppDependencies.create(config(), InMemorySecureKeyValueStore());
      final b = AppDependencies.create(config(), InMemorySecureKeyValueStore());

      expect(identical(a.authService, b.authService), isFalse);
      expect(identical(a.storage, b.storage), isFalse);
      expect(identical(a.customerRepository, b.customerRepository), isFalse);
      expect(identical(a.catalogRepository, b.catalogRepository), isFalse);

      a.authNotifier.setState(AuthRouteState.authenticated, notify: false);
      expect(b.authNotifier.state, isNot(AuthRouteState.authenticated));
    },
  );

  test('credenciais gravadas pelo storage vão para o store injetado', () async {
    final store = InMemorySecureKeyValueStore();
    final deps = AppDependencies.create(config(), store);

    await deps.storage.saveApiKey('key-1');

    expect(store.values['api_key'], 'key-1');
    expect(await deps.authService.apiKey, 'key-1');
  });

  test('UpdateService é único: a checagem do boot vale para o drawer', () {
    final deps = AppDependencies.create(
      config(),
      InMemorySecureKeyValueStore(),
    );

    deps.updateService.hasCheckedOnStartup = true;

    expect(deps.updateService.hasCheckedOnStartup, isTrue);
  });

  test('a RELEASE_TAG do build define o canal do UpdateService', () {
    final deps = AppDependencies.create(
      AppConfig.fromValues(
        baseUrl: 'https://api.test',
        releaseTag: 'v2.7.0-rc.1-qa',
        isReleaseMode: false,
      ),
      InMemorySecureKeyValueStore(),
    );

    expect(deps.updateService.channel, UpdateChannel.rcQa);
  });

  test('Dio do storage tem timeouts e nenhum interceptor do app', () {
    final dio = AppDependencies.createStorageDio();

    expect(dio.options.baseUrl, isEmpty);
    expect(dio.options.connectTimeout, const Duration(seconds: 15));
    expect(dio.options.sendTimeout, const Duration(seconds: 90));
    expect(dio.options.receiveTimeout, const Duration(seconds: 30));
    expect(dio.interceptors.whereType<QueuedInterceptor>(), isEmpty);
  });
}
