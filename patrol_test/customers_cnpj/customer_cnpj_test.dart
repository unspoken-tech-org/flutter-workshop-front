import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f25_customer_cnpj.yaml`.
void main() {
  appTest('registers and finds customers by CNPJ', (app) async {
    await app.openCustomers();
    await app.tapId('customersList.addCustomer');
    await app.type('customerRegister.name', 'Empresa Gama Ltda');
    await app.type('customerRegister.cpf', Scenario.newCnpj);
    // A disabled field ignores taps, so it never counts as visible.
    await app.$(app.text('Não se aplica a CNPJ')).waitUntilExists();
    await app.type('customerRegister.mainPhone', '1133330003');
    await app.tapId('customerRegister.submit');
    await app.seeText('Ficha do Cliente');
    await app.seeText('Empresa Gama Ltda');
    await app.seeText('CNPJ');
    await app.seeText(Scenario.newCnpjFormatted);

    await app.openCustomers();
    await app.type('customersList.searchField', Scenario.numericCnpj);
    await app.gone(app.id('customersList.card.${Scenario.alphaCnpjCustomer}'));
    await app.see(app.id('customersList.card.${Scenario.numericCnpjCustomer}'));
    await app.seeText(RegExp('Oficina Alfa Ltda'));
    await app.seeText(RegExp(RegExp.escape(Scenario.numericCnpjFormatted)));

    await app.type('customersList.searchField', Scenario.alphaCnpj);
    await app.see(app.id('customersList.card.${Scenario.alphaCnpjCustomer}'));
    await app.seeText(RegExp('Tech Beta S/A'));
    await app.seeText(RegExp(RegExp.escape(Scenario.alphaCnpjFormatted)));

    await app.tapId('drawer.orders');
    await app.type('ordersList.search', Scenario.alphaCnpj);
    await app.seeText('OS encontradas: 1');
    await app.see(app.id('ordersList.card.${Scenario.alphaCnpjOrder}'));

    await app.go('/home');
    await app.openNewOrder();
    await app.type('newOrder.customerSearch', Scenario.numericCnpj);
    await app.seeText(RegExp('Oficina Alfa Ltda'));
    expect(app.text(RegExp('Tech Beta S/A')), findsNothing);
    await app.type('newOrder.customerSearch', Scenario.alphaCnpj);
    await app.seeText(RegExp('Tech Beta S/A'));
    expect(app.text(RegExp('Oficina Alfa Ltda')), findsNothing);
  });
}
