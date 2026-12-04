import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_header_row.dart';
import 'package:flutter_workshop_front/widgets/service_order/repair_cycle_note.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';

/// Cabeçalho da OS (#1423) com separação visual clara entre OS e Aparelho Físico.
class OrderHeaderAndDeviceCard extends StatelessWidget {
  final OrderDetailsViewData data;

  /// Ciclo médio de reparo do tipo do aparelho (WORKS-12); `null` esconde o
  /// indicador.
  final OperationalAlerts? operationalAlerts;

  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final ValueChanged<StatusEnum> onSelectStatus;
  final VoidCallback onEditPhysicalDevice;
  final VoidCallback onEditAccessories;
  final ValueChanged<int> onTapOriginOrder;
  final VoidCallback onTapCustomer;
  final ValueChanged<CustomerPhones>? onTapWhatsApp;

  const OrderHeaderAndDeviceCard({
    super.key,
    required this.data,
    this.operationalAlerts,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onSelectStatus,
    required this.onEditPhysicalDevice,
    required this.onEditAccessories,
    required this.onTapOriginOrder,
    required this.onTapCustomer,
    this.onTapWhatsApp,
  });

  CustomerPhones? _mainPhone(List<CustomerPhones> phones) =>
      phones.firstWhereOrNull((p) => p.isMain) ?? phones.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final physical = data.physicalDevice;
    final isClosed = dc.isClosed;
    final isDisposed = dc.deviceStatus == StatusEnum.disposed;
    final originOrderId = data.originOrderId;
    final warrantyExpiresAt = data.warrantyExpiresAt;
    final mainPhone = _mainPhone(dc.customerPhones);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        // Linha principal da OS: Título, link de origem, ações Fase 4 e chips de status.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'OS #${dc.deviceId}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                  ),
                ),
                if (originOrderId != null)
                  Semantics(
                    identifier: 'orderDetails.originOrderLink',
                    button: true,
                    child: InkWell(
                      onTap: () => onTapOriginOrder(originOrderId),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.primaryTint,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: WsColors.primaryBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            const Icon(
                              Icons.link,
                              size: 14,
                              color: WsColors.primary,
                            ),
                            Text(
                              'Origem: OS #$originOrderId',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: WsColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                // A15: apenas "Etiqueta AP-XXXX" (Imprimir OS e WhatsApp fora da Feature 24).
                _Phase4ActionButton(
                  semanticsIdentifier: 'orderDetails.printLabel',
                  icon: Icons.qr_code_2_outlined,
                  label: 'Etiqueta ${physical.code}',
                ),
                const SizedBox(width: 4),
                Semantics(
                  identifier: 'orderDetails.urgency',
                  child: UrgencyChip(
                    hasUrgency: dc.hasUrgency,
                    disabledTooltip: isClosed
                        ? 'OS encerrada: urgência não pode ser alterada'
                        : null,
                    onTap: isClosed ? null : onToggleUrgency,
                  ),
                ),
                // A4 / Decisão 7: chip de revisão oculto quando não há OS ENTREGUE anterior.
                if (!isClosed && data.hasPreviousDeliveredOrder)
                  Semantics(
                    identifier: 'orderDetails.revision',
                    child: RevisionChip(
                      revision: dc.revision,
                      onTap: onTapRevision,
                    ),
                  ),
                if (isClosed)
                  StatusLockedPill(status: dc.deviceStatus)
                else
                  StatusSelector(
                    status: dc.deviceStatus,
                    onSelect: onSelectStatus,
                  ),
              ],
            ),
          ],
        ),

        // Metadados do cliente, acessórios e garantia da OS.
        Wrap(
          spacing: 24,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              identifier: 'orderDetails.customerLink',
              button: true,
              child: InkWell(
                onTap: onTapCustomer,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: WsColors.primary,
                      ),
                      Flexible(
                        child: Text(
                          'Cliente: ${dc.customerName.capitalizeAllWords}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                            color: WsColors.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (mainPhone != null)
              _CompactPhonesBlock(
                mainPhone: mainPhone,
                secondaryPhones: [
                  for (final phone in dc.customerPhones)
                    if (phone.id != mainPhone.id) phone,
                ],
                onTapWhatsApp: onTapWhatsApp,
              ),
            if (dc.customerPhones.isEmpty)
              const Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(Icons.phone_outlined, size: 18),
                  Flexible(child: SelectableText('Telefone: Não informado')),
                ],
              ),
            _WarrantyBadge(
              isDisposed: isDisposed,
              warrantyDays: data.warrantyDays,
              warrantyExpiresAt: warrantyExpiresAt,
              isWithinWarranty: data.isWithinWarranty,
            ),
          ],
        ),

        // D-14: observação permanente do cliente (nota interna), junto ao nome.
        if (data.customerNotes?.trim().isNotEmpty ?? false)
          Semantics(
            identifier: 'orderDetails.customerNotes',
            container: true,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: WsSpacing.md,
                vertical: WsSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: WsColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(WsRadius.sm),
                border: Border.all(color: WsColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.sm,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.sticky_note_2_outlined,
                      size: 16,
                      color: WsColors.textMuted,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: 'Observação do cliente: ',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: WsColors.textSecondary,
                            ),
                          ),
                          TextSpan(text: data.customerNotes!.trim()),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: WsColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // A16: Lista de acessórios deixados (até 3 com "Ver mais") + edição direta.
        _AccessoriesHeaderSection(
          accessories: data.accessories,
          canEdit: !isClosed,
          onEdit: onEditAccessories,
        ),

        // Card dedicado do Aparelho Físico (entidade separada da OS).
        OrderPhysicalDeviceCard(
          physicalDevice: physical,
          onEdit: onEditPhysicalDevice,
        ),
        if (operationalAlerts case final alerts?)
          RepairCycleNote.deviceType(
            semanticsIdentifier: 'orderDetails.repairCycle.deviceType',
            deviceTypeName: physical.typeName,
            average: alerts.forDeviceType(physical.typeName),
          ),
      ],
    );
  }
}

