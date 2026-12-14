import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_capture_sheet.dart';

void main() {
  testWidgets('keeps the buttons above the system navigation bar', (
    tester,
  ) async {
    const navBar = 48.0;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: navBar);
    tester.view.viewPadding = const FakeViewPadding(bottom: navBar);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => PhotoCaptureSheet.show(
                context,
                technicians: const ['luiz'],
                initialTechnicianName: 'luiz',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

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
}
