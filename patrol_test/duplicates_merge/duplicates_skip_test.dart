import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_duplicates_skip.yaml`.
///
/// "Pular por agora" lasts for the session only.
void main() {
  appTest('skipping a duplicate lasts until the queue reloads', (app) async {
    const group = 'duplicates.group.${Scenario.williamGroup}';
    await app.see(app.id('home.duplicatesReview'));
    await app.seeShown(
      RegExp(r'[0-9]+ grupos? de aparelhos possivelmente duplicados?'),
    );
    await app.tapId('home.duplicatesReview');
    await app.seeShown('Unificação de Aparelhos Duplicados');
    await app.type('duplicates.search', 'William Lote E');
    await app.tapId('$group.skip');

    await app.tapId('duplicates.filter.skipped');
    await app.seeShown('Pulado nesta sessão');
    await app.tapId('$group.undo');
    await app.tapId('duplicates.filter.pending');
    await app.see(app.id('$group.skip'));

    await app.tapId('duplicates.reloadHeader');
    await app.see(app.id('$group.skip'));

    // On the customer record, skipping hides the warning until a restart.
    final chip = app.id('customerDetail.duplicatesChip');
    await app.openCustomer('William Lote E', Scenario.williamCustomer);
    await app.tap(chip);
    await app.seeShown('Possíveis duplicados');
    await app.tap(
      app.id(RegExp(r'^customerDetail\.dismissDuplicatesButton\.')),
    );
    await app.gone(chip);

    await app.launch();
    await app.openCustomer('William Lote E', Scenario.williamCustomer);
    await app.see(chip);
  });
}
