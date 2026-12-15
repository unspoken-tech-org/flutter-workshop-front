import 'dart:async';
import 'dart:io';

import 'package:flutter_workshop_front/services/update/android_update_platform.dart';

/// [AndroidUpdatePlatform] de teste: registra a ordem das chamadas em [calls].
class FakeAndroidUpdatePlatform implements AndroidUpdatePlatform {
  FakeAndroidUpdatePlatform(this.directory);

  final Directory directory;
  final List<String> calls = [];
  final List<String> openedPaths = [];

  Future<bool> Function() onEnsurePermission = () async => true;
  Future<void> Function() onWaitForeground = () async {};
  Object? installerError;
  Object? keepScreenOnError;

  /// Pedidos de manter a tela ligada, em ordem; fora de [calls].
  final List<bool> screenOn = [];

  @override
  Future<Directory> updateDirectory() async => directory;

  @override
  Future<bool> ensureInstallPermission() {
    calls.add('permission');
    return onEnsurePermission();
  }

  @override
  Future<void> keepScreenOn(bool enabled) async {
    screenOn.add(enabled);
    final error = keepScreenOnError;
    if (error != null) throw error;
  }

  @override
  Future<void> waitUntilForeground() {
    calls.add('foreground');
    return onWaitForeground();
  }

  @override
  Future<void> openInstaller(String apkPath) async {
    calls.add('installer');
    final error = installerError;
    if (error != null) throw error;
    openedPaths.add(apkPath);
  }
}
