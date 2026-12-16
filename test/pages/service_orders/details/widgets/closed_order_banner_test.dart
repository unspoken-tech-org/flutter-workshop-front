import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/closed_order_banner.dart';

import '../../../../support/fixtures/device_customer_fixture.dart';

OrderDetailsViewData _bannerData({
  required StatusEnum status,
  required Duration undoRemaining,
}) {
  final now = DateTime.now();
  return OrderDetailsViewData(
    deviceCustomer: makeDeviceCustomer(
      deviceStatus: status,
      departureDate: now.subtract(const Duration(days: 1)),
    ),
    physicalDevice: const PhysicalDeviceModel(
      code: 'AP-0001',
      typeName: 'Notebook',
      brandName: 'Dell',
      modelName: 'Inspiron',
      colors: ['Preto'],
      label: '',
      serialNumber: '123456',
      physicalNotes: '',
    ),
    accessories: const [],
    warrantyDays: 30,
    undoRemaining: undoRemaining,
    deviceHistory: const [],
  );
}

Future<void> _pumpBanner(
  WidgetTester tester, {
  required double width,
  required double textScale,
  required OrderDetailsViewData data,
  required List<FlutterErrorDetails> errors,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details);
    originalOnError?.call(details);
  };
  addTearDown(() {
    FlutterError.onError = originalOnError;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ClosedOrderBanner(
            data: data,
            onOpenNewOrder: () {},
            onUndoClosure: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const undoRemaining = Duration(hours: 23, minutes: 59);

  for (final width in const [360.0, 390.0]) {
    for (final scale in const [1.0, 1.25]) {
      testWidgets(
        'Entregue com garantia ativa não estoura em ${width.toInt()}px '
        'na escala $scale',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final handle = tester.ensureSemantics();

          await _pumpBanner(
            tester,
            width: width,
            textScale: scale,
            data: _bannerData(
              status: StatusEnum.delivered,
              undoRemaining: undoRemaining,
            ),
            errors: errors,
          );

          expect(find.text('OS-0001 encerrada como Entregue'), findsOneWidget);
          expect(find.textContaining('Garantia ativa até'), findsOneWidget);
          expect(
            find.bySemanticsIdentifier('orderDetails.undoClosure'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('orderDetails.openNewOrder'),
            findsOneWidget,
          );
          expect(
            find.text('Desfazer encerramento (23h 59min)'),
            findsOneWidget,
          );
          expect(find.text('Abrir nova OS (sugerir revisão)'), findsOneWidget);
          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );

      testWidgets(
        'Descartado não estoura em ${width.toInt()}px na escala $scale',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final handle = tester.ensureSemantics();

          await _pumpBanner(
            tester,
            width: width,
            textScale: scale,
            data: _bannerData(
              status: StatusEnum.disposed,
              undoRemaining: undoRemaining,
            ),
            errors: errors,
          );

          expect(
            find.text('OS-0001 encerrada como Descartado'),
            findsOneWidget,
          );
          expect(
            find.textContaining('aparelho descartado não permite'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('orderDetails.undoClosure'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('orderDetails.openNewOrder'),
            findsNothing,
          );
          expect(
            find.text('Desfazer encerramento (23h 59min)'),
            findsOneWidget,
          );
          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
          handle.dispose();
        },
      );
    }
  }

  testWidgets('desktop mantém mensagem e ações lado a lado sem overflow', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final handle = tester.ensureSemantics();

    await _pumpBanner(
      tester,
      width: 1200,
      textScale: 1.0,
      data: _bannerData(
        status: StatusEnum.delivered,
        undoRemaining: undoRemaining,
      ),
      errors: errors,
    );

    final undo = find.bySemanticsIdentifier('orderDetails.undoClosure');
    final openNew = find.bySemanticsIdentifier('orderDetails.openNewOrder');
    final subtitle = find.textContaining('Garantia ativa até');
    expect(undo, findsOneWidget);
    expect(openNew, findsOneWidget);
    expect(subtitle, findsOneWidget);

    final undoRect = tester.getRect(undo);
    final subtitleRect = tester.getRect(subtitle);
    expect(undoRect.top, lessThan(subtitleRect.bottom));
    expect(undoRect.left, greaterThan(subtitleRect.left));
    expect(errors, isEmpty);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
