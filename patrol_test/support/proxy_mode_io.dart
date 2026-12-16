import 'dart:io';

const _modeFile = String.fromEnvironment('PROXY_MODE_FILE');

Future<void> setProxyMode(String mode) async {
  if (_modeFile.isEmpty) {
    throw StateError(
      'PROXY_MODE_FILE is not defined; run the tests through '
      'scripts/patrol/run.sh',
    );
  }
  await File(_modeFile).writeAsString('$mode\n', flush: true);
}

Future<void> resetProxyMode() => setProxyMode('pass');
