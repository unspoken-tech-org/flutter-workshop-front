import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/camera_orientation.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/fake_label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/device_statistics_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/widget_test_harness.dart';

const _scanId = '6f1c0000-0000-4000-8000-000000000001';

/// Segura a resposta do scan até o teste liberar.
class _PendingScanRepo extends Fake implements LabelScanRepository {
  final response = Completer<Result<LabelScanResult>>();

  @override
  Future<Result<LabelScanResult>> scan({
    required int customerId,
    required Uint8List bytes,
    required String mediaType,
  }) => response.future;
}

class _NoopOrientation implements CameraOrientation {
  @override
  Future<void> allowLandscape() async {}
  @override
  Future<void> lockPortrait() async {}
}

class _SilentTelemetry extends LabelScanTelemetry {
  @override
  void emit(LabelScanTelemetryRecord record) {}
}

void main() {
  testWidgets('girar para paisagem (>= 800dp) com a câmera aberta não perde '
      'a leitura nem o rascunho do aparelho novo (WORKS-168)', (tester) async {
    configureDesktopTestViewport(tester, size: const Size(390, 844));
    final scanRepo = _PendingScanRepo();
    final orderRepo = FakeServiceOrderRepository()
      ..onSearchAccessories = ((_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: [])))
      ..onGetStatistics = () async => Ok(makeDeviceStatistics());
    final deviceRepo = FakeCustomerDeviceRepository()
      ..onListByCustomer = (customerId) async =>
          Ok([buildCustomerDeviceSummary(id: 501, customerId: customerId)]);
    final customerRepo = FakeCustomerRepository()
      ..onGetCustomer = (customerId) async =>
          Ok(makeCustomerModel(customerId: customerId));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ServiceOrderRepository>.value(value: orderRepo),
          Provider<WhatsAppSessionRepository>.value(
            value: FakeWhatsAppSessionRepository(),
          ),
          Provider<CustomerDeviceRepository>.value(value: deviceRepo),
          Provider<CustomerRepository>.value(value: customerRepo),
          Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
          Provider<LabelScanSetup?>.value(
            value: LabelScanSetup(
              repository: scanRepo,
              cameraFactory: () => FakeLabelCamera(fixture: 'FULL'),
              permissionGate: const GrantedCameraPermissionGate(),
              processor: const FakeLabelImageProcessor(),
              telemetry: _SilentTelemetry(),
              fakeCamera: true,
              orientation: _NoopOrientation(),
            ),
          ),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: const MaterialApp(home: NewServiceOrderPage(customerId: 10)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('newOrder.openNewDeviceForm'));
    await tester.pumpAndSettle();
    final notes = find.descendant(
      of: find.bySemanticsIdentifier('newOrder.newDeviceNotes'),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(notes);
    await tester.enterText(notes, 'Carcaça riscada na lateral');
    await tester.pumpAndSettle();

    final sectionState = tester.state(find.byType(DeviceStepSection));

    final scanButton = find.bySemanticsIdentifier('newOrder.scanLabel');
    await tester.ensureVisible(scanButton);
    await tester.tap(scanButton);
    await tester.pumpAndSettle();

    // Câmera aberta: o celular gira para paisagem e volta, cruzando 800dp.
    configureDesktopTestViewport(tester, size: const Size(900, 390));
    await tester.pumpAndSettle();
    configureDesktopTestViewport(tester, size: const Size(390, 844));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('labelCamera.shutter'));
    await tester.pump(const Duration(milliseconds: 500));

    // Gira de novo com o scan em andamento (aguardando a API).
    configureDesktopTestViewport(tester, size: const Size(900, 390));
    await tester.pump(const Duration(milliseconds: 500));
    configureDesktopTestViewport(tester, size: const Size(390, 844));
    await tester.pump(const Duration(milliseconds: 500));

    scanRepo.response.complete(
      const Ok(
        LabelScanResult(
          scanId: _scanId,
          extracted: LabelScanExtracted(
            brand: LabelScanField(value: 'black & decker', confidence: 0.95),
            model: LabelScanField(value: 'bdv3000br', confidence: 0.95),
            voltage: LabelScanField(value: 'BIVOLT', confidence: 0.95),
          ),
          suggestion: LabelScanSuggestion(
            brand: LabelScanCatalogMatch(value: 'black & decker', id: 7),
            model: LabelScanCatalogMatch(value: 'bdv3000br', id: 70),
            voltage: DeviceVoltage.bivolt,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Mesmo State: reparentado pela GlobalKey, não recriado.
    expect(tester.state(find.byType(DeviceStepSection)), same(sectionState));
    expect(find.text('Black & Decker'), findsOneWidget);
    expect(find.text('Bdv3000br'), findsOneWidget);
    expect(find.text('Bivolt'), findsWidgets);
    expect(find.text('Carcaça riscada na lateral'), findsOneWidget);
  });
}
