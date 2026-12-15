import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/services/update/android_update_platform.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const platform = ChannelAndroidUpdatePlatform();
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  void mock(
    MethodChannel channel,
    Future<Object?> Function(MethodCall call) handler,
  ) {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, handler);
    addTearDown(
      () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
  }

  group('ensureInstallPermission', () {
    late int requests;

    /// [granted]: o que o Android responde a cada consulta, em ordem.
    void mockPermission(List<bool> granted) {
      requests = 0;
      final answers = granted.iterator;
      mock(ChannelAndroidUpdatePlatform.channel, (call) async {
        expect(call.method, 'canInstallPackages');
        answers.moveNext();
        return answers.current;
      });
      mock(permissions, (call) async {
        expect(call.method, 'requestPermissions');
        requests++;
        final permission = (call.arguments as List).single as int;
        // O plugin responde "negada" abaixo da API 26; vale o canal do app.
        return {permission: 0};
      });
    }

    test('não pede quando já pode instalar', () async {
      mockPermission([true]);

      expect(await platform.ensureInstallPermission(), isTrue);
      expect(requests, 0);
    });

    test('pede e confirma no Android quando o usuário volta', () async {
      mockPermission([false, true]);

      expect(await platform.ensureInstallPermission(), isTrue);
      expect(requests, 1);
    });

    test('é falsa quando o usuário volta sem conceder', () async {
      mockPermission([false, false]);

      expect(await platform.ensureInstallPermission(), isFalse);
      expect(requests, 1);
    });
  });

  test('openInstaller envia o caminho do APK ao Android', () async {
    final calls = <MethodCall>[];
    mock(ChannelAndroidUpdatePlatform.channel, (call) async {
      calls.add(call);
      return null;
    });

    await platform.openInstaller('/cache/app_update/a.apk');

    expect(calls.single.method, 'openInstaller');
    expect(calls.single.arguments, {'path': '/cache/app_update/a.apk'});
  });

  test('keepScreenOn liga e desliga no Android', () async {
    final calls = <(String, Object?)>[];
    mock(ChannelAndroidUpdatePlatform.channel, (call) async {
      calls.add((call.method, call.arguments));
      return null;
    });

    await platform.keepScreenOn(true);
    await platform.keepScreenOn(false);

    expect(calls, [('keepScreenOn', true), ('keepScreenOn', false)]);
  });

  test('a pasta dos APKs fica no cache do app', () async {
    mock(pathProvider, (_) async => '/cache');

    expect((await platform.updateDirectory()).path, '/cache/app_update');
  });

  test('waitUntilForeground espera o app voltar ao primeiro plano', () async {
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    void moveTo(List<AppLifecycleState> states) =>
        states.forEach(binding.handleAppLifecycleStateChanged);
    moveTo([AppLifecycleState.resumed]);
    await platform.waitUntilForeground();

    moveTo([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    var completed = false;
    final wait = platform.waitUntilForeground().then((_) => completed = true);
    await pumpEventQueue();
    expect(completed, isFalse);

    moveTo([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await wait;
    expect(completed, isTrue);
  });
}
