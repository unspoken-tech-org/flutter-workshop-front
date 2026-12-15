import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_notice_chip.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_physical_device_modal.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/unify_devices_modal.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_capture_sheet.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_dialogs.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/add_payment_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/confirm_delivery_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_accessories_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_physical_device_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/ready_notification_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/reclassify_revision_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/undo_closure_dialog.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_qr_dialog.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/form_fields/similar_catalog_dialog.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';

import '../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../support/fixtures/device_customer_fixture.dart';
import '../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../support/fixtures/whatsapp_session_fixture.dart';
import '../visual_fixtures.dart';
import '../visual_harness.dart';

class _FakeUpdateService extends Fake implements UpdateService {
  _FakeUpdateService({this.onInstall});

  /// Quando existe, o diálogo instala pelo app, como no Android.
  final Future<void> Function(
    void Function(double? progress) onProgress,
    void Function(UpdateInstallStage stage) onStageChange,
  )?
  onInstall;

  @override
  bool canInstall(UpdateInfo info) => onInstall != null;

  @override
  bool get canCancelInstall => true;

  @override
  Future<void> downloadAndInstall(
    UpdateInfo updateInfo, {
    void Function(double? progress)? onProgress,
    void Function(UpdateInstallStage stage)? onStageChange,
    UpdateInstallCancellation? cancellation,
  }) => onInstall!(onProgress!, onStageChange!);

  @override
  Future<void> openDownloadUrl(String url) async {}
}

VisualScenario _androidUpdateScenario(_FakeUpdateService service) =>
    VisualScenario(
      builder: () => DialogHost(
        onShow: (ctx) => UpdateDialog.show(
          ctx,
          UpdateInfo(
            latestVersion: '2.7.0-rc.10-qa',
            currentVersion: '2.7.0-rc.2-qa',
            downloadUrl: 'https://example.com/app.apk',
            releaseNotes: 'Atualização do app Android pelo próprio app.',
            publishedAt: DateTime(2026, 12, 15, 10, 30),
            releaseHistory: [
              for (final version in ['2.7.0-rc.10-qa', '2.7.0-rc.9-qa'])
                ReleaseNoteEntry(
                  version: version,
                  notes: 'Atualização do app Android pelo próprio app.',
                  publishedAt: DateTime(2026, 12, 15),
                ),
            ],
          ),
          service,
        ),
      ),
      afterPump: (tester) async {
        await tester.tap(find.text('Atualizar Agora'));
        await pumpFrames(tester);
      },
    );

