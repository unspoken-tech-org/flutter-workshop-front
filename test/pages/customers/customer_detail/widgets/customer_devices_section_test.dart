import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_service_order_repositories.dart';
import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _wrap(FakeCustomerDeviceRepository repo) =>
    Provider<CustomerDeviceRepository>.value(
      value: repo,
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustomerDevicesSection(customerId: 10),
          ),
        ),
      ),
    );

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

      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      expect(find.text('Aparelhos do Cliente'), findsOneWidget);
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('Identificação: TV da sala'), findsOneWidget);
      expect(find.textContaining('possível(is) duplicado(s)'), findsOneWidget);
      expect(find.text('Sem imagem'), findsOneWidget);
    },
  );

  group('aviso de duplicados', () {
    testWidgets(
      'pular o grupo dispensa o chip na sessão em vez de cair no fallback',
      (tester) async {
        configureDesktopTestViewport(tester, size: const Size(1440, 1200));

        final repo = FakeCustomerDeviceRepository();
        repo.onListByCustomer = (_) async => Ok([
          buildCustomerDeviceSummary(id: 12, duplicateCandidateIds: const [13]),
          buildCustomerDeviceSummary(id: 13, duplicateCandidateIds: const [12]),
        ]);

        await tester.pumpWidget(_wrap(repo));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Possíveis duplicados'), findsOneWidget);

        await tester.tap(
          find.bySemanticsIdentifier(
            'customerDetail.dismissDuplicatesButton.AP-12',
          ),
        );
        await tester.pumpAndSettle();

        // `duplicateDevicesCount` continua > 0, mas o aviso dispensado não pode
        // reaparecer como chip de contagem na mesma sessão.
        expect(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
          findsNothing,
        );
        expect(find.textContaining('possível(is) duplicado(s)'), findsNothing);
      },
    );

    testWidgets('fallback de contagem aparece sem grupos locais', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1200));

      final repo = FakeCustomerDeviceRepository();
      // Candidato aponta para um aparelho que não está na lista do cliente:
      // não há grupo para o diálogo, só a contagem devolvida pela API.
      repo.onListByCustomer = (_) async => Ok([
        buildCustomerDeviceSummary(id: 21, duplicateCandidateIds: const [999]),
      ]);

      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
        findsOneWidget,
      );
      expect(find.textContaining('possível(is) duplicado(s)'), findsOneWidget);
    });
  });

  testWidgets('falha ao unificar aparelhos mostra erro na tela (R54)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1200));

    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => Ok([
      buildCustomerDeviceSummary(id: 12, duplicateCandidateIds: const [13]),
      buildCustomerDeviceSummary(id: 13, duplicateCandidateIds: const [12]),
    ]);
    // É o que o `ApiClient` entrega num 502: o interceptor já mostrou o toast
    // global, então o controller não publica outra mensagem (`emitFailure`).
    repo.onMerge = (_, _) async =>
        const Err(ServerFailure(statusCode: 502, shownGlobally: true));

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('possível duplicado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unificar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar unificação'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('customerDetail.mergeError'),
      findsOneWidget,
    );
    expect(
      find.text('Não foi possível unificar os aparelhos. Tente novamente.'),
      findsOneWidget,
    );
    // A falha preserva os dois aparelhos na lista.
    expect(find.text('AP-12'), findsOneWidget);
    expect(find.text('AP-13'), findsOneWidget);
  });
}
