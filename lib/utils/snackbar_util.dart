import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';

class SnackBarUtil {
  static final SnackBarUtil _instance = SnackBarUtil._internal();
  factory SnackBarUtil() => _instance;
  SnackBarUtil._internal();

  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  GlobalKey<ScaffoldMessengerState> get scaffoldKey => _scaffoldKey;
  GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  OverlayEntry? _activeOverlayEntry;
  Timer? _overlayTimer;

  static const _animationStyle = AnimationStyle(
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
    duration: Duration(milliseconds: 600),
    reverseDuration: Duration(milliseconds: 600),
  );

  void showSuccess(String message) {
    _showSnackBar(
      message,
      backgroundColor: WsColors.success,
      textColor: WsColors.onPrimary,
    );
  }

  void showError(String message) {
    _showSnackBar(
      message,
      backgroundColor: WsColors.danger,
      textColor: WsColors.onPrimary,
    );
  }

  void showInfo(String message) {
    _showSnackBar(
      message,
      backgroundColor: WsColors.info,
      textColor: WsColors.onPrimary,
    );
  }

  void showWarning(String message) {
    _showSnackBar(
      message,
      backgroundColor: WsColors.warning,
      textColor: WsColors.onPrimary,
    );
  }

  static const double _mobileBreakpoint = 800;

  /// Altura reservada no celular para o rodapé fixo da tela ("Editar OS",
  /// "Nova OS", Cancelar/Salvar) ou a barra de navegação.
  static const double _mobileFooterClearance = 88;

  static bool _isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _mobileBreakpoint;

  /// Distância até a base da tela: no celular a mensagem fica acima do rodapé
  /// fixo, inclusive quando o teclado o empurra para cima.
  static double _bottomOffset(BuildContext context) {
    if (!_isMobile(context)) return 24;
    final media = MediaQuery.of(context);
    return _mobileFooterClearance +
        math.max(media.viewPadding.bottom, media.viewInsets.bottom);
  }

  /// Esconde a mensagem exibida agora, se houver.
  void hideCurrent() {
    _removeActiveOverlay();
    _scaffoldKey.currentState?.hideCurrentSnackBar();
  }

  void _showSnackBar(
    String message, {
    required Color backgroundColor,
    required Color textColor,
  }) {
    final overlay = _navigatorKey.currentState?.overlay;
    if (overlay != null) {
      _removeActiveOverlay();
      final entry = OverlayEntry(
        builder: (context) => Positioned(
          left: 16,
          right: 16,
          bottom: _bottomOffset(context),
          child: Center(
            child: Material(
              color: Colors.transparent,
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(message, style: TextStyle(color: textColor)),
              ),
            ),
          ),
        ),
      );
      _activeOverlayEntry = entry;
      overlay.insert(entry);
      _overlayTimer = Timer(const Duration(seconds: 3), _removeActiveOverlay);
      return;
    }

    final messengerContext = _scaffoldKey.currentContext;
    final mobile = messengerContext != null && _isMobile(messengerContext);
    final snackBar = SnackBar(
      content: Text(message, style: TextStyle(color: textColor)),
      width: mobile ? null : 300,
      margin: mobile
          ? const EdgeInsets.fromLTRB(16, 0, 16, _mobileFooterClearance)
          : null,
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 3),
    );

    _scaffoldKey.currentState?.removeCurrentSnackBar();
    _scaffoldKey.currentState?.showSnackBar(
      snackBar,
      snackBarAnimationStyle: _animationStyle,
    );
  }

  void _removeActiveOverlay() {
    _overlayTimer?.cancel();
    _overlayTimer = null;
    _activeOverlayEntry?.remove();
    _activeOverlayEntry = null;
  }
}
