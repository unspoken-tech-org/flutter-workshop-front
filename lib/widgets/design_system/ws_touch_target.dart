import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Alvo de toque mínimo no celular (`< 800px`): 44×44 (WCAG 2.5.5 / iOS HIG).
///
/// Mantém o desenho compacto do [child] centralizado e reserva em volta a área
/// que falta; um toque nessa margem vai para o centro do [child]. No desktop
/// não muda nada.
///
/// Fica **dentro** do `Semantics(identifier: ...)` do controle, para que o nó
/// de acessibilidade também tenha a área ampliada:
///
/// ```dart
/// Semantics(
///   identifier: '<page>.<element>',
///   button: true,
///   child: WsTouchTarget(child: Material(child: InkWell(...))),
/// )
/// ```
///
/// Botões do Material (`TextButton`, `OutlinedButton`...) criam o próprio nó
/// de semântica: neles use [WsTouchTargetButtonStyle.touchSafe] no estilo.
class WsTouchTarget extends StatelessWidget {
  static const double minSize = 44;
  static const double mobileBreakpoint = 800;

  final Widget child;

  /// Posição do [child] na área reservada.
  final AlignmentGeometry alignment;

  const WsTouchTarget({
    super.key,
    this.alignment = Alignment.center,
    required this.child,
  });

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileBreakpoint;

  @override
  Widget build(BuildContext context) {
    return _TouchTarget(
      minSize: isMobile(context) ? const Size.square(minSize) : Size.zero,
      alignment: alignment.resolve(Directionality.of(context)),
      child: child,
    );
  }
}

extension WsTouchTargetButtonStyle on ButtonStyle {
  /// No celular, amplia a área de toque do botão para 48px sem mudar o
  /// tamanho desenhado; no desktop devolve o próprio estilo.
  ButtonStyle touchSafe(BuildContext context) {
    if (!WsTouchTarget.isMobile(context)) return this;
    return copyWith(
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
  }
}

class _TouchTarget extends SingleChildRenderObjectWidget {
  final Size minSize;
  final Alignment alignment;

  const _TouchTarget({
    required this.minSize,
    required this.alignment,
    required super.child,
  });

  @override
  _RenderTouchTarget createRenderObject(BuildContext context) =>
      _RenderTouchTarget(minSize, alignment);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTouchTarget renderObject,
  ) {
    renderObject
      ..minSize = minSize
      ..alignment = alignment;
  }
}

class _RenderTouchTarget extends RenderShiftedBox {
  Size _minSize;
  Alignment _alignment;

  _RenderTouchTarget(this._minSize, this._alignment) : super(null);

  set minSize(Size value) {
    if (_minSize == value) return;
    _minSize = value;
    markNeedsLayout();
  }

  set alignment(Alignment value) {
    if (_alignment == value) return;
    _alignment = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(super.computeMinIntrinsicWidth(height), _minSize.width);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(super.computeMaxIntrinsicWidth(height), _minSize.width);

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(super.computeMinIntrinsicHeight(width), _minSize.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(super.computeMaxIntrinsicHeight(width), _minSize.height);

  Size _sizeFor(BoxConstraints constraints, Size childSize) =>
      constraints.constrain(
        Size(
          math.max(childSize.width, _minSize.width),
          math.max(childSize.height, _minSize.height),
        ),
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _sizeFor(constraints, child?.getDryLayout(constraints) ?? Size.zero);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final child = this.child;
    if (child == null) return null;
    final result = child.getDryBaseline(constraints, baseline);
    if (result == null) return null;
    final childSize = child.getDryLayout(constraints);
    final size = _sizeFor(constraints, childSize);
    return result + _alignment.alongOffset(size - childSize as Offset).dy;
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(_minSize);
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = _sizeFor(constraints, child.size);
    (child.parentData! as BoxParentData).offset = _alignment.alongOffset(
      size - child.size as Offset,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final child = this.child;
    if (child == null || !size.contains(position)) return false;
    final center = child.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, position) => child.hitTest(result, position: center),
    );
  }
}
