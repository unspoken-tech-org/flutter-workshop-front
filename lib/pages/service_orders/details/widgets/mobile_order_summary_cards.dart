import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_menu_style.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Aviso no topo do mobile quando um WhatsApp automático falhou: leva ao
/// contato, onde ficam "Enviar pelo WhatsApp" e "Marcar como enviado".
class MobileFailedNotificationBanner extends StatelessWidget {
  final VoidCallback onTap;

  const MobileFailedNotificationBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'orderDetails.failedNotification',
      button: true,
      child: Material(
        color: WsColors.dangerTint,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: const BorderSide(color: WsColors.dangerBorder),
        ),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                spacing: 10,
                children: [
                  const Icon(Symbols.error, size: 19, color: WsColors.danger),
                  Expanded(
                    child: Text(
                      'O aviso ao cliente não foi enviado',
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: WsColors.danger,
                      ),
                    ),
                  ),
                  Text(
                    'Ver',
                    style: WsTextStyles.labelMd.copyWith(
                      color: WsColors.danger,
                    ),
                  ),
                  const Icon(
                    Symbols.arrow_downward,
                    size: 16,
                    color: WsColors.danger,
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

/// Aparelho e marcações ativas da OS. As ações menos usadas (urgência,
/// revisão e editar aparelho) ficam no menu ⋮.
class MobileOrderDeviceCard extends StatelessWidget {
  final OrderDetailsViewData data;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final VoidCallback onEditPhysicalDevice;
  final ValueChanged<int> onTapOriginOrder;

  const MobileOrderDeviceCard({
    super.key,
    required this.data,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onEditPhysicalDevice,
    required this.onTapOriginOrder,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final originOrderId = data.originOrderId;

    return WsCard(
      // O botão ⋮ já traz a folga do próprio alvo de toque.
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OrderDeviceIdentity(
                    physicalDevice: data.physicalDevice,
                  ),
                ),
              ),
              _OrderActionsMenu(
                data: data,
                onToggleUrgency: onToggleUrgency,
                onTapRevision: onTapRevision,
                onEditPhysicalDevice: onEditPhysicalDevice,
              ),
            ],
          ),
          if (dc.hasUrgency || dc.revision || originOrderId != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, right: 12),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (dc.hasUrgency) const WsFlagBadge.urgent(),
                  if (dc.revision) const WsFlagBadge.revision(),
                  if (originOrderId != null)
                    OrderOriginChip(
                      originOrderId: originOrderId,
                      onTap: () => onTapOriginOrder(originOrderId),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Problema relatado e diagnóstico técnico, só leitura.
class MobileOrderDiagnosisCard extends StatelessWidget {
  final OrderDetailsViewData data;

  const MobileOrderDiagnosisCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    return OrderSectionCard(
      icon: Symbols.description,
      title: 'Diagnóstico',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          OrderReadValue(label: 'Problema relatado', value: dc.problem),
          OrderReadValue(
            label: 'Diagnóstico / Orçamento técnico',
            value: dc.budget ?? '',
            emptyText: 'Ainda sem diagnóstico',
          ),
        ],
      ),
    );
  }
}

class _OrderActionsMenu extends StatelessWidget {
  final OrderDetailsViewData data;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final VoidCallback onEditPhysicalDevice;

  const _OrderActionsMenu({
    required this.data,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onEditPhysicalDevice,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final isClosed = dc.isClosed;
    final hasRevisionAction =
        dc.revision || (!isClosed && data.hasPreviousDeliveredOrder);
    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: wsMenuStyle(minWidth: 240, maxWidth: 320),
      builder: (context, controller, _) => Semantics(
        identifier: 'orderDetails.moreActions',
        expanded: controller.isOpen,
        child: IconButton(
          tooltip: 'Mais ações',
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          style: IconButton.styleFrom(
            foregroundColor: WsColors.textSecondary,
            minimumSize: const Size.square(48),
          ),
          icon: const Icon(Symbols.more_vert, size: 22),
        ),
      ),
      menuChildren: [
        _MenuAction(
          identifier: 'orderDetails.urgency',
          icon: dc.hasUrgency
              ? Symbols.hourglass_disabled
              : Symbols.hourglass_top,
          label: dc.hasUrgency
              ? 'Marcar como não urgente'
              : 'Marcar como urgente',
          onPressed: isClosed ? null : onToggleUrgency,
        ),
        if (hasRevisionAction)
          _MenuAction(
            identifier: 'orderDetails.revision',
            icon: Symbols.swap_horiz,
            label: dc.revision
                ? 'Reclassificar revisão'
                : 'Marcar como revisão',
            onPressed: isClosed ? null : onTapRevision,
          ),
        _MenuAction(
          identifier: 'orderDetails.editPhysicalDevice',
          icon: Symbols.edit,
          label: 'Editar aparelho',
          onPressed: onEditPhysicalDevice,
        ),
      ],
    );
  }
}

class _MenuAction extends StatelessWidget {
  final String identifier;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _MenuAction({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      child: MenuItemButton(
        onPressed: onPressed,
        style: MenuItemButton.styleFrom(
          foregroundColor: WsColors.textPrimary,
          iconColor: WsColors.textSecondary,
          disabledForegroundColor: WsColors.textMuted,
          disabledIconColor: WsColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
        ),
        leadingIcon: Icon(icon, size: 18),
        child: Text(label),
      ),
    );
  }
}

/// Cliente: nome (abre a ficha), telefones com WhatsApp e observação.
class MobileOrderCustomerCard extends StatelessWidget {
  final OrderDetailsViewData data;
  final VoidCallback onTapCustomer;
  final ValueChanged<CustomerPhones> onTapWhatsApp;

  const MobileOrderCustomerCard({
    super.key,
    required this.data,
    required this.onTapCustomer,
    required this.onTapWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final phones = dc.customerPhones;
    final main = phones.firstWhereOrNull((p) => p.isMain) ?? phones.firstOrNull;
    final notes = (data.customerNotes ?? '').trim();

    return WsCard(
      // Os alvos de 44px das linhas já trazem a folga vertical.
      padding: EdgeInsets.fromLTRB(16, 4, 16, notes.isEmpty ? 4 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderCustomerLink(
            customerName: dc.customerName,
            onTap: onTapCustomer,
          ),
          if (main != null)
            OrderPhonesBlock(
              mainPhone: main,
              secondaryPhones: [
                for (final phone in phones)
                  if (phone.id != main.id) phone,
              ],
              onTapWhatsApp: onTapWhatsApp,
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Telefone: Não informado',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ),
          if (notes.isNotEmpty) OrderCustomerObservation(notes: notes),
        ],
      ),
    );
  }
}
