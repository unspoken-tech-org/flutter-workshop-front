import '../support/app_tester.dart';
import '../support/proxy_mode.dart';

/// Port of `workshop-e2e-stack/flows/faults/sad_proxy_502_boot.yaml`.
///
/// A gateway 502 on `/v1/**` keeps the session and the Home shows the inline
/// retry instead of dropping to the setup screen.
void main() {
  appTest(
    'a 502 on boot shows the Home retry and keeps the session',
    (app) async {
      await app.see(app.id('home.stats.retry'));
      await app.see(app.id('drawer.customers'));
      app.absent(app.id('setup.apiKey'));
    },
    beforeLaunch: () => setProxyMode('502'),
    afterTest: resetProxyMode,
  );
}
