import 'package:flutter/material.dart';

/// Observador de rotas único do app, registrado no `GoRouter` de
/// `app_route.dart`.
///
/// As telas assinam a própria rota por meio do mixin `RefreshOnReturn`; o
/// observador também distingue a volta de outra tela da volta de um diálogo,
/// para que abrir e fechar modais não dispare recargas.
class WsRouteObserver extends RouteObserver<ModalRoute<void>> {
  bool _lastPoppedWasPopup = false;

  /// `true` quando a última rota fechada foi um diálogo/bottom sheet
  /// (`PopupRoute`) e não outra tela.
  bool get lastPoppedWasPopup => _lastPoppedWasPopup;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _lastPoppedWasPopup = route is PopupRoute;
    super.didPop(route, previousRoute);
  }
}

/// Instância compartilhada pelo app e pelos testes.
final wsRouteObserver = WsRouteObserver();
