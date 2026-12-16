import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/scenario.dart';

const _orderA = 'ordersList.card.${Scenario.tiagoOrderA}';
const _orderB = 'ordersList.card.${Scenario.tiagoOrderB}';

/// Port of `workshop-e2e-stack/flows/f24_orders_search_ap_os.yaml`.
void main() {
  appTest('searches orders by code, customer, document and phone', (app) async {
    await app.tapId('drawer.orders');
    await app.see(app.id('ordersList.search'));

    for (final term in [
      Scenario.tiagoOrderACode,
      Scenario.tiagoOrderA,
      'AP-${Scenario.tiagoDeviceA}',
      '#${Scenario.tiagoOrderA}',
    ]) {
      await app._finds(term, [_orderA]);
    }
    // The label, the serial number and the model are not searchable.
    for (final term in [
      Scenario.tiagoLabel,
      Scenario.tiagoSerial,
      'Tiago F1',
    ]) {
      await app._findsNothing(term);
    }
    for (final term in [
      Scenario.tiagoCpf,
      Scenario.tiagoPhone,
      '(11) 95555-0003',
      '95555-0003',
      'Tiago Motorola',
      Scenario.tiagoName,
    ]) {
      await app._finds(term, [_orderA, _orderB]);
    }

    // The last search, combined with the status filter.
    await app._toggleStatus('EM_ANDAMENTO', expected: 1);
    expect(app.id(_orderA), findsOneWidget);
    await app._toggleStatus('PRONTO', expected: 2);
    expect(app.id(_orderA), findsOneWidget);
    expect(app.id(_orderB), findsOneWidget);
    await app._toggleStatus('EM_ANDAMENTO', expected: 1);
    expect(app.id(_orderB), findsOneWidget);
    expect(app.id(_orderA), findsNothing);
  });
}

extension on AppTester {
  /// The count of the previous search stays on screen until the new result
  /// arrives, so each search starts from the opposite result.
  Future<void> _finds(String term, List<String> cards) async {
    await _search('sem resultado');
    await seeText('Nenhuma OS encontrada');
    await _search(term);
    await seeText('OS encontradas: ${cards.length}');
    for (final card in cards) {
      await see(id(card));
    }
  }

  Future<void> _findsNothing(String term) async {
    await _search(Scenario.tiagoName);
    await seeText('OS encontradas: 2');
    await _search(term);
    await seeText('Nenhuma OS encontrada');
  }

  Future<void> _search(String term) => type('ordersList.search', term);

  Future<void> _toggleStatus(String status, {required int expected}) async {
    await tapId('ordersList.advancedButton');
    await seeText('Filtros Avançados');
    await tapId('ordersList.panel.statusChip.$status');
    await tapId('ordersList.sideSheet.close');
    await gone(text('Filtros Avançados'));
    await seeText('OS encontradas: $expected');
  }
}
