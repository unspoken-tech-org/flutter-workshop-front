import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/security/security_storage.dart';

import '../../support/in_memory_secure_key_value_store.dart';

/// Silencia o log esperado dos cenários de falha, restaurando ao final.
void _silenceAppLoggerWarnings() {
  final previousLevel = AppLogger.minLevel;
  final previousMirror = AppLogger.mirrorToConsole;
  AppLogger.minLevel = LogLevel.error;
  AppLogger.mirrorToConsole = false;
  addTearDown(() {
    AppLogger.minLevel = previousLevel;
    AppLogger.mirrorToConsole = previousMirror;
  });
}

/// Store cuja leitura só termina quando o teste liberar o [gate].
class _SlowReadStore extends InMemorySecureKeyValueStore {
  _SlowReadStore(super.initial);

  final Completer<void> gate = Completer<void>();

  @override
  Future<String?> read(String key) async {
    // Congela o valor no instante em que a leitura começou, para que um
    // write concorrente não altere o retorno atrasado do read.
    final snapshot = values[key];
    await gate.future;
    return snapshot;
  }
}

class _FailingReadStore extends InMemorySecureKeyValueStore {
  @override
  Future<String?> read(String key) async {
    throw StateError('keyring indisponível');
  }
}

class _FailingWriteStore extends InMemorySecureKeyValueStore {
  @override
  Future<void> write(String key, String value) async {
    throw StateError('keyring somente leitura');
  }
}

/// Store cuja primeira escrita fica presa até o teste liberar o [gate].
class _BlockingFirstWriteStore extends InMemorySecureKeyValueStore {
  final Completer<void> gate = Completer<void>();
  int writeCalls = 0;

  @override
  Future<void> write(String key, String value) async {
    writeCalls++;
    if (writeCalls == 1) await gate.future;
    values[key] = value;
  }
}

void main() {
  group('FontScaleController.load', () {
    test('começa em Padrão (100%) quando não há valor salvo', () async {
      final controller = FontScaleController(InMemorySecureKeyValueStore());
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.current, WsFontScale.standard);
      expect(controller.scale, 1.0);
      expect(controller.isDefault, isTrue);
    });

    test('restaura o preset salvo por uma instância anterior', () async {
      final store = InMemorySecureKeyValueStore();
      final first = FontScaleController(store);
      addTearDown(first.dispose);
      await first.setPreset(WsFontScale.large);

      final restored = FontScaleController(store);
      addTearDown(restored.dispose);
      await restored.load();

      expect(restored.current, WsFontScale.large);
      expect(restored.scale, 1.12);
      expect(restored.isDefault, isFalse);
    });

    test('valor desconhecido mantém Padrão e não lança', () async {
      final store = InMemorySecureKeyValueStore({
        FontScaleController.storageKey: 'gigante',
      });
      final controller = FontScaleController(store);
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.current, WsFontScale.standard);
    });

    test('exceção no read mantém Padrão e não lança', () async {
      _silenceAppLoggerWarnings();
      final controller = FontScaleController(_FailingReadStore());
      addTearDown(controller.dispose);

      await expectLater(controller.load(), completes);
      expect(controller.current, WsFontScale.standard);
      expect(controller.isDefault, isTrue);
    });

    test(
      'um load() lento não sobrescreve a escolha feita enquanto lia',
      () async {
        final store = _SlowReadStore({
          FontScaleController.storageKey: WsFontScale.compact.key,
        });
        final controller = FontScaleController(store);
        addTearDown(controller.dispose);

        final loading = controller.load();
        final saving = controller.setPreset(WsFontScale.extraLarge);

        store.gate.complete();
        await loading;
        await saving;

        expect(controller.current, WsFontScale.extraLarge);
        expect(
          store.values[FontScaleController.storageKey],
          WsFontScale.extraLarge.key,
        );
      },
    );
  });

  group('FontScaleController.setPreset', () {
    test('aplica em memória na hora, persiste e avisa os listeners', () async {
      final store = InMemorySecureKeyValueStore();
      final controller = FontScaleController(store);
      addTearDown(controller.dispose);
      var notifications = 0;
      controller.addListener(() => notifications++);

      final saving = controller.setPreset(WsFontScale.large);

      // Efeito imediato: a UI pode reconstruir antes da gravação terminar.
      expect(controller.current, WsFontScale.large);
      expect(notifications, 1);

      await saving;

      expect(store.values[FontScaleController.storageKey], 'large');
      expect(notifications, 1);
    });

    test('erro ao gravar não reverte a seleção em memória nem lança', () async {
      _silenceAppLoggerWarnings();
      final controller = FontScaleController(_FailingWriteStore());
      addTearDown(controller.dispose);

      await expectLater(controller.setPreset(WsFontScale.compact), completes);

      expect(controller.current, WsFontScale.compact);
    });

    test('a última escolha vence quando as gravações se sobrepõem', () async {
      final store = _BlockingFirstWriteStore();
      final controller = FontScaleController(store);
      addTearDown(controller.dispose);

      final first = controller.setPreset(WsFontScale.large);
      final second = controller.setPreset(WsFontScale.compact);

      store.gate.complete();
      await Future.wait([first, second]);

      expect(controller.current, WsFontScale.compact);
      expect(store.values[FontScaleController.storageKey], 'compact');
    });

    test('resetToDefault volta a Padrão e persiste 100%', () async {
      final store = InMemorySecureKeyValueStore();
      final controller = FontScaleController(store);
      addTearDown(controller.dispose);
      await controller.setPreset(WsFontScale.extraLarge);

      await controller.resetToDefault();

      expect(controller.isDefault, isTrue);
      expect(
        store.values[FontScaleController.storageKey],
        WsFontScale.standard.key,
      );
    });
  });

  group('FontScaleController storage', () {
    test('clearProvisioning não apaga o tamanho da fonte escolhido', () async {
      final store = InMemorySecureKeyValueStore();
      final storage = SecurityStorage(store);
      await storage.saveApiKey('key-1');
      final controller = FontScaleController(store);
      addTearDown(controller.dispose);
      await controller.setPreset(WsFontScale.large);

      await storage.clearProvisioning();

      expect(store.values.containsKey('api_key'), isFalse);
      expect(
        store.values[FontScaleController.storageKey],
        WsFontScale.large.key,
      );

      final reloaded = FontScaleController(store);
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.current, WsFontScale.large);
    });
  });
}
