import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/controllers/order_details_prototype_controller.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

Finder _bySemanticsIdentifier(String identifier) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.identifier == identifier,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('OrderDetailsPrototypeController rules (A1–A12)', () {
    test(
      'A1/A2/D-4: unmarking revision keeps originOrderId and leaves values at R\$ 0,00',
      () {
        final controller = OrderDetailsPrototypeController(
          initialScenario: OrderScenario.openRevision,
        );
        expect(controller.deviceCustomer.revision, isTrue);
        expect(controller.data.originOrderId, 1380);

        final error = controller.reclassifyRevision(isRevision: false);
        expect(error, isNull);
        expect(controller.deviceCustomer.revision, isFalse);
        expect(controller.data.originOrderId, 1380);
        expect(controller.deviceCustomer.budgetFee, Money.zero);
        expect(controller.deviceCustomer.serviceValue, Money.zero);
      },
    );

    test(
      'A3: marking revision zeroes budgetFee and serviceValue, and blocks when payments exist',
      () {
        final controller = OrderDetailsPrototypeController(
          initialScenario: OrderScenario.openRevision,
        );
        controller.reclassifyRevision(isRevision: false);
        controller.saveOperationalEdits(
          problem: controller.deviceCustomer.problem,
          budget: controller.deviceCustomer.budget ?? '',
          observation: controller.deviceCustomer.observation,
          warrantyDays: 90,
          budgetFee: const Money.fromCents(4000),
          serviceValue: const Money.fromCents(25000),
          technicianName: controller.deviceCustomer.technicianName,
          entryDate: controller.deviceCustomer.entryDate,
        );

        // Adding a payment blocks marking as revision (409 has-payments).
        controller.addPayment(
          paymentType: PaymentType.pix,
          category: PaymentCategory.budgetFee,
          amount: const Money.fromCents(4000),
          paymentDate: DateTime.now(),
          receivedBy: 'Ana Paula',
        );
        final blockedError = controller.reclassifyRevision(isRevision: true);
        expect(blockedError, isNotNull);
        expect(controller.deviceCustomer.revision, isFalse);

        // Without payments, marking as revision zeroes both budgetFee and serviceValue.
        final cleanData = controller.data.copyWith(
          deviceCustomer: controller.deviceCustomer.copyWith(
            payments: const [],
          ),
        );
        final cleanController = OrderDetailsPrototypeController.withData(
          cleanData,
        );
        final okError = cleanController.reclassifyRevision(isRevision: true);
        expect(okError, isNull);
        expect(cleanController.deviceCustomer.revision, isTrue);
        expect(cleanController.deviceCustomer.budgetFee, Money.zero);
        expect(cleanController.deviceCustomer.serviceValue, Money.zero);
      },
    );

    test(
      'A12: leaving notApproved restores warranty; closing zeroes urgency and keeps revision',
      () {
        final controller = OrderDetailsPrototypeController(
          initialScenario: OrderScenario.openRevision,
        );
        expect(controller.data.warrantyDays, 90);
        expect(controller.deviceCustomer.hasUrgency, isTrue);
        expect(controller.deviceCustomer.revision, isTrue);

        controller.updateStatus(StatusEnum.notApproved);
        expect(controller.data.warrantyDays, isNull);

        controller.updateStatus(StatusEnum.approved);
        expect(controller.data.warrantyDays, 90);

        controller.updateStatus(StatusEnum.delivered);
        expect(controller.deviceCustomer.hasUrgency, isFalse);
        expect(controller.deviceCustomer.revision, isTrue);
        expect(controller.data.canUndoClosure, isTrue);
      },
    );

    test(
      'A8/A9/A10: undoClosure works for disposed, restores previous status & warranty, and hides if subsequent order exists',
      () {
        final disposed = OrderDetailsPrototypeController(
          initialScenario: OrderScenario.closedDisposed,
        );
        expect(disposed.data.canUndoClosure, isTrue);
        final restored = disposed.undoClosure();
        expect(restored, StatusEnum.notApproved);
        expect(disposed.deviceCustomer.deviceStatus, StatusEnum.notApproved);
        expect(disposed.deviceCustomer.departureDate, isNull);
        expect(disposed.data.warrantyDays, isNull);

        final withSubsequent = OrderDetailsPrototypeController.withData(
          OrderDetailsMockFactory.buildScenario(
            OrderScenario.closedWithin4h,
          ).copyWith(hasSubsequentOrder: true),
        );
        expect(withSubsequent.data.canUndoClosure, isFalse);
      },
    );

    test(
      'A11/D-3: updateDepartureDate updates date on closed order and recalculates warranty',
      () {
        final controller = OrderDetailsPrototypeController(
          initialScenario: OrderScenario.closedAfter4h,
        );
        final newDate = DateTime.now().subtract(const Duration(days: 2));
        final err = controller.updateDepartureDate(newDate);
        expect(err, isNull);
        expect(controller.deviceCustomer.departureDate?.day, newDate.day);
        expect(controller.data.warrantyExpiresAt, isNotNull);
      },
    );
  });

  group('ServiceOrderDetailsPrototypePage widgets (A4–A21)', () {
    Widget wrapPage(OrderScenario scenario) {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                ServiceOrderDetailsPrototypePage(initialScenario: scenario),
          ),
        ],
      );
      return ChangeNotifierProvider(
        create: (_) => WsDrawerController(),
        child: MaterialApp.router(
          scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
          routerConfig: router,
        ),
      );
    }

    testWidgets(
      'A6, A15, A16, A17, A19–A21 render cleanly at 1280px and 420px without overflow',
      (tester) async {
        for (final size in const [Size(1280, 900), Size(420, 900)]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(wrapPage(OrderScenario.openRevision));
          await tester.pumpAndSettle();

          // A15: Imprimir OS e WhatsApp removidos do cabeçalho; Etiqueta mantida.
          expect(
            _bySemanticsIdentifier('proto.orderDetails.printOrder'),
            findsNothing,
          );
          expect(
            _bySemanticsIdentifier('proto.orderDetails.whatsapp'),
            findsNothing,
          );
          expect(find.text('Imprimir OS'), findsNothing);
          expect(find.text('Etiqueta AP-0482'), findsOneWidget);

          // A16: 4 acessórios no mock -> mostra 3 + "Ver mais (+1)" e botão Editar.
          expect(find.text('Ver mais (+1)'), findsOneWidget);
          expect(
            _bySemanticsIdentifier('proto.orderDetails.editAccessories'),
            findsOneWidget,
          );

          // A17: "Acessórios deixados" saiu do card de condições.
          expect(find.text('Acessórios deixados'), findsNothing);

          // A6: Dica de revisão sem cobrança visível nos Valores e Pagamentos.
          expect(
            find.text(
              'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
            ),
            findsNWidgets(2),
          );

          expect(tester.takeException(), isNull, reason: 'Overflow at $size');
        }
        await tester.binding.setSurfaceSize(null);
      },
    );

    testWidgets(
      'A7: selecting Entregue opens ConfirmDeliveryDialog before closing',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(wrapPage(OrderScenario.openRevision));
        await tester.pumpAndSettle();

        await tester.tap(_bySemanticsIdentifier('proto.orderDetails.status'));
        await tester.pumpAndSettle();

        await tester.tap(
          _bySemanticsIdentifier('proto.orderDetails.status.delivered'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confirmar entrega'), findsNWidgets(2));
        expect(
          find.textContaining('A garantia deste aparelho é de 90 dias'),
          findsOneWidget,
        );

        // Cancel keeps order open.
        await tester.tap(
          _bySemanticsIdentifier('proto.orderDetails.confirmDelivery.cancel'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Confirmar entrega'), findsNothing);
        expect(
          _bySemanticsIdentifier('proto.orderDetails.status'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'A11/D-3 & A13: closedWithin4h shows clickable departureDate and revision suggestion banner',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(wrapPage(OrderScenario.closedWithin4h));
        await tester.pumpAndSettle();

        expect(
          _bySemanticsIdentifier('proto.orderDetails.departureDate'),
          findsOneWidget,
        );
        expect(find.text('Abrir nova OS (sugerir revisão)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
