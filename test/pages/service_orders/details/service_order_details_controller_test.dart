import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/input_payment.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_controller.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('ServiceOrderDetailsController.canAddPayment (R33)', () {
    Future<(ServiceOrderDetailsController, FakeServiceOrderRepository)> build({
      required StatusEnum status,
      required bool revision,
    }) async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetById = (_) async =>
          Ok(buildServiceOrder(id: 1001, revision: revision, status: status));
      final controller = ServiceOrderDetailsController(
        orderId: 1001,
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: FakeCustomerDeviceRepository(),
        catalogRepository: FakeCatalogRepository(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      return (controller, orderRepo);
    }

    InputPayment payment() => InputPayment(
      deviceId: 1001,
      value: const Money.fromCents(15000),
      paymentType: PaymentType.pix,
      category: PaymentCategory.service,
      paymentDate: DateTime(2026),
    );

    test('delivered order allows payment and calls createPayment', () async {
      final (controller, orderRepo) = await build(
        status: StatusEnum.delivered,
        revision: false,
      );
      var calls = 0;
      orderRepo.onCreatePayment = (_) async {
        calls++;
        return const Ok(null);
      };

      expect(controller.canAddPayment, isTrue);
      expect(await controller.addPayment(payment()), isTrue);
      expect(calls, 1);
    });

    test('disposed order blocks payment without calling the API', () async {
      final (controller, orderRepo) = await build(
        status: StatusEnum.disposed,
        revision: false,
      );
      var calls = 0;
      orderRepo.onCreatePayment = (_) async {
        calls++;
        return const Ok(null);
      };

      expect(controller.canAddPayment, isFalse);
      expect(await controller.addPayment(payment()), isFalse);
      expect(calls, 0);
    });

    test('revision order blocks payment even when delivered', () async {
      final (controller, _) = await build(
        status: StatusEnum.delivered,
        revision: true,
      );

      expect(controller.canAddPayment, isFalse);
    });
  });

  group('ServiceOrderDetailsController', () {
    test(
      'loads order, disables payment on revision, and computes warranty preview',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetById = (_) async => Ok(
          buildServiceOrder(
            id: 1001,
            revision: true,
            warrantyDays: 90,
            status: StatusEnum.ready,
          ),
        );

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
        );
        addTearDown(controller.dispose);

        await controller.load();

        expect(controller.order?.id, 1001);
        expect(controller.canAddPayment, isFalse);
        expect(
          controller.previewWarrantyUntil(DateTime(2026, 11, 1)),
          DateTime(2027, 1, 30),
        );
      },
    );

    test(
      'setRevision emits expired warranty warning and maps 409 has-payments',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onSetRevision = (_, _, _) async => Ok(
          buildServiceOrder(
            id: 1001,
            revision: true,
            warnings: const ['warranty.expired'],
          ),
        );

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
        );
        addTearDown(controller.dispose);

        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        final ok = await controller.setRevision(
          revision: true,
          originOrderId: 900,
        );
        expect(ok, isTrue);
        expect(messages.last.text, contains('garantia de origem vencida'));

        orderRepo.onSetRevision = (_, _, _) async => const Err(
          ConflictFailure(
            message: '',
            code: 'service-order.has-payments',
            statusCode: 409,
          ),
        );

        final failed = await controller.setRevision(revision: true);
        expect(failed, isFalse);
        expect(messages.last, isA<UiError>());
      },
    );

    test(
      'updateOrder sends UpdateServiceOrderInput and undoClose reloads state',
      () async {
        UpdateServiceOrderInput? capturedInput;
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onUpdate = (_, input) async {
          capturedInput = input;
          return Ok(buildServiceOrder(id: 1001, problem: 'Novo problema'));
        };
        orderRepo.onUndoClose = (_) async =>
            Ok(buildServiceOrder(id: 1001, status: StatusEnum.ready));

        final controller = ServiceOrderDetailsController(
          orderId: 1001,
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository(),
          catalogRepository: FakeCatalogRepository(),
        );
        addTearDown(controller.dispose);

        final updated = await controller.updateOrder(
          const UpdateServiceOrderInput(problem: 'Novo problema'),
        );
        expect(updated, isTrue);
        expect(capturedInput?.toJson(), {'problem': 'Novo problema'});

        final undone = await controller.undoClose();
        expect(undone, isTrue);
        expect(controller.order?.status, StatusEnum.ready);
      },
    );
  });
}
