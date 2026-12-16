import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/f27_tamanho_fonte_configuracoes.yaml`.
///
/// "Restaurar padrão" exists only while the scale is not 100%.
void main() {
  appTest('picks a font size and restores the default', (app) async {
    final reset = app.id('settings.fontScale.reset');
    Future<void> reopenSettings() async {
      await app.go('/home');
      await app.see(app.id('home.newOrder'));
      await app.go('/settings');
      await app.see(app.id('settings.fontScale.card'));
    }

    await app.go('/settings');
    await app.see(app.id('settings.fontScale.card'));
    // The scale is kept on the device: a run stopped halfway leaves it set.
    if (reset.evaluate().isNotEmpty) {
      await app.tap(reset);
      await app.gone(reset);
    }
    for (final option in ['compact', 'standard', 'large', 'extra_large']) {
      await app.see(app.id('settings.fontScale.option.$option'));
    }
    app.absent(reset);

    await app.tapId('settings.fontScale.option.large');
    await app.see(reset);
    await reopenSettings();
    await app.see(reset);

    await app.tap(reset);
    await app.gone(reset);
    await app.see(app.id('settings.fontScale.option.standard'));
    await reopenSettings();
    app.absent(reset);
  });
}
