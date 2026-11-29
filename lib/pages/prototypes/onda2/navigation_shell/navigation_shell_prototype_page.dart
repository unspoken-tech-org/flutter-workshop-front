import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:go_router/go_router.dart';

enum _NavLayoutOption { adaptive, topBar, compactRail, collapsibleWithSettings }

enum _NavDestination { home, orders, customers }

enum _BackButtonStyle { none, inPageHeader, inTopStrip }

class NavigationShellPrototypePage extends StatefulWidget {
  static const String route = 'prototypes_onda2_navigation_shell';

  const NavigationShellPrototypePage({super.key});

  @override
  State<NavigationShellPrototypePage> createState() =>
      _NavigationShellPrototypePageState();
}

class _NavigationShellPrototypePageState
    extends State<NavigationShellPrototypePage> {
  _NavLayoutOption _selectedOption = _NavLayoutOption.adaptive;
  _NavDestination _selectedDestination = _NavDestination.home;
  _BackButtonStyle _backButtonStyle = _BackButtonStyle.inPageHeader;
  bool _simulateMobile = false;
  bool _sidebarExpanded = true;

  void _showFeedback(String message) {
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

  void _selectDestination(_NavDestination destination) {
    setState(() => _selectedDestination = destination);
    final label = switch (destination) {
      _NavDestination.home => 'Início (Dashboard)',
      _NavDestination.orders => 'Ordens de Serviço',
      _NavDestination.customers => 'Clientes',
    };
    _showFeedback('Destino selecionado: $label');
  }

  void _handleSystemAction(String action) {
    switch (action) {
      case 'updates':
        _showFeedback('Verificando atualizações...');
      case 'logs':
        _showFeedback('Abrindo pasta de logs...');
      case 'prototypes':
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/prototypes/onda2');
        }
      case 'logout':
        _showFeedback('Ação: Logout');
    }
  }

  void _openSettingsDialog() {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Configurações e Sistema'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.system_update_outlined),
                  title: const Text('Atualizações'),
                  subtitle: const Text('Verificar nova versão do aplicativo'),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _handleSystemAction('updates');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: const Text('Abrir pasta de logs'),
                  subtitle: const Text('Diagnóstico local (desktop)'),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _handleSystemAction('logs');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('Protótipos Onda 2'),
                  subtitle: const Text('Voltar para o hub de protótipos'),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _handleSystemAction('prototypes');
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout, color: WsColors.danger),
                  title: const Text(
                    'Logout',
                    style: TextStyle(color: WsColors.danger),
                  ),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _handleSystemAction('logout');
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WsColors.surfaceSubtle,
      body: Column(
        children: [
          _PrototypeOptionBar(
            selectedOption: _selectedOption,
            backButtonStyle: _backButtonStyle,
            simulateMobile: _simulateMobile,
            onOptionChanged: (option) => setState(() {
              _selectedOption = option;
              if (option != _NavLayoutOption.adaptive) {
                _simulateMobile = false;
              }
            }),
            onBackButtonStyleChanged: (style) =>
                setState(() => _backButtonStyle = style),
            onSimulateMobileChanged: (value) =>
                setState(() => _simulateMobile = value),
            onBackToHub: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/prototypes/onda2');
              }
            },
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 800;
                final showMobileFrame =
                    _selectedOption == _NavLayoutOption.adaptive &&
                    (_simulateMobile || isNarrow);

                if (showMobileFrame && _simulateMobile && !isNarrow) {
                  return Center(
                    child: Container(
                      width: 412,
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: WsColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: WsColors.border, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 24,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _buildAdaptiveMobileShell(),
                    ),
                  );
                }

                return switch (_selectedOption) {
                  _NavLayoutOption.adaptive =>
                    showMobileFrame
                        ? _buildAdaptiveMobileShell()
                        : _buildSidebarShell(
                            useSettingsModal: false,
                            showNewOrderButton: false,
                          ),
                  _NavLayoutOption.topBar => _buildTopBarShell(),
                  _NavLayoutOption.compactRail => _buildCompactRailShell(),
                  _NavLayoutOption.collapsibleWithSettings =>
                    _buildSidebarShell(
                      useSettingsModal: true,
                      showNewOrderButton: true,
                    ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarShell({
    required bool useSettingsModal,
    required bool showNewOrderButton,
  }) {
    final width = _sidebarExpanded ? 248.0 : 72.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: width,
          decoration: const BoxDecoration(
            color: WsColors.surface,
            border: Border(right: BorderSide(color: WsColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: _sidebarExpanded ? 16 : 8,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: _sidebarExpanded
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.center,
                  children: [
                    if (_sidebarExpanded)
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: WsColors.primary,
                              borderRadius: BorderRadius.circular(WsRadius.md),
                            ),
                            child: const Icon(
                              Icons.build_rounded,
                              color: WsColors.onPrimary,
                              size: 18,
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
                    IconButton(
                      tooltip: _sidebarExpanded
                          ? 'Recolher menu'
                          : 'Expandir menu',
                      onPressed: () =>
                          setState(() => _sidebarExpanded = !_sidebarExpanded),
                      icon: Icon(
                        _sidebarExpanded
                            ? Icons.chevron_left_rounded
                            : Icons.menu_rounded,
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (showNewOrderButton) ...[
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: _sidebarExpanded ? 14 : 12,
                  ),
                  child: _sidebarExpanded
                      ? FilledButton.icon(
                          onPressed: () =>
                              context.push('/prototypes/onda2/new-order'),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Nova OS'),
                        )
                      : Tooltip(
                          message: 'Nova OS',
                          child: IconButton.filled(
                            onPressed: () =>
                                context.push('/prototypes/onda2/new-order'),
                            icon: const Icon(Icons.add, size: 20),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 8),
              _SidebarNavItem(
                icon: Icons.dashboard_outlined,
                selectedIcon: Icons.dashboard_rounded,
                label: 'Início',
                expanded: _sidebarExpanded,
                selected: _selectedDestination == _NavDestination.home,
                onTap: () => _selectDestination(_NavDestination.home),
              ),
              _SidebarNavItem(
                icon: Icons.assignment_outlined,
                selectedIcon: Icons.assignment_rounded,
                label: 'Ordens de Serviço',
                expanded: _sidebarExpanded,
                selected: _selectedDestination == _NavDestination.orders,
                onTap: () => _selectDestination(_NavDestination.orders),
              ),
              _SidebarNavItem(
                icon: Icons.people_outline,
                selectedIcon: Icons.people_rounded,
                label: 'Clientes',
                expanded: _sidebarExpanded,
                selected: _selectedDestination == _NavDestination.customers,
                onTap: () => _selectDestination(_NavDestination.customers),
              ),
              const Spacer(),
              const Divider(height: 1, color: WsColors.border),
              Padding(
                padding: const EdgeInsets.all(10),
                child: useSettingsModal
                    ? _SidebarNavItem(
                        icon: Icons.settings_outlined,
                        selectedIcon: Icons.settings_rounded,
                        label: 'Configurações',
                        expanded: _sidebarExpanded,
                        selected: false,
                        onTap: _openSettingsDialog,
                      )
                    : _SystemAccountMenu(
                        expanded: _sidebarExpanded,
                        onSelected: _handleSystemAction,
                      ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildDesktopBody()),
      ],
    );
  }

  Widget _buildDesktopBody() {
    final showTopStrip = _backButtonStyle == _BackButtonStyle.inTopStrip;
    final showHeaderBack = _backButtonStyle == _BackButtonStyle.inPageHeader;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTopStrip)
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              color: WsColors.surface,
              border: Border(bottom: BorderSide(color: WsColors.border)),
            ),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () =>
                      _showFeedback('Voltar pela faixa superior do Scaffold'),
                  style: TextButton.styleFrom(
                    foregroundColor: WsColors.textPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Voltar'),
                ),
                const SizedBox(width: 8),
                const Text('/', style: TextStyle(color: WsColors.textMuted)),
                const SizedBox(width: 8),
                Text(
                  'Ordens de Serviço',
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
                Text(
                  'OS-1042',
                  style: WsTextStyles.subtitle2.copyWith(
                    color: WsColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              const HomeDashboardContent(),
              if (showHeaderBack)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 24, top: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: () => _showFeedback(
                              'Voltar pelo cabeçalho da página (WsPageHeader)',
                            ),
                            borderRadius: BorderRadius.circular(WsRadius.sm),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.arrow_back,
                                    size: 15,
                                    color: WsColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Voltar para Ordens de Serviço',
                                    style: WsTextStyles.subtitle2.copyWith(
                                      fontSize: 12,
                                      color: WsColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdaptiveMobileShell() {
    return Scaffold(
      backgroundColor: WsColors.surfaceSubtle,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: WsColors.border),
        ),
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
              style: WsTextStyles.h4.copyWith(color: WsColors.textPrimary),
            ),
          ],
        ),
        actions: [
          _SystemPopupIcon(onSelected: _handleSystemAction),
          const SizedBox(width: 4),
        ],
      ),
      body: const HomeDashboardContent(),
      bottomNavigationBar: NavigationBar(
        backgroundColor: WsColors.surface,
        indicatorColor: WsColors.primaryTint,
        selectedIndex: _selectedDestination.index,
        onDestinationSelected: (index) =>
            _selectDestination(_NavDestination.values[index]),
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
            selectedIcon: Icon(Icons.people_rounded, color: WsColors.primary),
            label: 'Clientes',
          ),
        ],
      ),
    );
  }

  Widget _buildTopBarShell() {
    return Column(
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: const BoxDecoration(
            color: WsColors.surface,
            border: Border(bottom: BorderSide(color: WsColors.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: WsColors.primary,
                  borderRadius: BorderRadius.circular(WsRadius.md),
                ),
                child: const Icon(
                  Icons.build_rounded,
                  color: WsColors.onPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Eletroluk',
                style: WsTextStyles.h4.copyWith(color: WsColors.textPrimary),
              ),
              const SizedBox(width: 28),
              _TopNavTab(
                icon: Icons.dashboard_outlined,
                label: 'Início',
                selected: _selectedDestination == _NavDestination.home,
                onTap: () => _selectDestination(_NavDestination.home),
              ),
              const SizedBox(width: 8),
              _TopNavTab(
                icon: Icons.assignment_outlined,
                label: 'Ordens de Serviço',
                selected: _selectedDestination == _NavDestination.orders,
                onTap: () => _selectDestination(_NavDestination.orders),
              ),
              const SizedBox(width: 8),
              _TopNavTab(
                icon: Icons.people_outline,
                label: 'Clientes',
                selected: _selectedDestination == _NavDestination.customers,
                onTap: () => _selectDestination(_NavDestination.customers),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => context.push('/prototypes/onda2/new-order'),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nova OS'),
              ),
              const SizedBox(width: 8),
              _SystemPopupIcon(onSelected: _handleSystemAction),
            ],
          ),
        ),
        Expanded(child: _buildDesktopBody()),
      ],
    );
  }

  Widget _buildCompactRailShell() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 76,
          decoration: const BoxDecoration(
            color: WsColors.surface,
            border: Border(right: BorderSide(color: WsColors.border)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: WsColors.primary,
                  borderRadius: BorderRadius.circular(WsRadius.md),
                ),
                child: const Icon(
                  Icons.build_rounded,
                  color: WsColors.onPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(height: 14),
              Tooltip(
                message: 'Nova OS',
                child: IconButton.filled(
                  onPressed: () => context.push('/prototypes/onda2/new-order'),
                  icon: const Icon(Icons.add, size: 20),
                ),
              ),
              const SizedBox(height: 16),
              _RailItem(
                icon: Icons.dashboard_outlined,
                selectedIcon: Icons.dashboard_rounded,
                label: 'Início',
                selected: _selectedDestination == _NavDestination.home,
                onTap: () => _selectDestination(_NavDestination.home),
              ),
              _RailItem(
                icon: Icons.assignment_outlined,
                selectedIcon: Icons.assignment_rounded,
                label: 'Ordens',
                selected: _selectedDestination == _NavDestination.orders,
                onTap: () => _selectDestination(_NavDestination.orders),
              ),
              _RailItem(
                icon: Icons.people_outline,
                selectedIcon: Icons.people_rounded,
                label: 'Clientes',
                selected: _selectedDestination == _NavDestination.customers,
                onTap: () => _selectDestination(_NavDestination.customers),
              ),
              const Spacer(),
              const Divider(height: 1, color: WsColors.border),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _SystemPopupIcon(onSelected: _handleSystemAction),
              ),
            ],
          ),
        ),
        Expanded(child: _buildDesktopBody()),
      ],
    );
  }
}

