import 'proxy_mode_web.dart' if (dart.library.io) 'proxy_mode_io.dart' as impl;

/// Sets the workshop-e2e-stack failure proxy mode, as `scripts/proxy-mode.sh <mode>`
/// does: writes `<mode>` to the file the proxy reads on every request.
Future<void> setProxyMode(String mode) => impl.setProxyMode(mode);

/// Restores the proxy to `pass`, so a failure in the test cannot leak a 502
/// mode to the next test or group.
Future<void> resetProxyMode() => impl.resetProxyMode();
