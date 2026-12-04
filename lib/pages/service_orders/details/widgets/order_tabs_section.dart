import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/contacts_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/device_history_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/other_devices_tab_section.dart';

/// 3 Abas da Tela 2:
/// (1) Contatos (Timeline definitiva),
/// (2) Histórico do Aparelho (Versão B Cronológica Expandível definitiva),
/// (3) Outros Aparelhos do cliente (novo padrão visual de aparelhos físicos).
class OrderTabsSection extends StatelessWidget {
  final OrderDetailsViewData data;
  final ValueChanged<ContactFormResult> onAddContact;
  final void Function(int contactId, ContactFormResult result) onEditContact;
  final ValueChanged<int>? onMarkContactSent;
  final ValueChanged<int> onTapOrder;

  const OrderTabsSection({
    super.key,
    required this.data,
    required this.onAddContact,
    required this.onEditContact,
    this.onMarkContactSent,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;

    final tabs = [
      _TabSpec(
        id: 'orderDetails.tab.contacts',
        icon: Icons.forum_outlined,
        label: 'Contatos',
        count: dc.customerContacts.length,
      ),
      _TabSpec(
        id: 'orderDetails.tab.deviceHistory',
        icon: Icons.history,
        label: 'Histórico do Aparelho',
        count: data.deviceHistory.length,
      ),
      _TabSpec(
        id: 'orderDetails.tab.otherDevices',
        icon: Icons.devices_other_outlined,
        label: 'Outros Aparelhos',
        count: data.otherPhysicalDevices.length,
      ),
    ];

    final views = TabBarView(
      children: [
        ContactsTabSection(
          orderId: dc.deviceId,
          currentOrderStatus: dc.deviceStatus,
          customerPhones: dc.customerPhones,
          contacts: dc.customerContacts,
          isClosed: dc.isClosed,
          initialTechnicianName: dc.technicianName,
          onAddContact: onAddContact,
          onEditContact: onEditContact,
          onMarkContactSent: onMarkContactSent,
        ),
        DeviceHistoryTabSection(
          physicalDeviceCode: data.physicalDevice.code,
          history: data.deviceHistory,
          onTapOrder: onTapOrder,
        ),
        OtherDevicesTabSection(
          devices: data.otherPhysicalDevices,
          onTapOrder: onTapOrder,
        ),
      ],
    );

    return DefaultTabController(
      length: tabs.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _SegmentedTabs(tabs: tabs),
          SizedBox(
            height: 480,
            child: WsCard(padding: const EdgeInsets.all(16), child: views),
          ),
        ],
      ),
    );
  }
}

class _TabSpec {
  final String id;
  final IconData icon;
  final String label;
  final int count;

  const _TabSpec({
    required this.id,
    required this.icon,
    required this.label,
    required this.count,
  });
}

/// Escuta o [TabController] padrão e reconstrói ao trocar de aba.
class _TabIndexBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, int index, TabController ctrl)
  builder;

  const _TabIndexBuilder({required this.builder});

  @override
  Widget build(BuildContext context) {
    final ctrl = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) => builder(context, ctrl.index, ctrl),
    );
  }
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  final List<_TabSpec> tabs;

  const _SegmentedTabs({required this.tabs});

  @override
  Widget build(BuildContext context) {
    return _TabIndexBuilder(
      builder: (context, index, ctrl) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: WsColors.border.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(WsRadius.md),
        ),
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (var i = 0; i < tabs.length; i++)
              _SegmentButton(
                spec: tabs[i],
                selected: i == index,
                onTap: () => ctrl.animateTo(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final _TabSpec spec;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? WsColors.primary : WsColors.textSecondary;
    return Semantics(
      identifier: spec.id,
      selected: selected,
      button: true,
      child: Material(
        color: selected ? WsColors.surface : Colors.transparent,
        elevation: selected ? 1 : 0,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(WsRadius.sm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(spec.icon, size: 18, color: fg),
                Flexible(
                  child: Text(
                    spec.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? WsColors.textPrimary : fg,
                    ),
                  ),
                ),
                _CountBadge(
                  count: spec.count,
                  background: selected
                      ? WsColors.primaryTint
                      : WsColors.surface.withValues(alpha: 0.7),
                  foreground: fg,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