class _PrototypeOptionBar extends StatelessWidget {
  final _NavLayoutOption selectedOption;
  final _BackButtonStyle backButtonStyle;
  final bool simulateMobile;
  final ValueChanged<_NavLayoutOption> onOptionChanged;
  final ValueChanged<_BackButtonStyle> onBackButtonStyleChanged;
  final ValueChanged<bool> onSimulateMobileChanged;
  final VoidCallback onBackToHub;

  const _PrototypeOptionBar({
    required this.selectedOption,
    required this.backButtonStyle,
    required this.simulateMobile,
    required this.onOptionChanged,
    required this.onBackButtonStyleChanged,
    required this.onSimulateMobileChanged,
    required this.onBackToHub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: WsColors.textPrimary,
        border: Border(bottom: BorderSide(color: WsColors.border)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            onPressed: onBackToHub,
            style: TextButton.styleFrom(foregroundColor: WsColors.onPrimary),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Protótipos'),
          ),
          const SizedBox(width: 4),
          _OptionChip(
            label: '1. Adaptativa (Sidebar + Bottom)',
            selected: selectedOption == _NavLayoutOption.adaptive,
            onTap: () => onOptionChanged(_NavLayoutOption.adaptive),
          ),
          _OptionChip(
            label: '2. Top Nav Bar',
            selected: selectedOption == _NavLayoutOption.topBar,
            onTap: () => onOptionChanged(_NavLayoutOption.topBar),
          ),
          _OptionChip(
            label: '3. Rail Compacto',
            selected: selectedOption == _NavLayoutOption.compactRail,
            onTap: () => onOptionChanged(_NavLayoutOption.compactRail),
          ),
          _OptionChip(
            label: '4. Sidebar + Configurações',
            selected:
                selectedOption == _NavLayoutOption.collapsibleWithSettings,
            onTap: () =>
                onOptionChanged(_NavLayoutOption.collapsibleWithSettings),
          ),
          if (selectedOption == _NavLayoutOption.adaptive) ...[
            const SizedBox(width: 8),
            _OptionChip(
              label: 'Voltar A: No Cabeçalho',
              selected: backButtonStyle == _BackButtonStyle.inPageHeader,
              onTap: () =>
                  onBackButtonStyleChanged(_BackButtonStyle.inPageHeader),
            ),
            _OptionChip(
              label: 'Voltar B: Faixa Superior',
              selected: backButtonStyle == _BackButtonStyle.inTopStrip,
              onTap: () =>
                  onBackButtonStyleChanged(_BackButtonStyle.inTopStrip),
            ),
            _OptionChip(
              label: 'Sem Voltar (Raiz)',
              selected: backButtonStyle == _BackButtonStyle.none,
              onTap: () => onBackButtonStyleChanged(_BackButtonStyle.none),
            ),
            const SizedBox(width: 4),
            FilterChip(
              selected: simulateMobile,
              onSelected: onSimulateMobileChanged,
              label: Text(simulateMobile ? 'Preview Mobile' : 'Simular Mobile'),
              avatar: Icon(
                simulateMobile
                    ? Icons.smartphone_rounded
                    : Icons.desktop_windows_outlined,
                size: 16,
              ),
              selectedColor: WsColors.primaryTint,
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: WsColors.primary,
      backgroundColor: const Color(0xFF1F2937),
      labelStyle: TextStyle(
        color: selected ? WsColors.onPrimary : WsColors.light,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        fontSize: 13,
      ),
      side: BorderSide(
        color: selected ? WsColors.primaryLight : const Color(0xFF374151),
      ),
      showCheckmark: false,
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

class _TopNavTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TopNavTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(WsRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? WsColors.primaryTint : Colors.transparent,
          borderRadius: BorderRadius.circular(WsRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? WsColors.primary : WsColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: WsTextStyles.subtitle2.copyWith(
                color: selected ? WsColors.primary : WsColors.textPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RailItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WsRadius.md),
        child: Container(
          width: 60,
          padding: const EdgeInsets.symmetric(vertical: 8),
          margin: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: selected ? WsColors.primaryTint : Colors.transparent,
            borderRadius: BorderRadius.circular(WsRadius.md),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 20,
                color: selected ? WsColors.primary : WsColors.textSecondary,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: WsTextStyles.h6.copyWith(
                  fontSize: 11,
                  color: selected ? WsColors.primary : WsColors.textSecondary,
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
