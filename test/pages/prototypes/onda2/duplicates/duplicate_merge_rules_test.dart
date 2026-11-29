import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

Widget _wrapWithProviders(Widget child) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (context, state) => child)],
  );
  return ChangeNotifierProvider<WsDrawerController>(
    create: (_) => WsDrawerController(),
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });
  group('DuplicateMerge rules (D1-D2)', () {
    test(
      'D2: validateDuplicateMergeSelection returns 409 on overlapping orders',
      () {
        final groups = buildDuplicateMergeMockGroups();
        final overlappingGroup = groups.firstWhere((g) => g.id == 'GRP-006');

        final result = validateDuplicateMergeSelection(
          group: overlappingGroup,
          targetDeviceCode: 3201,
          absorbedDeviceCodes: {3202},
        );

        expect(result.isValid, isFalse);
        expect(result.statusCode, 409);
        expect(result.errorMessage, contains('409'));
        expect(result.errorMessage, contains('#3201'));
        expect(result.errorMessage, contains('#3202'));
      },
    );

    test(
      'D2: validateDuplicateMergeSelection passes on non-overlapping group',
      () {
        final groups = buildDuplicateMergeMockGroups();
        final validGroup = groups.firstWhere((g) => g.id == 'GRP-001');

        final result = validateDuplicateMergeSelection(
          group: validGroup,
          targetDeviceCode: 1020,
          absorbedDeviceCodes: {3450},
        );

        expect(result.isValid, isTrue);
        expect(result.statusCode, isNull);
      },
    );

    testWidgets(
      'D1 & D2: renders session-only skip copy and shows 409 error when merging overlapping group',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _wrapWithProviders(const DuplicateMergePrototypePage()),
        );
        await tester.pumpAndSettle();

        // D1 copy checks
        expect(find.text('Pular por agora'), findsWidgets);
        expect(find.text('Recarregar fila'), findsOneWidget);
        expect(find.textContaining('Pulados na sessão'), findsOneWidget);
        expect(find.text('Pular / Manter separados'), findsNothing);
        expect(find.text('Resetar sessão'), findsNothing);

        // Navigate to page 2 where GRP-006 (overlapping) lives
        await tester.ensureVisible(find.text('Próxima'));
        await tester.tap(find.text('Próxima'));
        await tester.pumpAndSettle();

        expect(find.text('Roberto Mendes'), findsOneWidget);
        expect(
          find.text('Sobreposição de datas (conflito 409)'),
          findsOneWidget,
        );

        // Trigger merge on GRP-006 (last "Unificar selecionados" button on page 2)
        final mergeButtons = find.text('Unificar selecionados');
        await tester.ensureVisible(mergeButtons.last);
        await tester.tap(mergeButtons.last);
        await tester.pumpAndSettle();

        // Confirm dialog
        await tester.tap(find.text('Confirmar unificação').last);
        await tester.pumpAndSettle();

        // Expect inline 409 error banner and group remains pending
        expect(find.textContaining('Erro 409 (sobreposição)'), findsWidgets);
      },
    );
  });
}
