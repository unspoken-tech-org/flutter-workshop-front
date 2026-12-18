import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_physical_device_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

const _device = PhysicalDeviceModel(
  code: 'AP-501',
  typeName: 'Televisor',
  brandName: 'Samsung',
  modelName: 'UN50AU7700',
  colors: ['Preto'],
  label: 'Sala',
  serialNumber: 'SN-TV-998877',
  physicalNotes: 'Pequeno risco na moldura.',
);

class _DialogHost extends StatefulWidget {
  final PhysicalDeviceModel device;
  final int orderCount;

  const _DialogHost({
    super.key,
    required this.device,
    required this.orderCount,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  PhysicalDeviceModel? result;

  Future<void> _open() async {
    final selected = await EditPhysicalDeviceDialog.show(
      context,
      device: widget.device,
      orderCount: widget.orderCount,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir aparelho'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  PhysicalDeviceModel device = _device,
  int orderCount = 1,
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(key: hostKey, device: device, orderCount: orderCount),
  );
  await tester.tap(find.text('Abrir aparelho'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  group('render', () {
    testWidgets('mostra os dados atuais do aparelho nos campos', (
      tester,
    ) async {
      await _openDialog(tester);

      expect(find.text('Editar aparelho físico'), findsOneWidget);
      expect(
        find.text('AP-501 · Televisor Samsung · UN50AU7700'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.label'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.serial'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.colors'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.voltage'),
        findsOneWidget,
      );
      expect(find.text('Não informado'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.notes'),
        findsOneWidget,
      );
      expect(find.text('Sala'), findsOneWidget);
      expect(find.text('SN-TV-998877'), findsOneWidget);
      expect(find.text('Preto'), findsOneWidget);
      expect(find.text('Pequeno risco na moldura.'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.physicalDevice.multiOrderWarning',
        ),
        findsNothing,
      );
    });

    testWidgets('avisa quando o aparelho tem mais de uma OS', (tester) async {
      await _openDialog(tester, orderCount: 3);

      expect(
        find.bySemanticsIdentifier(
          'orderDetails.physicalDevice.multiOrderWarning',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Este aparelho tem 3 OS.'), findsOneWidget);
    });
  });

  group('resultado', () {
    testWidgets('salvar devolve o aparelho com os campos editados', (
      tester,
    ) async {
      final hostKey = await _openDialog(tester);

      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.label'),
        '  Etiqueta nova  ',
      );
      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.serial'),
        ' SN-123 ',
      );
      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.notes'),
        '  Notas atualizadas  ',
      );
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EditPhysicalDeviceDialog), findsNothing);
      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(result!.label, 'Etiqueta nova');
      expect(result.serialNumber, 'SN-123');
      expect(result.physicalNotes, 'Notas atualizadas');
      expect(result.colors, ['Preto']);
      expect(result.code, 'AP-501');
    });

    testWidgets('cancelar devolve null', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.cancel'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isNull);
    });

    testWidgets('tensão pode ser definida pelo dropdown', (tester) async {
      final hostKey = await _openDialog(tester);
      final voltageField = find.bySemanticsIdentifier(
        'orderDetails.physicalDevice.voltage',
      );
      await tester.ensureVisible(voltageField);
      await tester.tap(voltageField);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.voltage.v220'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result!.voltage, DeviceVoltage.v220);
    });

    testWidgets('"Não informado" limpa a tensão para null no resultado', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        device: _device.copyWith(voltage: DeviceVoltage.v127),
      );
      expect(find.text('127V'), findsOneWidget);

      final voltageField = find.bySemanticsIdentifier(
        'orderDetails.physicalDevice.voltage',
      );
      await tester.ensureVisible(voltageField);
      await tester.tap(voltageField);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.physicalDevice.voltage.notInformed',
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result!.voltage, isNull);
    });

    testWidgets('fechar pelo X devolve null', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.close'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isNull);
    });
  });
}
