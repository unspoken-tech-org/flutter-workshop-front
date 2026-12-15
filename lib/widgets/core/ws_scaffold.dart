import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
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

  /// Oculta a AppBar interna no mobile em telas que montam a própria barra
  /// superior fixa (ex.: modo edição focado de Detalhes da OS).
  final bool hideMobileAppBar;

  /// Título da AppBar interna do mobile no lugar do título da rota, para a
  /// tela mostrar o próprio registro (código da OS, nome do cliente) sem
  /// repetir o título no corpo. Veja [WsMobileAppBarTitle].
  final Widget? mobileTitle;

  /// Ações à direita da AppBar interna do mobile.
  final List<Widget>? mobileActions;

  const WsScaffold({
    super.key,
    required this.child,
    this.backgroundColor,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.hideMobileAppBar = false,
    this.mobileTitle,
    this.mobileActions,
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

  static String _mobileTitleForRoute(String route) {
    if (route == SettingsPage.route || route == 'settings') {
      return 'Configurações';
    }
    return _breadcrumbForRoute(route)?.$2 ?? 'Eletroluk WorkShop';
  }

  static bool _canPop(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return false;
    return router.routerDelegate.currentConfiguration.isNotEmpty &&
        router.canPop();
  }

  static String _routeNameForDestination(_WsNavDestination destination) {
    return switch (destination) {
      _WsNavDestination.home => HomePage.route,
      _WsNavDestination.orders => 'service_orders_list',
      _WsNavDestination.customers => AllCustomersPage.route,
    };
  }

  void _navigateTo(
    BuildContext context,
    _WsNavDestination destination,
    String currentRoute,
  ) {
    final targetRoute = _routeNameForDestination(destination);
    if (currentRoute == targetRoute) return;
    context.goNamed(targetRoute);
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

  Future<void> _openMoreSheet(BuildContext context) async {
    final showUpdates = _updatesSupported(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: WsColors.surface,
      barrierColor: WsColors.textPrimary.withValues(alpha: 0.4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => _MobileMoreSheet(
        showUpdates: showUpdates,
        onSettings: () {
          Navigator.of(sheetContext).pop();
          unawaited(_handleSystemAction(context, 'settings'));
        },
        onUpdates: () {
          Navigator.of(sheetContext).pop();
          unawaited(_handleSystemAction(context, 'updates'));
        },
        onLogout: () {
          Navigator.of(sheetContext).pop();
          unawaited(_handleSystemAction(context, 'logout'));
        },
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
          if (_isRootRoute(currentRoute)) {
            return Scaffold(
              backgroundColor: bg,
              body: SafeArea(top: true, bottom: false, child: child),
              floatingActionButton: floatingActionButton,
              floatingActionButtonLocation: floatingActionButtonLocation,
              bottomNavigationBar: _MobileBottomNav(
                activeDestination: activeDestination,
                onDestinationSelected: (index) {
                  if (index == _WsNavDestination.values.length) {
                    unawaited(_openMoreSheet(context));
                    return;
                  }
                  _navigateTo(
                    context,
                    _WsNavDestination.values[index],
                    currentRoute,
                  );
                },
              ),
            );
          }

          final showBack = _canPop(context);
          return Scaffold(
            backgroundColor: bg,
            appBar: hideMobileAppBar
                ? null
                : _MobileInternalAppBar(
                    title:
                        mobileTitle ??
                        WsMobileAppBarTitle(_mobileTitleForRoute(currentRoute)),
                    actions: mobileActions,
                    showBack: showBack,
                    onBack: () => Navigator.maybePop(context),
                  ),
            body: child,
            floatingActionButton: floatingActionButton,
            floatingActionButtonLocation: floatingActionButtonLocation,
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
                              onTap: () => _navigateTo(
                                context,
                                _WsNavDestination.home,
                                currentRoute,
                              ),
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
                                currentRoute,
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
                                currentRoute,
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
          mouseCursor: SystemMouseCursors.click,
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

class _MobileBottomNav extends StatelessWidget {
  final _WsNavDestination? activeDestination;
  final ValueChanged<int> onDestinationSelected;

  const _MobileBottomNav({
    required this.activeDestination,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        id: 'drawer.home',
        icon: Symbols.dashboard,
        label: 'Início',
        selected: activeDestination == _WsNavDestination.home,
      ),
      (
        id: 'drawer.orders',
        icon: Symbols.assignment,
        label: 'Ordens',
        selected: activeDestination == _WsNavDestination.orders,
      ),
      (
        id: 'drawer.customers',
        icon: Symbols.group,
        label: 'Clientes',
        selected: activeDestination == _WsNavDestination.customers,
      ),
      (
        id: 'drawer.more',
        icon: Symbols.more_horiz,
        label: 'Mais',
        selected: false,
      ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _MobileNavItem(
                    semanticsId: items[i].id,
                    icon: items[i].icon,
                    label: items[i].label,
                    selected: items[i].selected,
                    onTap: () => onDestinationSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNavItem extends StatelessWidget {
  final String semanticsId;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MobileNavItem({
    required this.semanticsId,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? WsColors.primary : WsColors.textSecondary;
    return Semantics(
      identifier: semanticsId,
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          hoverColor: WsColors.surfaceHover,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? WsColors.primaryTint : Colors.transparent,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  fill: selected ? 1 : 0,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.labelMd.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Texto do título da AppBar interna do mobile.
class WsMobileAppBarTitle extends StatelessWidget {
  final String text;

  /// Código (ex.: `OS-0006`) em fonte mono.
  final bool mono;

  final int maxLines;

  const WsMobileAppBarTitle(
    this.text, {
    super.key,
    this.mono = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final style = WsTextStyles.headlineMd.copyWith(
      color: WsColors.textPrimary,
      // Duas linhas cabem na barra de 56px mesmo com a fonte em 125%.
      height: maxLines > 1 ? 1.15 : null,
    );
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: mono
          ? style.copyWith(
              fontFamily: WsFonts.mono,
              fontWeight: FontWeight.w700,
            )
          : style,
    );
  }
}

class _MobileInternalAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;
  final bool showBack;
  final VoidCallback onBack;

  const _MobileInternalAppBar({
    required this.title,
    this.actions,
    required this.showBack,
    required this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(57);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: WsColors.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      toolbarHeight: 56,
      titleSpacing: 0,
      leading: showBack
          ? Semantics(
              identifier: 'navigation.back',
              button: true,
              child: IconButton(
                tooltip: 'Voltar',
                onPressed: onBack,
                icon: const Icon(
                  Symbols.arrow_back,
                  size: 22,
                  color: WsColors.textSecondary,
                ),
              ),
            )
          : null,
      title: title,
      actions: actions,
      actionsPadding: const EdgeInsetsDirectional.only(end: 8),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: WsColors.border),
      ),
    );
  }
}

class _MobileMoreSheet extends StatelessWidget {
  final bool showUpdates;
  final VoidCallback onSettings;
  final VoidCallback onUpdates;
  final VoidCallback onLogout;

  const _MobileMoreSheet({
    required this.showUpdates,
    required this.onSettings,
    required this.onUpdates,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: WsSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: WsColors.borderStrong,
                      borderRadius: BorderRadius.circular(WsRadius.pill),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: WsSpacing.lg,
                  vertical: WsSpacing.md,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: WsColors.border)),
                ),
                child: Row(
                  spacing: WsSpacing.md,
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
                ),
              ),
              _MobileMoreSheetItem(
                semanticsId: 'more.settings',
                icon: Symbols.settings,
                label: 'Configurações',
                onTap: onSettings,
              ),
              if (showUpdates)
                _MobileMoreSheetItem(
                  semanticsId: 'more.updates',
                  icon: Symbols.system_update,
                  label: 'Atualizações',
                  onTap: onUpdates,
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: WsSpacing.xs),
                child: Divider(height: 1, color: WsColors.border),
              ),
              _MobileMoreSheetItem(
                semanticsId: 'more.logout',
                icon: Symbols.logout,
                label: 'Sair',
                danger: true,
                onTap: onLogout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileMoreSheetItem extends StatelessWidget {
  final String semanticsId;
  final IconData icon;
  final String label;
  final bool danger;
  final VoidCallback onTap;

  const _MobileMoreSheetItem({
    required this.semanticsId,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = danger ? WsColors.danger : WsColors.textPrimary;
    return Semantics(
      identifier: semanticsId,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          hoverColor: danger ? WsColors.dangerTint : WsColors.surfaceHover,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WsSpacing.lg),
              child: Row(
                spacing: 14,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: danger ? WsColors.danger : WsColors.textSecondary,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodyMd.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
