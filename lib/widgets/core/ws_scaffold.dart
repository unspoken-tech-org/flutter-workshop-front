import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

enum _WsNavDestination { home, orders, customers }

class WsScaffold extends StatelessWidget {
  /// Medidas do rail desktop no Stitch (recolhida / expandida).
  static const double collapsedSidebarWidth = 64;
  static const double expandedSidebarWidth = 224;

  final Widget child;
  final Color? backgroundColor;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  const WsScaffold({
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

  static _WsNavDestination? _destinationForRoute(String route) {
    if (route == HomePage.route) {
      return _WsNavDestination.home;
    }
    if (route == 'service_orders_list' ||
        route == 'service_order_details' ||
        route == 'new_service_order') {
      return _WsNavDestination.orders;
    }
    if (route == AllCustomersPage.route ||
        route == CustomerDetailPage.route ||
        route == CustomerRegisterPage.route ||
        route == 'duplicate_merge') {
      return _WsNavDestination.customers;
    }
    return null;
  }

  static bool _isRootRoute(String route) {
    return route == HomePage.route ||
        route == 'service_orders_list' ||
        route == AllCustomersPage.route;
  }

  static (String parent, String current)? _breadcrumbForRoute(String route) {
    if (route == 'new_service_order') {
      return ('Ordens de Serviço', 'Nova OS');
    }
    if (route == 'service_order_details') {
      return ('Ordens de Serviço', 'Detalhes da OS');
    }
    if (route == CustomerDetailPage.route) {
      return ('Clientes', 'Ficha do Cliente');
    }
    if (route == CustomerRegisterPage.route) {
      return ('Clientes', 'Novo Cliente');
    }
    if (route == 'duplicate_merge') {
      return ('Clientes', 'Unificação de Duplicados');
    }
    return null;
  }

  static bool _canPop(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return false;
    return router.routerDelegate.currentConfiguration.isNotEmpty &&
        router.canPop();
  }

  void _navigateTo(BuildContext context, _WsNavDestination destination) {
    switch (destination) {
      case _WsNavDestination.home:
        unawaited(WsNavigator.pushHome(context));
      case _WsNavDestination.orders:
        unawaited(WsNavigator.pushServiceOrdersList(context));
      case _WsNavDestination.customers:
        unawaited(WsNavigator.pushAllCustomers(context));
    }
  }

  Future<void> _handleSystemAction(BuildContext context, String action) async {
    switch (action) {
      case 'settings':
        unawaited(context.pushNamed(SettingsPage.route));
        return;
      case 'updates':
        final snackBar = SnackBarUtil();
        snackBar.showInfo('Verificando atualizações...');
        final updateService = context.read<AppDependencies>().updateService;
        final result = await updateService.checkForUpdates();
        if (!context.mounted) return;
        snackBar.hideCurrent();
        final String errorMessage;
        switch (result) {
          case UpdateCheckCompleted(info: final updateInfo?):
            if (updateInfo.hasUpdate) {
              await UpdateDialog.show(context, updateInfo, updateService);
            } else {
              snackBar.showSuccess('O aplicativo já está atualizado!');
            }
            return;
          case UpdateCheckCompleted():
            errorMessage = 'Nenhuma versão publicada encontrada.';
          case UpdateCheckDisabled():
            errorMessage = 'Verificação de atualizações não configurada.';
          case UpdateCheckFailed(reason: UpdateCheckFailureReason.rateLimited):
            errorMessage = 'Limite de verificações atingido. Tente mais tarde.';
          case UpdateCheckFailed():
            errorMessage = 'Erro ao verificar atualizações.';
        }
        snackBar.showError(errorMessage);
      case 'logs':
        final opened = await AppLogger.openLogDirectory();
        if (opened) return;
        SnackBarUtil().showError(
          'Não foi possível abrir a pasta de logs: '
          '${AppLogger.logDirectoryPath}',
        );
      case 'logout':
        await context.read<AuthService>().logout();
        if (!context.mounted) return;
        context.go(SetupPage.route);
    }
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
                      onPressed: () => Navigator.maybePop(context),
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
                      Symbols.build,
                      fill: 1,
                      color: WsColors.onPrimary,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Eletroluk WorkShop',
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.titleSm.copyWith(
                        color: WsColors.textPrimary,
                      ),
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
                  _navigateTo(context, _WsNavDestination.values[index]),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Symbols.dashboard),
                  selectedIcon: Icon(
                    Symbols.dashboard,
                    fill: 1,
                    color: WsColors.primary,
                  ),
                  label: 'Início',
                ),
                NavigationDestination(
                  icon: Icon(Symbols.assignment),
                  selectedIcon: Icon(
                    Symbols.assignment,
                    fill: 1,
                    color: WsColors.primary,
                  ),
                  label: 'Ordens',
                ),
                NavigationDestination(
                  icon: Icon(Symbols.group),
                  selectedIcon: Icon(
                    Symbols.group,
                    fill: 1,
                    color: WsColors.primary,
                  ),
                  label: 'Clientes',
                ),
              ],
            ),
          );
        }

        final drawerController = context.watch<WsDrawerController?>();
        final isExpanded = drawerController?.isExpanded ?? false;

        return Scaffold(
          backgroundColor: bg,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedContainer(
                key: const Key('wsScaffold.sidebar'),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                width: isExpanded
                    ? expandedSidebarWidth
                    : collapsedSidebarWidth,
                decoration: const BoxDecoration(
                  color: WsColors.surface,
                  border: Border(right: BorderSide(color: WsColors.border)),
                ),
                child: ClipRect(
                  child: LayoutBuilder(
                    builder: (context, sidebarConstraints) {
                      final showExpanded =
                          isExpanded && sidebarConstraints.maxWidth >= 180;

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: showExpanded
                                  ? Alignment.centerLeft
                                  : Alignment.center,
                              child: _SidebarToggle(
                                expanded: showExpanded,
                                onPressed: drawerController?.toggle,
                              ),
                            ),
                            if (showExpanded) ...[
                              const SizedBox(height: 12),
                              const _SidebarBrand(),
                            ],
                            const SizedBox(height: 20),
                            _SidebarNavItem(
                              semanticsId: 'drawer.home',
                              icon: Symbols.dashboard,
                              label: 'Início',
                              expanded: showExpanded,
                              selected:
                                  activeDestination == _WsNavDestination.home,
                              onTap: () =>
                                  _navigateTo(context, _WsNavDestination.home),
                            ),
                            const SizedBox(height: 6),
                            _SidebarNavItem(
                              semanticsId: 'drawer.orders',
                              icon: Symbols.assignment,
                              label: 'Ordens de Serviço',
                              expanded: showExpanded,
                              selected:
                                  activeDestination == _WsNavDestination.orders,
                              onTap: () => _navigateTo(
                                context,
                                _WsNavDestination.orders,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _SidebarNavItem(
                              semanticsId: 'drawer.customers',
                              icon: Symbols.group,
                              label: 'Clientes',
                              expanded: showExpanded,
                              selected:
                                  activeDestination ==
                                  _WsNavDestination.customers,
                              onTap: () => _navigateTo(
                                context,
                                _WsNavDestination.customers,
                              ),
                            ),
                            const Spacer(),
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: WsColors.border,
                            ),
                            const SizedBox(height: WsSpacing.lg),
                            _SystemAccountMenu(
                              expanded: showExpanded,
                              onSelected: (action) =>
                                  _handleSystemAction(context, action),
                            ),
                          ],
                        ),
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
                        onBack: () => Navigator.maybePop(context),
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

class _SidebarToggle extends StatelessWidget {
  final bool expanded;
  final VoidCallback? onPressed;

  const _SidebarToggle({required this.expanded, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'drawer.toggle',
      button: true,
      child: IconButton(
        tooltip: expanded ? 'Recolher menu' : 'Expandir menu',
        onPressed: onPressed,
        icon: const Icon(Symbols.menu, size: 20),
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          padding: EdgeInsets.zero,
          foregroundColor: WsColors.textSecondary,
          hoverColor: WsColors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
        ),
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: WsColors.primary,
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          child: const Icon(
            Symbols.build,
            fill: 1,
            size: 18,
            color: WsColors.onPrimary,
          ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                'Eletroluk WorkShop',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                  height: 1.1,
                ),
              ),
              Text(
                'Gestão de Oficina',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.labelMd.copyWith(
                  color: WsColors.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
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
              style: WsTextStyles.bodyMd.copyWith(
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
                style: WsTextStyles.bodyMd.copyWith(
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
  final String semanticsId;
  final IconData icon;
  final String label;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.semanticsId,
    required this.icon,
    required this.label,
    required this.expanded,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Semantics(
      identifier: semanticsId,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? WsColors.primaryTint : Colors.transparent,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: WsColors.surfaceContainerLow,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    fill: selected ? 1 : 0,
                    color: selected ? WsColors.primary : WsColors.textSecondary,
                  ),
                  if (expanded) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.bodyMd.copyWith(
                          color: selected
                              ? WsColors.primary
                              : WsColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w500
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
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
    final showUpdates = _updatesSupported(context);
    return PopupMenuButton<String>(
      tooltip: 'Sistema e Conta',
      onSelected: onSelected,
      itemBuilder: (_) => systemMenuItems(
        showUpdates: showUpdates,
        showLogs: AppLogger.canOpenLogDirectory,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                const Icon(
                  Symbols.settings,
                  size: 20,
                  color: WsColors.textSecondary,
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Sistema e Conta',
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodyMd.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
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
    final showUpdates = _updatesSupported(context);
    return PopupMenuButton<String>(
      tooltip: 'Sistema e Conta',
      icon: const Icon(Symbols.settings, color: WsColors.textSecondary),
      onSelected: onSelected,
      itemBuilder: (_) => systemMenuItems(
        showUpdates: showUpdates,
        showLogs: AppLogger.canOpenLogDirectory,
      ),
    );
  }
}

/// Atualizações só aparecem onde o [UpdateService] as suporta (não no Android).
bool _updatesSupported(BuildContext context) =>
    context.read<AppDependencies?>()?.updateService.isSupported ?? true;

/// Itens do menu "Sistema e Conta". Um divisor separa cada grupo, e o grupo do
/// meio (atualizações e logs) só entra quando tem algum item.
@visibleForTesting
List<PopupMenuEntry<String>> systemMenuItems({
  required bool showUpdates,
  required bool showLogs,
}) {
  final maintenance = <PopupMenuEntry<String>>[
    if (showUpdates)
      const PopupMenuItem(
        value: 'updates',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.system_update_outlined, size: 20),
          title: Text('Atualizações'),
        ),
      ),
    if (showLogs)
      const PopupMenuItem(
        value: 'logs',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.folder_open_outlined, size: 20),
          title: Text('Abrir pasta de logs'),
        ),
      ),
  ];
  return [
    const PopupMenuItem(
      value: 'settings',
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.settings_outlined, size: 20),
        title: Text('Configurações'),
      ),
    ),
    if (maintenance.isNotEmpty) ...[const PopupMenuDivider(), ...maintenance],
    const PopupMenuDivider(),
    const PopupMenuItem(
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
