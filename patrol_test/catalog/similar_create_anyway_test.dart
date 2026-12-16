import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/catalog_api.dart';
import '../support/new_device.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f28_catalog_similar_create_anyway.yaml`.
void main() {
  appTest('a similar brand can still be created', (app) async {
    await app.openNewDevice(
      'Quenia Catalogo',
      Scenario.catCreateCustomer,
      'Lavadora',
      Scenario.catBrastempType,
    );
    final api = await CatalogApi.signIn();
    final brands = await api.brands();

    await app.type('newOrder.newDeviceBrand', 'Brastenp');
    // A opção já aparece no meio da digitação ("Brast"): espera o nome completo.
    await app.seeShown(RegExp(r'.*"Brastenp"'));
    await app.tapId('newOrder.newDeviceBrand.create');
    await app.see(
      app.id('newOrder.similarDialog.option.${Scenario.catBrastempBrand}'),
    );
    await app.tapId('newOrder.similarDialog.createAnyway');
    await app.gone(app.id('newOrder.similarDialog'));
    await app.tapId('newOrder.noModel');
    await app.see(app.id('newOrder.newDeviceModel.clear'));
    await app.saveNewDevice('grafite', 'Nao enche');

    expect(CatalogApi.created(brands, await api.brands()), ['brastenp']);
    final device = await api.onlyDevice(Scenario.catCreateCustomer);
    expect(device['brandName'], 'brastenp');
  });
}
