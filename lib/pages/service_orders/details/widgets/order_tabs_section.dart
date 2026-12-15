import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/contacts_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/device_history_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/other_devices_tab_section.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:material_symbols_icons/symbols.dart';

/// 3 Abas da Tela 2, com a aba inicial em Contatos:
/// (1) Contatos (timeline definitiva),
/// (2) Histórico do Aparelho (card padrão de OS expandível),
/// (3) Outros Aparelhos do cliente.
class OrderTabsSection extends StatefulWidget {
  final OrderDetailsViewData data;
  final ValueChanged<ContactFormResult> onAddContact;
  final void Function(int contactId, ContactFormResult result) onEditContact;
  final ValueChanged<int>? onMarkContactSent;
  final ValueChanged<int> onTapOrder;

  /// Layout compacto do mobile: abas em uma única linha, com nomes curtos
  /// (rolagem horizontal se não couberem), e painel com menos recuo.
  final bool compact;

  const OrderTabsSection({
    super.key,
    required this.data,
    required this.onAddContact,
    required this.onEditContact,
    this.onMarkContactSent,
    required this.onTapOrder,
    this.compact = false,
  });

  @override
  State<OrderTabsSection> createState() => OrderTabsSectionState();
}

class OrderTabsSectionState extends State<OrderTabsSection> {
  int _selectedIndex = 0;

  /// Abre a aba Contatos (aviso de falha no topo do mobile).
  void showContacts() => setState(() => _selectedIndex = 0);

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final dc = data.deviceCustomer;

    final tabs = [
      _TabSpec(
        id: 'orderDetails.tab.contacts',
        icon: Symbols.chat,
        label: 'Contatos',
        count: dc.customerContacts.length,
      ),
      _TabSpec(
        id: 'orderDetails.tab.deviceHistory',
        icon: Symbols.history,
        label: 'Histórico do Aparelho',
        shortLabel: 'Histórico',
        count: data.deviceHistory.length,
      ),
      _TabSpec(
        id: 'orderDetails.tab.otherDevices',
        icon: Symbols.devices_other,
        label: 'Outros Aparelhos',
        shortLabel: 'Outros',
        count: data.otherPhysicalDevices.length,
      ),
    ];

    final Widget panel = switch (_selectedIndex) {
      0 => ContactsTabSection(
        orderId: dc.deviceId,
        currentOrderStatus: dc.deviceStatus,
        customerPhones: dc.customerPhones,
        contacts: dc.customerContacts,
        isClosed: dc.isClosed,
        initialTechnicianName: dc.technicianName,
        onAddContact: widget.onAddContact,
        onEditContact: widget.onEditContact,
        onMarkContactSent: widget.onMarkContactSent,
        compact: widget.compact,
      ),
      1 => DeviceHistoryTabSection(
        physicalDeviceCode: data.physicalDevice.code,
        history: data.deviceHistory,
        onTapOrder: widget.onTapOrder,
        compact: widget.compact,
      ),
      _ => OtherDevicesTabSection(
        devices: data.otherPhysicalDevices,
        onTapOrder: widget.onTapOrder,
      ),
    };

    final buttons = [
      for (var i = 0; i < tabs.length; i++)
        _SegmentButton(
          spec: tabs[i],
          selected: i == _selectedIndex,
          compact: widget.compact,
          onTap: () => setState(() => _selectedIndex = i),
        ),
    ];
    final tabBar = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: widget.compact
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(spacing: 2, children: buttons),
            )
          : Wrap(spacing: 6, runSpacing: 4, children: buttons),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (widget.compact)
          tabBar
        else
          Align(alignment: Alignment.centerLeft, child: tabBar),
        WsCard(padding: EdgeInsets.all(widget.compact ? 16 : 20), child: panel),
      ],
    );
  }
}

class _TabSpec {
  final String id;
  final IconData icon;
  final String label;
  final String? shortLabel;
  final int count;

  const _TabSpec({
    required this.id,
    required this.icon,
    required this.label,
    this.shortLabel,
    required this.count,
  });
}

class _CountBadge extends StatelessWidget {
  final int count;
  final Color background;
  final Color foreground;

  const _CountBadge({
    required this.count,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.xs),
      ),
      child: Text(
        '$count',
        style: WsTextStyles.labelMd.copyWith(
          fontFamily: WsFonts.mono,
          color: foreground,
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final _TabSpec spec;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.spec,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? WsColors.primary : WsColors.textMuted;
    return Semantics(
      identifier: spec.id,
      selected: selected,
      button: true,
      label: compact ? '${spec.label}, ${spec.count}' : null,
      excludeSemantics: compact,
      onTap: compact ? onTap : null,
      child: WsTouchTarget(
        child: Material(
          color: selected ? WsColors.primaryTint : Colors.transparent,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            hoverColor: WsColors.surfaceSubtle,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 14,
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: compact ? 4 : 8,
                children: [
                  Icon(spec.icon, size: 18, color: fg),
                  Flexible(
                    child: Text(
                      compact ? spec.shortLabel ?? spec.label : spec.label,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ),
                  _CountBadge(
                    count: spec.count,
                    background: selected
                        ? WsColors.surface
                        : WsColors.surfaceSubtle,
                    foreground: fg,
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
