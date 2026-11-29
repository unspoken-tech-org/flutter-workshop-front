import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/cards_catalog_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

enum _Onda2Destination { home, orders, customers }

class Onda2PrototypeScaffold extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  const Onda2PrototypeScaffold({
    super.key,
    required this.child,
    this.backgroundColor,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
  });

  static String _currentRouteName(BuildContext context) {
    try {
      return GoRouterState.of(context).name ?? '';
    } on GoError {
      return '';
    }
  }

  static _Onda2Destination? _destinationForRoute(String route) {
    if (route == HomeDashboardPrototypePage.route) {
      return _Onda2Destination.home;
    }
    if (route == ServiceOrdersListPrototypePage.route ||
        route == ServiceOrderDetailsPrototypePage.route ||
        route == NewServiceOrderPrototypePage.route) {
      return _Onda2Destination.orders;
    }
    if (route == CustomersListPrototypePage.route ||
        route == CustomerDevicesPrototypePage.route ||
        route == DuplicateMergePrototypePage.route) {
      return _Onda2Destination.customers;
    }
    return null;
  }

  static bool _isRootRoute(String route) {
    return route == HomeDashboardPrototypePage.route ||
        route == ServiceOrdersListPrototypePage.route ||
        route == CustomersListPrototypePage.route ||
        route == Onda2PrototypesHubPage.route;
  }

  static (String parent, String current)? _breadcrumbForRoute(String route) {
    if (route == NewServiceOrderPrototypePage.route) {
      return ('Ordens de Serviço', 'Nova OS');
    }
    if (route == ServiceOrderDetailsPrototypePage.route) {
      return ('Ordens de Serviço', 'Detalhes da OS');
    }
    if (route == CustomerDevicesPrototypePage.route) {
      return ('Clientes', 'Ficha do Cliente');
    }
    if (route == DuplicateMergePrototypePage.route) {
      return ('Clientes', 'Unificação de Duplicados');
    }
    if (route == CardsCatalogPrototypePage.route) {
      return ('Protótipos Onda 2', 'Catálogo de Cards');
    }
    return null;
  }

  static bool _canPop(BuildContext context) {
    try {
      final router = GoRouter.of(context);
      return router.routerDelegate.currentConfiguration.isNotEmpty &&
          router.canPop();
    } on GoError {
      return false;
    }
  }

  void _navigateTo(BuildContext context, _Onda2Destination destination) {
    switch (destination) {
      case _Onda2Destination.home:
        WsNavigator.pushOnda2HomeDashboard(context);
      case _Onda2Destination.orders:
        WsNavigator.pushOnda2OrdersList(context);
      case _Onda2Destination.customers:
        WsNavigator.pushOnda2CustomersList(context);
    }
  }

  void _handleSystemAction(BuildContext context, String action) {
    switch (action) {
      case 'prototypes':
        WsNavigator.pushOnda2PrototypesHub(context);
      case 'updates':
        _showFeedback(context, 'Verificando atualizações...');
      case 'logs':
        _showFeedback(context, 'Abrindo pasta de logs...');
      case 'logout':
        _showFeedback(context, 'Ação: Logout');
    }
  }

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = _currentRouteName(context);
    final activeDestination = _destinationForRoute(currentRoute);
    final bg = backgroundColor ?? WsColors.surfaceSubtle;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;

        if (isMobile) {
          final showBack = !_isRootRoute(currentRoute) && _canPop(context);

          return Scaffold(
            backgroundColor: bg,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: WsColors.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: WsColors.border),
              ),
              leading: showBack
                  ? IconButton(
                      tooltip: 'Voltar',
                      icon: const Icon(
                        Icons.arrow_back,
                        color: WsColors.textPrimary,
                      ),
                      onPressed: () => GoRouter.of(context).pop(),
                    )
                  : null,
              title: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: WsColors.primary,
                      borderRadius: BorderRadius.circular(WsRadius.sm),
                    ),
                    child: const Icon(
                      Icons.build_rounded,
                      color: WsColors.onPrimary,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Eletroluk',
                    style: WsTextStyles.h4.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ],
              ),
              actions: [
                _SystemPopupIcon(
                  onSelected: (action) => _handleSystemAction(context, action),
                ),
                const SizedBox(width: 4),
              ],
            ),
            body: child,
            floatingActionButton: floatingActionButton,
            floatingActionButtonLocation: floatingActionButtonLocation,
            bottomNavigationBar: NavigationBar(
              backgroundColor: WsColors.surface,
              indicatorColor: WsColors.primaryTint,
              selectedIndex: activeDestination?.index ?? 0,
              onDestinationSelected: (index) =>
                  _navigateTo(context, _Onda2Destination.values[index]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: WsColors.primary,
                  ),
                  label: 'Início',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(
                    Icons.assignment_rounded,
                    color: WsColors.primary,
                  ),
                  label: 'Ordens',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(
                    Icons.people_rounded,
                    color: WsColors.primary,
                  ),
                  label: 'Clientes',
                ),
              ],
            ),
          );
        }

        final drawerController = context.watch<WsDrawerController?>();
        final isExpanded = drawerController?.isExpanded ?? true;
        final sidebarWidth = isExpanded ? 248.0 : 72.0;

        return Scaffold(
          backgroundColor: bg,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                width: sidebarWidth,
                decoration: const BoxDecoration(
                  color: WsColors.surface,
                  border: Border(right: BorderSide(color: WsColors.border)),
                ),
                child: ClipRect(
                  child: LayoutBuilder(
                    builder: (context, sidebarConstraints) {
                      final showExpanded =
                          isExpanded && sidebarConstraints.maxWidth >= 180;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: showExpanded ? 16 : 8,
                              vertical: 16,
                            ),
                            child: Row(
                              mainAxisAlignment: showExpanded
                                  ? MainAxisAlignment.spaceBetween
                                  : MainAxisAlignment.center,
                              children: [
                                if (showExpanded)
                                  Flexible(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: WsColors.primary,
                                            borderRadius: BorderRadius.circular(
                                              WsRadius.md,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.build_rounded,
                                            color: WsColors.onPrimary,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Text(
                                            'Eletroluk',
                                            overflow: TextOverflow.ellipsis,
                                            style: WsTextStyles.h4.copyWith(
                                              color: WsColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (drawerController != null)
                                  Semantics(
                                    identifier: 'drawer.toggle',
                                    child: IconButton(
                                      tooltip: isExpanded
                                          ? 'Recolher menu'
                                          : 'Expandir menu',
                                      onPressed: drawerController.toggle,
                                      icon: Icon(
                                        isExpanded
                                            ? Icons.chevron_left_rounded
                                            : Icons.menu_rounded,
                                        color: WsColors.textSecondary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _SidebarNavItem(
                            icon: Icons.dashboard_outlined,
                            selectedIcon: Icons.dashboard_rounded,
                            label: 'Início',
                            expanded: showExpanded,
                            selected:
                                activeDestination == _Onda2Destination.home,
                            onTap: () =>
                                _navigateTo(context, _Onda2Destination.home),
                          ),
                          _SidebarNavItem(
                            icon: Icons.assignment_outlined,
                            selectedIcon: Icons.assignment_rounded,
                            label: 'Ordens de Serviço',
                            expanded: showExpanded,
                            selected:
                                activeDestination == _Onda2Destination.orders,
                            onTap: () =>
                                _navigateTo(context, _Onda2Destination.orders),
                          ),
                          _SidebarNavItem(
                            icon: Icons.people_outline,
                            selectedIcon: Icons.people_rounded,
                            label: 'Clientes',
                            expanded: showExpanded,
                            selected:
                                activeDestination ==
                                _Onda2Destination.customers,
                            onTap: () => _navigateTo(
                              context,
                              _Onda2Destination.customers,
                            ),
                          ),
                          const Spacer(),
                          const Divider(height: 1, color: WsColors.border),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: _SystemAccountMenu(
                              expanded: showExpanded,
                              onSelected: (action) =>
                                  _handleSystemAction(context, action),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isRootRoute(currentRoute) && _canPop(context))
                      _DesktopBackStrip(
                        breadcrumb: _breadcrumbForRoute(currentRoute),
                        onBack: () => GoRouter.of(context).pop(),
                      ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: floatingActionButtonLocation,
        );
      },
    );
  }
}

class _DesktopBackStrip extends StatelessWidget {
  final (String parent, String current)? breadcrumb;
  final VoidCallback onBack;

  const _DesktopBackStrip({required this.breadcrumb, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(bottom: BorderSide(color: WsColors.border)),
      ),
      child: Row(
        children: [
          Semantics(
            identifier: 'navigation.back',
            button: true,
            child: TextButton.icon(
              onPressed: onBack,
              style: TextButton.styleFrom(
                foregroundColor: WsColors.textPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Voltar'),
            ),
          ),
          if (breadcrumb case (final parent, final current)) ...[
            const SizedBox(width: 8),
            const Text('/', style: TextStyle(color: WsColors.textMuted)),
            const SizedBox(width: 8),
            Text(
              parent,
              style: WsTextStyles.subtitle2.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: WsColors.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                current,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.subtitle2.copyWith(
                  color: WsColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.expanded,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(WsRadius.md),
      child: Container(
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 0),
        decoration: BoxDecoration(
          color: selected ? WsColors.primaryTint : Colors.transparent,
          borderRadius: BorderRadius.circular(WsRadius.md),
        ),
        child: Row(
          mainAxisAlignment: expanded
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            Icon(
              selected ? selectedIcon : icon,
              size: 20,
              color: selected ? WsColors.primary : WsColors.textSecondary,
            ),
            if (expanded) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.subtitle2.copyWith(
                    color: selected ? WsColors.primary : WsColors.textPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (!expanded) {
      return Tooltip(message: label, child: content);
    }
    return content;
  }
}

class _SystemAccountMenu extends StatelessWidget {
  final bool expanded;
  final ValueChanged<String> onSelected;

  const _SystemAccountMenu({required this.expanded, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Sistema e Conta',
      onSelected: onSelected,
      itemBuilder: (_) => _buildSystemMenuItems(),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? 10 : 0,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(WsRadius.md),
          color: WsColors.surfaceSubtle,
        ),
        child: Row(
          mainAxisAlignment: expanded
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              radius: 15,
              backgroundColor: WsColors.primaryTint,
              child: Icon(
                Icons.person_outline,
                size: 18,
                color: WsColors.primary,
              ),
            ),
            if (expanded) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Oficina',
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.h6.copyWith(
                        color: WsColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Sistema e conta',
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.subtitle2.copyWith(
                        fontSize: 11,
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.more_vert,
                size: 18,
                color: WsColors.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SystemPopupIcon extends StatelessWidget {
  final ValueChanged<String> onSelected;

  const _SystemPopupIcon({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Sistema e Conta',
      icon: const Icon(Icons.settings_outlined, color: WsColors.textSecondary),
      onSelected: onSelected,
      itemBuilder: (_) => _buildSystemMenuItems(),
    );
  }
}

List<PopupMenuEntry<String>> _buildSystemMenuItems() {
  return const [
    PopupMenuItem(
      value: 'prototypes',
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.science_outlined, size: 20),
        title: Text('Protótipos Onda 2'),
      ),
    ),
    PopupMenuDivider(),
    PopupMenuItem(
      value: 'updates',
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.system_update_outlined, size: 20),
        title: Text('Atualizações'),
      ),
    ),
    PopupMenuItem(
      value: 'logs',
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.folder_open_outlined, size: 20),
        title: Text('Abrir pasta de logs'),
      ),
    ),
    PopupMenuDivider(),
    PopupMenuItem(
      value: 'logout',
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.logout, size: 20, color: WsColors.danger),
        title: Text('Logout', style: TextStyle(color: WsColors.danger)),
      ),
    ),
  ];
}
