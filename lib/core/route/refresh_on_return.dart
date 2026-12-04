import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';

/// Recarrega os dados da tela quando o usuário volta de outra rota.
///
/// A tela implementa [refreshOnReturn] chamando o mesmo carregamento usado no
/// `initState`; o mixin assina a rota atual no [wsRouteObserver] registrado no
/// `GoRouter`. Fechar diálogos, bottom sheets e menus não dispara a recarga.
mixin RefreshOnReturn<T extends StatefulWidget> on State<T>
    implements RouteAware {
  ModalRoute<void>? _route;

  /// Recarrega os dados da tela mantendo o conteúdo atual visível.
  Future<void> refreshOnReturn();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (route == null || identical(route, _route)) return;
    if (_route != null) wsRouteObserver.unsubscribe(this);
    _route = route;
    wsRouteObserver.subscribe(this, route);
  }

  @override
  void didPopNext() {
    if (wsRouteObserver.lastPoppedWasPopup) return;
    unawaited(refreshOnReturn());
  }

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}

  @override
  void dispose() {
    if (_route != null) wsRouteObserver.unsubscribe(this);
    _route = null;
    super.dispose();
  }
}
