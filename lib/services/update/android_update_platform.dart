import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// O que a atualização precisa do Android, atrás de uma fronteira pequena para
/// os testes.
abstract class AndroidUpdatePlatform {
  /// Pasta privada dos APKs baixados, a única que o FileProvider expõe.
  Future<Directory> updateDirectory();

  /// Pede a permissão de instalar apps, se faltar, e diz se ela foi concedida.
  Future<bool> ensureInstallPermission();

  /// Impede a tela de apagar sozinha: com ela apagada, o Android corta a rede
  /// do app em segundos e o download falha.
  Future<void> keepScreenOn(bool enabled);

  /// Termina quando o app está em primeiro plano. Em segundo plano, o Android
  /// ignora em silêncio a abertura do instalador.
  Future<void> waitUntilForeground();

  /// Abre o instalador do sistema; não espera o usuário concluir.
  Future<void> openInstaller(String apkPath);
}

/// [AndroidUpdatePlatform] sobre o canal da `MainActivity`.
class ChannelAndroidUpdatePlatform implements AndroidUpdatePlatform {
  const ChannelAndroidUpdatePlatform();

  static const MethodChannel channel = MethodChannel(
    'com.eletroluk.workshop/app_update',
  );

  /// Igual ao `path` de `res/xml/update_file_paths.xml`.
  static const String directoryName = 'app_update';

  @override
  Future<Directory> updateDirectory() async {
    final cache = await getTemporaryDirectory();
    return Directory('${cache.path}/$directoryName');
  }

  @override
  Future<bool> ensureInstallPermission() async {
    // O estado vem do canal: abaixo da API 26 o permission_handler responde
    // sempre "negada", embora lá a permissão por app não exista.
    if (await _canInstallPackages()) return true;
    await Permission.requestInstallPackages.request();
    return _canInstallPackages();
  }

  Future<bool> _canInstallPackages() async =>
      await channel.invokeMethod<bool>('canInstallPackages') ?? false;

  @override
  Future<void> keepScreenOn(bool enabled) =>
      channel.invokeMethod<void>('keepScreenOn', enabled);

  @override
  Future<void> waitUntilForeground() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      return Future.value();
    }
    final resumed = Completer<void>();
    late final AppLifecycleListener listener;
    listener = AppLifecycleListener(
      onResume: () {
        listener.dispose();
        resumed.complete();
      },
    );
    return resumed.future;
  }

  @override
  Future<void> openInstaller(String apkPath) =>
      channel.invokeMethod<void>('openInstaller', {'path': apkPath});
}