/// Telefones compactos (WORKS-20): só o principal fica visível, com a pílula
/// "+N" que expande os secundários, cada um com seu atalho de WhatsApp.
class _CompactPhonesBlock extends StatefulWidget {
  final CustomerPhones mainPhone;
  final List<CustomerPhones> secondaryPhones;
  final ValueChanged<CustomerPhones>? onTapWhatsApp;

  const _CompactPhonesBlock({
    required this.mainPhone,
    required this.secondaryPhones,
    this.onTapWhatsApp,
  });

  @override
  State<_CompactPhonesBlock> createState() => _CompactPhonesBlockState();
}

class _CompactPhonesBlockState extends State<_CompactPhonesBlock> {
  bool _expanded = false;

  VoidCallback? _tapFor(CustomerPhones phone) {
    final onTap = widget.onTapWhatsApp;
    return onTap == null ? null : () => onTap(phone);
  }

  @override
  Widget build(BuildContext context) {
    final secondary = widget.secondaryPhones;
    final hasSecondary = secondary.isNotEmpty;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.topLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              _PhoneQuickActionRow(
                phone: widget.mainPhone,
                isMain: true,
                onWhatsAppTap: _tapFor(widget.mainPhone),
              ),
              if (hasSecondary) ...[
                const _MainPhoneBadge(),
                Semantics(
                  identifier: 'orderDetails.phones.toggle',
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: WsColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: WsColors.border),
                      ),
                      child: Text(
                        '+${secondary.length} ${_expanded ? '▴' : '▾'}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_expanded)
            for (final phone in secondary)
              Padding(
                padding: const EdgeInsets.only(left: 24),
                child: _PhoneQuickActionRow(
                  phone: phone,
                  isMain: false,
                  onWhatsAppTap: _tapFor(phone),
                ),
              ),
        ],
      ),
    );
  }
}

class _MainPhoneBadge extends StatelessWidget {
  const _MainPhoneBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: const Text(
        'Principal',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: WsColors.primary,
        ),
      ),
    );
  }
}

class _PhoneQuickActionRow extends StatelessWidget {
  final CustomerPhones phone;
  final bool isMain;
  final VoidCallback? onWhatsAppTap;

  const _PhoneQuickActionRow({
    required this.phone,
    required this.isMain,
    this.onWhatsAppTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = BrFormat.phone(phone.number);
    final text = formatted.isEmpty
        ? 'Telefone: Não informado'
        : isMain
        ? 'Telefone: $formatted'
        : '${phone.alias}: $formatted';

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        const Icon(Icons.phone_outlined, size: 18),
        Flexible(child: SelectableText(text)),
        if (onWhatsAppTap != null)
          WhatsAppActionButton(
            phone: phone.number,
            phoneLabel: phone.alias,
            semanticsIdentifier: 'orderDetails.whatsapp.${phone.id}',
            onLaunched: onWhatsAppTap,
          ),
      ],
    );
  }
}

class _AccessoriesHeaderSection extends StatefulWidget {
  final List<String> accessories;
  final bool canEdit;
  final VoidCallback onEdit;

  const _AccessoriesHeaderSection({
    required this.accessories,
    required this.canEdit,
    required this.onEdit,
  });

  @override
  State<_AccessoriesHeaderSection> createState() =>
      _AccessoriesHeaderSectionState();
}

