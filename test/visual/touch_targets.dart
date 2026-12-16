import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';

typedef SmallTouchTarget = ({String label, Size size});

/// Controles tocáveis menores que 44×44, medidos pelo nó de semântica (a área
/// que o leitor de tela e o dedo alcançam).
///
/// Ignora os cortados pelas bordas laterais (rolagem horizontal): a medida
/// deles não é a real.
List<SmallTouchTarget> findSmallTouchTargets(WidgetTester tester) {
  final view = tester.view;
  final screenWidth = view.physicalSize.width / view.devicePixelRatio;
  final found = <SmallTouchTarget>[];

  void visit(SemanticsNode node, Matrix4 parentTransform) {
    final transform = parentTransform.clone();
    if (node.transform case final own?) transform.multiply(own);
    final data = node.getSemanticsData();
    final tappable =
        data.hasAction(SemanticsAction.tap) ||
        data.hasAction(SemanticsAction.longPress);
    // Texto selecionável responde ao toque, mas não é um controle.
    final selectableText =
        data.flagsCollection.isTextField && data.flagsCollection.isReadOnly;
    if (tappable &&
        !selectableText &&
        !node.isMergedIntoParent &&
        !node.isInvisible) {
      final rect = MatrixUtils.transformRect(transform, node.rect);
      const min = WsTouchTarget.minSize - 0.01;
      final clipped = rect.left <= 0.5 || rect.right >= screenWidth - 0.5;
      if (!clipped && (rect.width < min || rect.height < min)) {
        final name = data.identifier.isNotEmpty
            ? data.identifier
            : [data.label, data.tooltip, data.hint]
                  .firstWhere((e) => e.isNotEmpty, orElse: () => '?')
                  .replaceAll('\n', ' / ');
        found.add((label: name, size: rect.size));
      }
    }
    node.visitChildren((child) {
      visit(child, transform);
      return true;
    });
  }

  final root = tester
      .binding
      .renderViews
      .first
      .owner!
      .semanticsOwner!
      .rootSemanticsNode!;
  // A raiz aplica o `devicePixelRatio`; as medidas são em pixels lógicos.
  final scale = 1 / view.devicePixelRatio;
  visit(root, Matrix4.diagonal3Values(scale, scale, 1));
  return found;
}
