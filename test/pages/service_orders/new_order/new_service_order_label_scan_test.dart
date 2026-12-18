import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/service_order_fixture.dart';

const _scanId = '6f1c0000-0000-4000-8000-000000000001';

void main() {
  late FakeServiceOrderRepository orderRepo;
  late FakeCustomerDeviceRepository deviceRepo;
  late List<UpdateCustomerDeviceInput> patches;
  late List<CreateServiceOrderInput> orders;
  Result<Object?> patchResult = const Ok(null);

  NewServiceOrderController build() {
    patches = [];
    orders = [];
    orderRepo = FakeServiceOrderRepository()
      ..onSearchAccessories = ((_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: [])))
      ..onOpen = (input, _) async {
        orders.add(input);
        return Ok(buildServiceOrder(id: 1));
      };
    deviceRepo = FakeCustomerDeviceRepository()
      ..onListByCustomer = ((_) async =>
          Ok([buildCustomerDeviceSummary(id: 501)]))
      ..onUpdate = (id, input) async {
        patches.add(input);
        return switch (patchResult) {
          Ok() => Ok(buildCustomerDeviceDetail()),
          Err(:final failure) => Err(failure),
        };
      };
    final controller = NewServiceOrderController(
      serviceOrderRepository: orderRepo,
      customerDeviceRepository: deviceRepo,
      catalogRepository: FakeCatalogRepository(),
      whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
      customerRepository: FakeCustomerRepository(),
      idempotencyKeyGenerator: () => 'k',
    );
    addTearDown(controller.dispose);
    return controller;
  }

  setUp(() => patchResult = const Ok(null));

  test('PATCH MODEL_WITHOUT_SERIAL envia tensão só se o candidato não tem, '
      'consome o scan e a OS não reenvia labelScanId', () async {
    final controller = build();
    await controller.selectCustomer(buildCustomerLookupItem(customerId: 10));

    final ok = await controller.attachScanToExistingDevice(
      customerDeviceId: 501,
      serialNumber: ' 3220 ',
      scannedVoltage: DeviceVoltage.v220,
      candidateVoltage: null,
      labelScanId: _scanId,
    );
    expect(ok, isTrue);
    expect(patches.single.toJson(), {
      'serialNumber': '3220',
      'voltage': 'V220',
      'labelScanId': _scanId,
    });
    expect(controller.selectedDevice?.id, 501);

    await controller.attachScanToExistingDevice(
      customerDeviceId: 501,
      serialNumber: '3220',
      scannedVoltage: DeviceVoltage.v220,
      candidateVoltage: DeviceVoltage.v127,
      labelScanId: _scanId,
    );
    expect(patches.last.toJson().containsKey('voltage'), isFalse);
    expect(patches.last.clearVoltage, isFalse);

    await controller.submitForExistingDevice(
      customerDeviceId: 501,
      problem: 'Não liga',
    );
    expect(orders.single.toJson().containsKey('labelScanId'), isFalse);
  });

  test('SERIAL leva labelScanId junto do customerDeviceId', () async {
    final controller = build();
    await controller.submitForExistingDevice(
      customerDeviceId: 501,
      problem: 'Não liga',
      labelScanId: _scanId,
    );
    expect(orders.single.toJson()['labelScanId'], _scanId);
    expect(orders.single.toJson()['customerDeviceId'], 501);
  });

  test('409 label-scan.already-used vira mensagem amigável', () async {
    final controller = build();
    patchResult = const Err(
      ConflictFailure(
        message: 'x',
        code: 'label-scan.already-used',
        statusCode: 409,
      ),
    );
    final messages = <UiMessage>[];
    final sub = controller.messages.listen(messages.add);
    addTearDown(sub.cancel);
    final ok = await controller.attachScanToExistingDevice(
      customerDeviceId: 501,
      serialNumber: '1',
      scannedVoltage: null,
      candidateVoltage: null,
      labelScanId: _scanId,
    );
    await Future<void>.delayed(Duration.zero);
    expect(ok, isFalse);
    expect(
      messages.map((m) => m.text),
      contains(NewServiceOrderController.labelScanAlreadyUsedMessage),
    );
  });

  test(
    '400 de catálogo no PATCH reutiliza catalogValidationErrorMessage',
    () async {
      final controller = build();
      patchResult = const Err(
        ValidationFailure(
          message:
              "Modelo 'x' não existe no catálogo; selecione ou crie pelo campo",
          code: 'erro.validacao',
          statusCode: 400,
        ),
      );
      final messages = <UiMessage>[];
      final sub = controller.messages.listen(messages.add);
      addTearDown(sub.cancel);
      await controller.attachScanToExistingDevice(
        customerDeviceId: 501,
        serialNumber: '1',
        scannedVoltage: null,
        candidateVoltage: null,
        labelScanId: _scanId,
      );
      await Future<void>.delayed(Duration.zero);
      expect(messages.single.text, startsWith('Modelo não existe no catálogo'));
    },
  );

  for (final existing in [true, false]) {
    test(
      '409 label-scan.already-used no salvar (${existing ? 'existente' : 'novo'}) '
      'descarta o labelScanId e o próximo envio sai sem ele',
      () async {
        final controller = build();
        var calls = 0;
        orderRepo.onOpen = (input, _) async {
          orders.add(input);
          if (calls++ == 0) {
            return const Err(
              ConflictFailure(
                message: 'x',
                code: 'label-scan.already-used',
                statusCode: 409,
              ),
            );
          }
          return Ok(buildServiceOrder(id: 1));
        };
        String? scanId = _scanId;
        Future<Object?> submit() => existing
            ? controller.submitForExistingDevice(
                customerDeviceId: 501,
                problem: 'p',
                labelScanId: scanId,
                onLabelScanAlreadyUsed: () => scanId = null,
              )
            : controller.submitForNewDevice(
                customerId: 1,
                typeBrandModel: TypeBrandModelInput(
                  type: 't',
                  brand: 'b',
                  model: 'm',
                ),
                colors: const [],
                problem: 'p',
                labelScanId: scanId,
                onLabelScanAlreadyUsed: () => scanId = null,
              );

        expect(await submit(), isNull);
        expect(scanId, isNull);
        expect(await submit(), isNotNull);
        expect(orders.first.toJson()['labelScanId'], _scanId);
        expect(orders.last.toJson().containsKey('labelScanId'), isFalse);
      },
    );
  }
}
