import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/widgets/form_fields/device_voltage_field.dart';

import '../../support/widget_test_harness.dart';

void main() {
  Future<void> pumpField(
    WidgetTester tester, {
    DeviceVoltage? value,
    ValueChanged<DeviceVoltage?>? onChanged,
  }) async {
    await pumpAppWidget(
      tester,
      Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: DeviceVoltageField(
              semanticsIdentifier: 'test.voltage',
              value: value,
              onChanged: onChanged ?? (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra o rótulo selecionado e todas as opções do enum', (
    tester,
  ) async {
    await pumpField(tester, value: DeviceVoltage.v220);

    expect(find.text('Tensão'), findsOneWidget);
    expect(find.text('220V'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('test.voltage'));
    await tester.pumpAndSettle();

    for (final label in [
      'Não informado',
      '127V',
      '220V',
      'Bivolt',
      'Bateria/DC',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(
      find.bySemanticsIdentifier('test.voltage.notInformed'),
      findsOneWidget,
    );
    expect(find.bySemanticsIdentifier('test.voltage.v127'), findsOneWidget);
  });

  testWidgets('selecionar uma opção devolve o DeviceVoltage correspondente', (
    tester,
  ) async {
    final changed = <DeviceVoltage?>[];
    await pumpField(tester, onChanged: changed.add);

    await tester.tap(find.bySemanticsIdentifier('test.voltage'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('test.voltage.batteryDc'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(changed, [DeviceVoltage.batteryDc]);

    await tester.tap(find.bySemanticsIdentifier('test.voltage'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('test.voltage.notInformed'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(changed.last, isNull);
  });

  testWidgets('sem valor mostra "Não informado"', (tester) async {
    await pumpField(tester);

    expect(find.text('Não informado'), findsOneWidget);
  });
}
