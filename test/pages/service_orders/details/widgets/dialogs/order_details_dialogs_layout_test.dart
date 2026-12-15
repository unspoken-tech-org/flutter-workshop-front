import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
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

import '../../../../../support/fixtures/device_customer_fixture.dart';
import '../../../../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../../../../support/widget_test_harness.dart';

class _StaticListenable implements Listenable {
  const _StaticListenable();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

class _DialogHost extends StatefulWidget {
  final Future<void> Function(BuildContext context) onShow;

  const _DialogHost({required this.onShow});

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.onShow(context));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> _show<T>(BuildContext context, Widget dialog) {
  return showDialog<T>(context: context, builder: (_) => dialog);
}

class _DialogCase {
  final String name;
  final Future<void> Function(BuildContext context) open;
  final Future<void> Function(WidgetTester tester)? interact;

  const _DialogCase(this.name, this.open, {this.interact});
}

class _LayoutCase {
  final String name;
  final Size size;
  final double keyboardInset;
  final double textScale;

  const _LayoutCase(
    this.name,
    this.size, {
    this.keyboardInset = 0,
    this.textScale = 1,
  });
}

const _layouts = <_LayoutCase>[
  _LayoutCase('desktop 1280x900', Size(1280, 900)),
  _LayoutCase('desktop 1280x900 fonte 1.3x', Size(1280, 900), textScale: 1.3),
  _LayoutCase('mobile 390x844 teclado 300', Size(390, 844), keyboardInset: 300),
  _LayoutCase(
    'mobile 390x844 teclado 300 fonte 1.3x',
    Size(390, 844),
    keyboardInset: 300,
    textScale: 1.3,
  ),
];

const _longPhone = CustomerPhones(
  id: 1,
  number: '11999998888',
  isMain: true,
  name: 'Telefone principal da empresa matriz (financeiro)',
);

final _longOriginOrder = DeviceOrderHistoryItem(
  orderId: 842,
  status: StatusEnum.delivered,
  isRevision: false,
  hasUrgency: false,
  problem: 'Atualização de firmware e limpeza interna',
  diagnosis: 'Firmware corrompido',
  technicianName: 'Carlos Eduardo Oliveira dos Santos',
  entryDate: DateTime(2000, 1, 1),
  departureDate: DateTime(2000, 1, 1),
  serviceValue: const Money.fromCents(12000),
  warrantyDays: 90,
);

const _longDevice = PhysicalDeviceModel(
  code: 'AP-1501',
  typeName: 'Notebook gamer',
  brandName: 'Lenovo',
  modelName: 'ThinkPad T14 Gen 4 Intel Core i7 32GB',
  colors: ['Preto fosco com detalhes em azul', 'Prata escovado'],
  label: 'Caixa de entrada — etiqueta amarela na tampa',
  serialNumber: 'SN-BR-9482710-XYZ',
  physicalNotes:
      'Pequenos riscos na tampa superior e na base, teclado com marcas de uso.',
);

const _longMessage =
    'Olá Maria Fernanda Silva de Albuquerque, seu Notebook Lenovo ThinkPad '
    'T14 Gen 4 está pronto para retirada na loja Eletroluk Workshop. Valor '
    'total do serviço: R\$ 1.280,00. A garantia é de 90 dias a partir da '
    'retirada: traga este comprovante.';

List<_DialogCase> _dialogCases() => [
  _DialogCase(
    'AddPaymentDialog',
    (context) => _show<void>(
      context,
      AddPaymentDialog(
        deviceCustomer: makeDeviceCustomer(
          deviceId: 1001,
          customerName: 'Maria Fernanda Silva de Albuquerque',
          serviceValue: const Money.fromCents(28000),
          budgetFee: const Money.fromCents(5000),
        ),
        technicians: const [
          'Carlos Eduardo Oliveira dos Santos',
          'Ana Beatriz de Albuquerque Montenegro',
        ],
      ),
    ),
    interact: (tester) async {
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.paymentDialog.submit'),
      );
    },
  ),
  _DialogCase(
    'ConfirmDeliveryDialog',
    (context) => _show<void>(
      context,
      ConfirmDeliveryDialog(
        orderId: 1001,
        warrantyDays: 90,
        existingDepartureDate: DateTime(2026, 1, 1),
      ),
    ),
  ),
  _DialogCase(
    'ContactFormDialog',
    (context) => _show<void>(
      context,
      const ContactFormDialog(
        orderId: 1001,
        currentOrderStatus: StatusEnum.ready,
        customerPhones: [_longPhone],
        technicians: [
          'Carlos Eduardo Oliveira dos Santos',
          'Ana Beatriz de Albuquerque Montenegro',
        ],
        initialTechnicianName: 'Carlos Eduardo Oliveira dos Santos',
      ),
    ),
  ),
  _DialogCase(
    'EditAccessoriesDialog',
    (context) => _show<void>(
      context,
      const EditAccessoriesDialog(
        orderId: 1001,
        initialAccessories: [
          'Cabo de força original com conector USB-C e adaptador de tomada '
              'bivolt',
          'Controle remoto universal com capa protetora e pilhas inclusas',
        ],
        catalog: [
          'Base de mesa articulada com carregamento sem fio',
          'Fonte externa chaveada 19V 3.42A para notebook',
          'Antena de teclado com suporte magnético',
        ],
      ),
    ),
  ),
  _DialogCase(
    'EditPhysicalDeviceDialog',
    (context) => _show<void>(
      context,
      const EditPhysicalDeviceDialog(device: _longDevice, orderCount: 3),
    ),
  ),
  _DialogCase(
    'ReadyNotificationDialog',
    (context) => _show<void>(
      context,
      const ReadyNotificationDialog(
        orderId: 1001,
        renderedMessage: _longMessage,
        templateBody:
            'Olá {cliente}, seu {aparelho} está pronto para retirada! '
            'Valor: {valor}.',
        customerPhones: [
          CustomerPhones(
            id: 1,
            number: '11999998888',
            isMain: true,
            name: 'Telefone principal da empresa matriz (financeiro)',
          ),
          CustomerPhones(
            id: 2,
            number: '11988887777',
            isMain: false,
            name: 'Esposa',
          ),
        ],
        hasUnsavedChanges: true,
      ),
    ),
    interact: (tester) async {
      final button = find.bySemanticsIdentifier(
        'orderDetails.readyNotification.editMessage',
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
    },
  ),
  _DialogCase(
    'ReadyNotificationDialog bloqueado',
    (context) => _show<void>(
      context,
      const ReadyNotificationDialog(
        orderId: 1001,
        renderedMessage: _longMessage,
        customerPhones: [
          CustomerPhones(
            id: 1,
            number: '11999998888',
            isMain: true,
            name: 'Telefone principal da empresa matriz (financeiro)',
          ),
        ],
        blockedReasons: [
          'Envio automático desabilitado. Ative em Configurações → Mensagens.',
          'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
        ],
      ),
    ),
  ),
  _DialogCase(
    'ReclassifyRevisionDialog',
    (context) => _show<void>(
      context,
      ReclassifyRevisionDialog(
        orderId: 1001,
        currentIsRevision: false,
        originOrder: _longOriginOrder,
      ),
    ),
  ),
  _DialogCase(
    'UndoClosureDialog',
    (context) => _show<void>(
      context,
      const UndoClosureDialog(
        orderId: 1001,
        remaining: Duration(days: 5, hours: 14, minutes: 5),
        currentStatus: StatusEnum.disposed,
        previousStatus: StatusEnum.inProgress,
        restoredWarrantyDays: 90,
      ),
    ),
  ),
  _DialogCase(
    'PhotoQrDialog',
    (context) => _show<void>(
      context,
      PhotoQrDialog(
        orderId: 6,
        subtitle: 'OS-0006 · Notebook Lenovo · ThinkPad T14 Gen 4',
        listenable: const _StaticListenable(),
        usage: () => '8/8',
      ),
    ),
  ),
  _DialogCase(
    'DeletePhotoDialog',
    (context) => _show<void>(
      context,
      DeletePhotoDialog(
        photo: buildPhoto(
          id: 104,
          category: PhotoCategory.defeito,
          technicianName: 'Rafael de Oliveira Albuquerque dos Santos',
        ),
        technicians: const [
          'Carlos Eduardo Oliveira dos Santos',
          'Rafael de Oliveira Albuquerque dos Santos',
        ],
        initialTechnicianName: 'Rafael de Oliveira Albuquerque dos Santos',
      ),
    ),
  ),
  _DialogCase(
    'PhotoCaptureSheet',
    (context) => _show<void>(
      context,
      const PhotoCaptureSheet(
        technicians: [
          'Ana Beatriz de Albuquerque Montenegro',
          'Carlos Eduardo Oliveira dos Santos',
        ],
      ),
    ),
    interact: (tester) async {
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.sheet.camera'),
      );
    },
  ),
];

Future<void> _pumpDialog(
  WidgetTester tester, {
  required _LayoutCase layout,
  required Future<void> Function(BuildContext context) open,
  Future<void> Function(WidgetTester tester)? interact,
}) async {
  configureDesktopTestViewport(tester, size: layout.size);
  if (layout.keyboardInset > 0) {
    tester.view.viewInsets = FakeViewPadding(bottom: layout.keyboardInset);
    addTearDown(tester.view.resetViewInsets);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(disablePageTransitions: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(layout.textScale)),
        child: child!,
      ),
      home: _DialogHost(onShow: open),
    ),
  );
  await tester.pumpAndSettle();
  if (interact != null) {
    await interact(tester);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final dialogCase in _dialogCases()) {
    for (final layout in _layouts) {
      testWidgets('${dialogCase.name} — ${layout.name} sem overflow', (
        tester,
      ) async {
        await _pumpDialog(
          tester,
          layout: layout,
          open: dialogCase.open,
          interact: dialogCase.interact,
        );

        expect(find.byType(Dialog), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: '${dialogCase.name} em ${layout.name}',
        );
      });
    }
  }
}
