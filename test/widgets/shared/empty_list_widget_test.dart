import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

void main() {
  testWidgets(
    'EmptyListWidget does not overflow vertically in tight height (filters open at 1280x720)',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 896,
              height: 85,
              child: EmptyListWidget(message: 'Nenhum registro encontrado'),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Nenhum registro encontrado'), findsOneWidget);
    },
  );
}
