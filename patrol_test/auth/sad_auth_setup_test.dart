import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/auth/sad_auth_setup.yaml`.
///
/// The group runs without `DEV_API_KEY`: a revoked key must not authenticate
/// and the app stays on the initial setup screen.
void main() {
  appTest('a revoked key is rejected on the initial setup screen', (app) async {
    await app.see(app.id('setup.apiKey'));
    await app.seeShown('Configuração Inicial');
    await app.type('setup.apiKey', 'workshop-e2e-stack-revoked-synthetic-0003');
    await app.tapId('setup.submit');
    await app.seeShown(
      'Falha na autenticação. Verifique a chave e sua conexão.',
    );
    app.absent(app.id('drawer.customers'));
  }, setup: true);
}
