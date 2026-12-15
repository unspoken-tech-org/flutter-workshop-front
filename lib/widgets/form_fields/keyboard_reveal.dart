import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';

/// Altura do teclado virtual. Lê a view, e não o `MediaQuery`: o `Scaffold`
/// zera `viewInsets` para o próprio corpo, onde os campos vivem.
double _keyboardInsetOf(BuildContext context) {
  final view = View.of(context);
  return view.viewInsets.bottom / view.devicePixelRatio;
}

/// Altura disponível para o painel de opções de um combobox, abaixo do campo.
///
/// Com o teclado virtual aberto, o painel vai até o teclado. Sem ele, para em
/// [_kMaxPanelHeight].
double comboboxPanelMaxHeight(
  BuildContext context,
  OverlayChildLayoutInfo layoutInfo,
) {
  final keyboardInset = _keyboardInsetOf(context);
  final overlayBottom =
      layoutInfo.overlaySize.height -
      math.max(keyboardInset, MediaQuery.viewInsetsOf(context).bottom) -
      MediaQuery.paddingOf(context).bottom;
  final overlayBottomInField = MatrixUtils.transformPoint(
    layoutInfo.childPaintTransform.clone()..invert(),
    Offset(0, overlayBottom),
  ).dy;
  final spaceBelow = overlayBottomInField - layoutInfo.childSize.height;
  final maxHeight = keyboardInset > 0
      ? spaceBelow - WsSpacing.sm
      : math.min(spaceBelow, _kMaxPanelHeight);
  return math.max(maxHeight, 0.0);
}

const double _kMaxPanelHeight = 200;
const Duration _kRevealDuration = Duration(milliseconds: 250);
const Duration _kReleaseDuration = Duration(milliseconds: 200);
const int _kMaxRevealAttempts = 60;

/// `SingleChildScrollView` que leva ao topo o campo de texto em foco enquanto o
/// teclado virtual está aberto. Vale para qualquer campo editável dentro dele;
/// sem teclado virtual (desktop), só rola.
///
/// Se o campo está perto do fim e não há conteúdo para rolar, reserva um espaço
/// temporário no fim, desfeito quando o campo perde o foco ou o teclado fecha.
class KeyboardRevealScrollView extends StatefulWidget {
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  const KeyboardRevealScrollView({
    super.key,
    this.controller,
    this.padding,
    required this.child,
  });

  @override
  State<KeyboardRevealScrollView> createState() =>
      _KeyboardRevealScrollViewState();
}

class _KeyboardRevealScrollViewState extends State<KeyboardRevealScrollView>
    with WidgetsBindingObserver {
  final GlobalKey _spacerKey = GlobalKey();

  /// Campo que ocupa o topo agora; `null` quando nenhum.
  BuildContext? _field;
  double _space = 0;

  /// O campo chegou ao topo ou o usuário assumiu a rolagem: não rolar mais.
  bool _settled = false;
  int _attempts = 0;

  ScrollPosition get _position =>
      Scrollable.of(_spacerKey.currentContext!).position;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_sync);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_sync);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => _sync();

  void _sync() {
    if (!mounted) return;
    final field = _keyboardInsetOf(context) > 0 ? _focusedField() : null;
    field == null ? _release() : _reveal(field);
  }

  /// Campo editável em foco dentro desta rolagem, com o rótulo quando houver um
  /// [KeyboardRevealTarget]. Campo só de leitura não conta: não abre o teclado.
  BuildContext? _focusedField() {
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused == null || !focused.mounted) return null;
    BuildContext? field;
    var isInside = false;
    focused.visitAncestorElements((element) {
      final widget = element.widget;
      if (field == null) {
        if (widget is EditableText) {
          if (widget.readOnly) return false;
          field = element;
        }
      } else if (widget is TextField || widget is KeyboardRevealTarget) {
        field = element;
      }
      if (widget is! KeyboardRevealScrollView) return true;
      isInside = identical(element, context);
      return false;
    });
    return isInside ? field : null;
  }

  void _reveal(BuildContext field) {
    if (identical(_field, field)) {
      // Só a altura do teclado mudou.
      _afterLayout(field, _trimSpace);
      return;
    }
    _field = field;
    _settled = false;
    _attempts = 0;
    // Sobra de propósito: a altura final só é conhecida com o campo no topo.
    setState(() => _space = MediaQuery.sizeOf(context).height);
    _afterLayout(field, _scrollToField);
  }

  void _release() {
    if (_field == null) return;
    _field = null;
    setState(() => _space = 0);
  }

  void _afterLayout(BuildContext field, VoidCallback action) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted && field.mounted && identical(_field, field)) action();
      })
      ..ensureVisualUpdate();
  }

  /// Rolagem que deixa o campo no topo, sem limitar ao fim do conteúdo.
  double _offsetOf(BuildContext field, ScrollPosition position) {
    final offset = RenderAbstractViewport.of(
      _spacerKey.currentContext!.findRenderObject(),
    ).getOffsetToReveal(field.findRenderObject()!, 0).offset;
    return math.max(offset - WsSpacing.xs, position.minScrollExtent);
  }

  void _scrollToField() {
    if (_settled) return;
    final field = _field!;
    final position = _position;
    final fieldHeight = (field.findRenderObject()! as RenderBox).size.height;
    if (fieldHeight > position.viewportDimension) {
      // Campo mais alto que a área visível: no topo, o cursor poderia ficar
      // atrás do teclado. O próprio `EditableText` rola até o cursor.
      _settled = true;
      setState(() => _space = 0);
      return;
    }
    final target = math.min(
      _offsetOf(field, position),
      position.maxScrollExtent,
    );
    // O `EditableText` também rola para mostrar o cursor enquanto o teclado
    // sobe e interrompe esta animação: tentar de novo até o campo chegar.
    if ((position.pixels - target).abs() <= 1 ||
        _attempts >= _kMaxRevealAttempts) {
      _settle();
      return;
    }
    _attempts++;
    unawaited(
      position
          .animateTo(target, duration: _kRevealDuration, curve: Curves.easeOut)
          .whenComplete(() {
            if (mounted && field.mounted && identical(_field, field)) {
              _afterLayout(field, _scrollToField);
            }
          }),
    );
  }

  void _settle() {
    _settled = true;
    _trimSpace();
  }

  /// Reduz a reserva ao mínimo que mantém o campo no topo.
  void _trimSpace() {
    if (!_settled) return;
    final field = _field!;
    final position = _position;
    final spacer = _spacerKey.currentContext!.findRenderObject()! as RenderBox;
    final needed =
        _offsetOf(field, position) -
        (position.maxScrollExtent - spacer.size.height);
    final space = needed.clamp(0.0, _space);
    if (space < _space) setState(() => _space = space);
  }

  bool _handleScrollStart(ScrollStartNotification notification) {
    if (notification.depth == 0 &&
        notification.dragDetails != null &&
        _field != null) {
      _settled = true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollStartNotification>(
      onNotification: _handleScrollStart,
      child: SingleChildScrollView(
        controller: widget.controller,
        padding: widget.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.child,
            AnimatedContainer(
              key: _spacerKey,
              duration: _space == 0 ? _kReleaseDuration : Duration.zero,
              curve: Curves.easeOut,
              height: _space,
            ),
          ],
        ),
      ),
    );
  }
}

/// Marca o que sobe ao topo junto com o campo de texto em foco dentro de um
/// [KeyboardRevealScrollView], como o rótulo acima dele. Sem esta marca, sobe só
/// o campo.
class KeyboardRevealTarget extends StatelessWidget {
  final Widget child;

  const KeyboardRevealTarget({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}