Map<String, VisualScenario> buildModalScenarios() => {
  'os_details__modal_pagamento': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => showDialog<void>(
        context: ctx,
        builder: (_) => AddPaymentDialog(
          deviceCustomer: makeDeviceCustomer(
            deviceId: 1001,
            customerName: 'Maria Fernanda Silva',
            serviceValue: const Money.fromCents(28000),
            budgetFee: const Money.fromCents(5000),
          ),
          technicians: const ['Carlos', 'João', 'Ana'],
        ),
      ),
    ),
  ),
  'os_details__modal_entrega': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) =>
          ConfirmDeliveryDialog.show(ctx, orderId: 1001, warrantyDays: 90),
    ),
  ),
  'os_details__modal_entrega_sem_garantia': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) =>
          ConfirmDeliveryDialog.show(ctx, orderId: 1001, warrantyDays: null),
    ),
  ),
  'os_details__modal_qr': VisualScenario(
    builder: () {
      final usage = ValueNotifier<int>(3);
      return DialogHost(
        onShow: (ctx) => PhotoQrDialog.show(
          ctx,
          orderId: 6,
          subtitle: 'OS-0006 · Notebook Lenovo · ThinkPad T14',
          listenable: usage,
          usage: () => '3/8',
        ),
      );
    },
  ),
  'os_details__modal_nova_foto': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => PhotoCaptureSheet.show(
        ctx,
        technicians: const ['Carlos', 'Mariana Souza'],
        initialTechnicianName: 'Mariana Souza',
      ),
    ),
  ),
  'os_details__modal_excluir_foto': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => DeletePhotoDialog.show(
        ctx,
        photo: buildPhoto(
          id: 104,
          category: PhotoCategory.defeito,
          technicianName: 'Mariana Souza',
        ),
        technicians: const ['Carlos', 'Mariana Souza'],
        initialTechnicianName: 'Mariana Souza',
      ),
    ),
  ),
  'modal__contato': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => ContactFormDialog.show(
        ctx,
        orderId: 1001,
        currentOrderStatus: StatusEnum.ready,
        customerPhones: const [
          CustomerPhones(
            id: 1,
            number: '11999990000',
            isMain: true,
            name: 'Principal',
          ),
          CustomerPhones(
            id: 2,
            number: '11988881111',
            isMain: false,
            name: 'Esposa',
          ),
        ],
        technicians: const ['Carlos', 'João'],
      ),
    ),
  ),
  'modal__editar_acessorios': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => EditAccessoriesDialog.show(
        ctx,
        orderId: 1001,
        initialAccessories: const ['Cabo de força', 'Controle remoto'],
        catalog: const [
          'Cabo de força',
          'Controle remoto',
          'Base de mesa',
          'Fonte externa',
          'Antena',
        ],
      ),
    ),
  ),
  'modal__editar_aparelho': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => EditPhysicalDeviceDialog.show(
        ctx,
        orderCount: 3,
        device: const PhysicalDeviceModel(
          code: 'AP-501',
          typeName: 'Televisor',
          brandName: 'Samsung',
          modelName: 'UN50AU7700',
          colors: ['Preto'],
          label: 'Sala',
          serialNumber: 'SN-TV-998877',
          physicalNotes: 'Pequeno risco na moldura inferior direita.',
        ),
      ),
    ),
  ),
  'modal__notificacao_pronto': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => ReadyNotificationDialog.show(
        ctx,
        orderId: 1001,
        renderedMessage:
            'Olá Maria Fernanda Silva, seu Televisor Samsung UN50AU7700 (OS #1001) está pronto para retirada! Valor: R\$ 280,00.',
        customerPhones: const [
          CustomerPhones(
            id: 1,
            number: '11999990000',
            isMain: true,
            name: 'Principal',
          ),
          CustomerPhones(
            id: 2,
            number: '11988881111',
            isMain: false,
            name: 'Esposa',
          ),
        ],
      ),
    ),
  ),
  'modal__reclassificar_revisao': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => ReclassifyRevisionDialog.show(
        ctx,
        orderId: 1001,
        currentIsRevision: false,
        originOrder: DeviceOrderHistoryItem(
          orderId: 842,
          status: StatusEnum.delivered,
          isRevision: false,
          hasUrgency: false,
          problem: 'Atualização de firmware e limpeza interna',
          diagnosis: 'Firmware corrompido',
          technicianName: 'Carlos',
          entryDate: DateTime(2026, 3, 10),
          departureDate: DateTime(2026, 3, 14),
          serviceValue: const Money.fromCents(12000),
          warrantyDays: 90,
        ),
      ),
    ),
  ),
  'modal__desfazer_encerramento': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => UndoClosureDialog.show(
        ctx,
        orderId: 1001,
        remaining: const Duration(days: 5, hours: 14),
        currentStatus: StatusEnum.delivered,
        previousStatus: StatusEnum.ready,
        restoredWarrantyDays: 90,
      ),
    ),
  ),
  'modal__duplicar_aparelho': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => DuplicatePhysicalDeviceModal.show(
        ctx,
        template: makeRichCustomerDevices().first,
      ),
    ),
  ),
  'modal__unificar_aparelhos': VisualScenario(
    builder: () {
      final devices = makeRichCustomerDevices();
      final group = CustomerDuplicateGroup(
        signature: 'televisor|samsung|un50au7700|preto',
        devices: [devices[0], devices[1]],
      );
      return DialogHost(
        onShow: (ctx) => UnifyDevicesModal.show(ctx, group: group),
      );
    },
  ),
  'modal__whatsapp_qr': VisualScenario(
    builder: () {
      final repo = FakeWhatsAppSessionRepository(
        statusResult: Ok(
          buildWhatsAppSession(
            connected: false,
            status: WhatsAppSession.statusScanQrCode,
            phone: null,
          ),
        ),
        onQrCode: () async =>
            Ok(buildWhatsAppQrCode(qrCodeBase64: syntheticQrPngBase64)),
      );
      final controller = WhatsAppConnectionController(repository: repo);
      unawaited(controller.load());
      return DialogHost(
        onShow: (ctx) => WhatsAppQrDialog.show(ctx, controller),
      );
    },
    afterPump: (tester) async {
      final qr = find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
        matching: find.byType(Image),
      );
      await tester.runAsync(
        () => precacheImage(tester.widget<Image>(qr).image, tester.element(qr)),
      );
      await pumpFrames(tester);
    },
  ),
  'modal__catalogo_similar': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => SimilarCatalogDialog.show(
        ctx,
        kind: CatalogKind.brand,
        typedName: 'Samsumg',
        options: const [
          CatalogMatch(id: 1, name: 'Samsung', deviceCount: 48),
          CatalogMatch(id: 2, name: 'Sanyo', deviceCount: 6),
        ],
        semanticsPrefix: 'catalog.similar',
      ),
    ),
  ),
  'modal__atualizacao_app': VisualScenario(
    builder: () => DialogHost(
      onShow: (ctx) => UpdateDialog.show(
        ctx,
        UpdateInfo(
          latestVersion: '2.4.0',
          currentVersion: '2.3.1',
          downloadUrl: 'https://example.com/download',
          releaseNotes:
              '• Fotos na Ordem de Serviço com captura direta.\n• Melhorias de desempenho na busca de clientes.\n• Correção na formatação de valores.',
          publishedAt: DateTime(2026, 12, 10),
        ),
        _FakeUpdateService(),
      ),
    ),
  ),
  'modal__atualizacao_android_baixando': _androidUpdateScenario(
    _FakeUpdateService(
      onInstall: (onProgress, onStageChange) {
        onStageChange(UpdateInstallStage.downloading);
        onProgress(0.42);
        return Completer<void>().future;
      },
    ),
  ),
  'modal__atualizacao_android_erro': _androidUpdateScenario(
    _FakeUpdateService(
      onInstall: (_, _) async =>
          throw const UpdateInstallException('Falha ao baixar a atualização'),
    ),
  ),
  'modal__atualizacao_android_permissao': _androidUpdateScenario(
    _FakeUpdateService(
      onInstall: (_, _) async => throw const UpdatePermissionDeniedException(),
    ),
  ),
};
