import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/other_devices_tab_section.dart';

import '../../../../support/widget_test_harness.dart';

void main() {
  testWidgets('aba Outros Aparelhos não exibe Tensão', (tester) async {
    const summary = OtherPhysicalDeviceSummary(
      code: 'AP-002',
      typeName: 'Celular',
      brandName: 'Apple',
      modelName: 'iPhone 14',
      colors: ['Preto'],
      label: 'Recepção',
      serialNumber: 'F2LX98K10P',
      withinWarranty: false,
      lastOrderId: 2,
      lastOrderStatus: StatusEnum.inProgress,
    );

    await pumpAppWidget(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: OtherDevicesTabSection(
            devices: const [summary],
            onTapOrder: (_) {},
          ),
        ),
      ),
      surfaceSize: const Size(1280, 800),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tensão'), findsNothing);
    expect(find.textContaining('127V'), findsNothing);
    expect(find.textContaining('Bivolt'), findsNothing);
    expect(
      find.bySemanticsIdentifier('orderDetails.otherDevice.AP-002'),
      findsOneWidget,
    );
  });
}
