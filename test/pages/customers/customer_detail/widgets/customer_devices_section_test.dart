import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_service_order_repositories.dart';
import '../../../../support/fixtures/service_order_fixture.dart';

void main() {
  testWidgets(
    'CustomerDevicesSection renders physical devices, duplicate chip, and last order',
    (tester) async {
      final repo = FakeCustomerDeviceRepository();
      repo.onListByCustomer = (_) async => Ok([
        buildCustomerDeviceSummary(
          id: 501,
          label: 'TV da sala',
          duplicateCandidateIds: const [502],
          lastOrder: CustomerDeviceOrderSummary(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 20, 10, 0),
            problem: 'Sem imagem',
            budgetFee: const Money.fromCents(5000),
            serviceValue: const Money.fromCents(15000),
            revision: false,
            urgency: false,
          ),
        ),
      ]);

      await tester.pumpWidget(
        Provider<CustomerDeviceRepository>.value(
          value: repo,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CustomerDevicesSection(customerId: 10),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aparelhos do Cliente'), findsOneWidget);
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('Identificação: TV da sala'), findsOneWidget);
      expect(find.textContaining('possível(is) duplicado(s)'), findsOneWidget);
      expect(find.text('Sem imagem'), findsOneWidget);
    },
  );
}