class _AccessoriesHeaderSectionState extends State<_AccessoriesHeaderSection> {
  static const int _maxCollapsed = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.accessories;
    final hasOverflow = items.length > _maxCollapsed;
    final visible = (_expanded || !hasOverflow)
        ? items
        : items.take(_maxCollapsed).toList();
    final hiddenCount = items.length - _maxCollapsed;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 17,
              color: WsColors.textSecondary,
            ),
            Text(
              'Acessórios:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
        if (items.isEmpty)
          const Text(
            'Nenhum',
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: WsColors.textMuted,
            ),
          )
        else ...[
          for (final item in visible)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: WsColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(WsRadius.pill),
                border: Border.all(color: WsColors.border),
              ),
              child: Text(
                // Exibição com inicial maiúscula; o valor salvo continua
                // exatamente como cadastrado.
                item.capitalizeFirst,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: WsColors.textPrimary,
                ),
              ),
            ),
          if (hasOverflow)
            Semantics(
              identifier: 'orderDetails.accessories.toggleMore',
              button: true,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(WsRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    _expanded ? 'Ver menos' : 'Ver mais (+$hiddenCount)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: WsColors.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
        if (widget.canEdit)
          Semantics(
            identifier: 'orderDetails.editAccessories',
            button: true,
            child: InkWell(
              onTap: widget.onEdit,
              borderRadius: BorderRadius.circular(WsRadius.pill),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: WsColors.primaryTint,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                  border: Border.all(color: WsColors.primaryBorder),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 13,
                      color: WsColors.primary,
                    ),
                    Text(
                      'Editar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: WsColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Phase4ActionButton extends StatelessWidget {
  final String semanticsIdentifier;
  final IconData icon;
  final String label;

  const _Phase4ActionButton({
    required this.semanticsIdentifier,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$label · Disponível na Fase 4',
      child: Semantics(
        identifier: semanticsIdentifier,
        child: OutlinedButton.icon(
          onPressed: null,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            visualDensity: VisualDensity.compact,
            foregroundColor: WsColors.textSecondary,
            side: const BorderSide(color: WsColors.border),
          ),
          icon: Icon(icon, size: 16),
          label: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }
}

class _WarrantyBadge extends StatelessWidget {
  final bool isDisposed;
  final int? warrantyDays;
  final DateTime? warrantyExpiresAt;
  final bool isWithinWarranty;

  const _WarrantyBadge({
    required this.isDisposed,
    required this.warrantyDays,
    required this.warrantyExpiresAt,
    required this.isWithinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    final days = warrantyDays;
    if (isDisposed || days == null || days <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: WsColors.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: WsColors.textSecondary,
            ),
            Text(
              'Sem garantia',
              style: TextStyle(fontSize: 12, color: WsColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final String text = warrantyExpiresAt == null
        ? 'Garantia: $days dias após entrega'
        : isWithinWarranty
        ? 'Garantia: $days dias · válida até ${BrFormat.date(warrantyExpiresAt!)}'
        : 'Garantia expirada em ${BrFormat.date(warrantyExpiresAt!)}';

    final Color bg = warrantyExpiresAt == null
        ? WsColors.surfaceSubtle
        : isWithinWarranty
        ? Colors.green.shade50
        : Colors.orange.shade50;
    final Color border = warrantyExpiresAt == null
        ? WsColors.border
        : isWithinWarranty
        ? Colors.green.shade200
        : Colors.orange.shade200;
    final Color fg = warrantyExpiresAt == null
        ? WsColors.textPrimary
        : isWithinWarranty
        ? Colors.green.shade800
        : Colors.orange.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(Icons.verified_user_outlined, size: 14, color: fg),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderPhysicalDeviceCard extends StatelessWidget {
  final PhysicalDeviceModel physicalDevice;
  final VoidCallback onEdit;

  const OrderPhysicalDeviceCard({
    super.key,
    required this.physicalDevice,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: WsColors.primaryTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.devices_other_outlined,
              color: WsColors.primary,
              size: 22,
            ),
          ),
          Expanded(
            child: WsHeaderRow(
              breakpoint: 480,
              leading: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      WsDeviceCodeBadge(code: physicalDevice.code),
                      Text(
                        physicalDevice.fullName.capitalizeAllWords,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: WsColors.textPrimary,
                        ),
                      ),
                      for (final color in physicalDevice.colors)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: WsColors.border),
                          ),
                          child: Text(
                            color.capitalizeFirst,
                            style: const TextStyle(
                              fontSize: 11,
                              color: WsColors.textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      _PhysicalMetaItem(
                        icon: Icons.label_outline,
                        label: 'Identificação',
                        value: physicalDevice.label,
                      ),
                      _PhysicalMetaItem(
                        icon: Icons.tag,
                        label: 'Série',
                        value: physicalDevice.serialNumber,
                      ),
                    ],
                  ),
                  if (physicalDevice.physicalNotes.isNotEmpty)
                    Text(
                      'Obs. físicas: ${physicalDevice.physicalNotes}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: WsColors.textSecondary,
                      ),
                    ),
                ],
              ),
              trailing: Semantics(
                identifier: 'orderDetails.editPhysicalDevice',
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Editar aparelho'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhysicalMetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PhysicalMetaItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 14, color: WsColors.textSecondary),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: WsColors.textSecondary),
        ),
        Flexible(
          child: Text(
            value.isEmpty ? 'Não informado' : value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
