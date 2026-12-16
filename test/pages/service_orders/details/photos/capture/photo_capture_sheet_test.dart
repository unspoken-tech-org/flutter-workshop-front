import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_capture_sheet.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

class _Host extends StatefulWidget {
  final List<String> technicians;
  final String? initialTechnicianName;

  const _Host({
    super.key,
    required this.technicians,
    this.initialTechnicianName,
  });

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  PhotoCaptureRequest? result;

  Future<void> _open() async {
    final selected = await PhotoCaptureSheet.show(
      context,
      technicians: widget.technicians,
      initialTechnicianName: widget.initialTechnicianName,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir nova foto'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_HostState>> _open(
  WidgetTester tester, {
  List<String> technicians = const ['luiz', 'ana'],
  String? initialTechnicianName = 'luiz',
  Size surfaceSize = const Size(1280, 900),
  double keyboardInset = 0,
  double bottomInset = 0,
  TextScaler? textScaler,
}) async {
  if (keyboardInset > 0) {
    tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
    addTearDown(tester.view.resetViewInsets);
  }
  if (bottomInset > 0) {
    tester.view.padding = FakeViewPadding(bottom: bottomInset);
    tester.view.viewPadding = FakeViewPadding(bottom: bottomInset);
    addTearDown(() {
      tester.view.resetPadding();
      tester.view.resetViewPadding();
    });
  }
  final hostKey = GlobalKey<_HostState>();
  await pumpAppWidget(
    tester,
    _Host(
      key: hostKey,
      technicians: technicians,
      initialTechnicianName: initialTechnicianName,
    ),
    surfaceSize: surfaceSize,
    textScaler: textScaler,
  );
  await tester.tap(find.text('Abrir nova foto'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  testWidgets('abre como diálogo do DS com categoria Entrada por padrão', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byType(WsDialog), findsOneWidget);
    expect(find.text('Nova foto'), findsOneWidget);
    expect(find.text('Categoria'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.category.ENTRADA'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.technician'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.camera'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.gallery'),
      findsOneWidget,
    );
  });

  testWidgets('categoria escolhida e Câmera devolvem o pedido', (tester) async {
    final hostKey = await _open(tester);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.category.PRONTO'),
    );
    await tester.pump();
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.camera'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PhotoCaptureSheet), findsNothing);
    final result = hostKey.currentState!.result;
    expect(result, isNotNull);
    expect(result!.category, PhotoCategory.pronto);
    expect(result.technicianName, 'luiz');
    expect(result.source, PhotoSource.camera);
  });

  testWidgets('Galeria valida o técnico e devolve o pedido após escolher', (
    tester,
  ) async {
    final hostKey = await _open(
      tester,
      technicians: const ['luiz', 'ana'],
      initialTechnicianName: null,
    );

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.gallery'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informe o técnico'), findsOneWidget);
    expect(find.byType(PhotoCaptureSheet), findsOneWidget);
    expect(hostKey.currentState!.result, isNull);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.technician'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.technician.luiz'),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.gallery'),
    );
    await tester.pumpAndSettle();

    final result = hostKey.currentState!.result;
    expect(result, isNotNull);
    expect(result!.category, PhotoCategory.entrada);
    expect(result.technicianName, 'luiz');
    expect(result.source, PhotoSource.gallery);
  });

  testWidgets('fechar pelo X devolve null', (tester) async {
    final hostKey = await _open(tester);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.close'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PhotoCaptureSheet), findsNothing);
    expect(hostKey.currentState!.result, isNull);
  });

  testWidgets('keeps the buttons above the system navigation bar', (
    tester,
  ) async {
    const navBar = 48.0;
    await _open(tester, surfaceSize: const Size(400, 800), bottomInset: navBar);

    for (final label in ['Câmera', 'Galeria']) {
      final rect = tester.getRect(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(rect.bottom, lessThanOrEqualTo(800 - navBar), reason: label);
    }
  });

  testWidgets('390px com teclado de 300 e fonte 1.3x não dá overflow', (
    tester,
  ) async {
    await _open(
      tester,
      technicians: const [
        'Ana Beatriz de Albuquerque Montenegro',
        'Carlos Eduardo Oliveira dos Santos',
      ],
      initialTechnicianName: null,
      surfaceSize: const Size(390, 844),
      keyboardInset: 300,
      textScaler: const TextScaler.linear(1.3),
    );

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.sheet.camera'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informe o técnico'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
