import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_status_selector.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Cabeçalho da OS com resumo, contato, garantia, acessórios e o aparelho
/// físico vinculado, no padrão do DS "Bancada".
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
    final mainPhone = _mainPhone(dc.customerPhones);
    final secondaryPhones = [
      for (final phone in dc.customerPhones)
        if (phone.id != mainPhone?.id) phone,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final left = _OrderHeading(
              data: data,
              isClosed: isClosed,
              mainPhone: mainPhone,
              secondaryPhones: secondaryPhones,
              onToggleUrgency: onToggleUrgency,
              onTapRevision: onTapRevision,
              onTapOriginOrder: onTapOriginOrder,
              onTapCustomer: onTapCustomer,
              onTapWhatsApp: onTapWhatsApp,
            );
            final status = isClosed
                ? OrderStatusLockedPill(status: dc.deviceStatus)
                : OrderStatusSelector(
                    status: dc.deviceStatus,
                    onSelect: onSelectStatus,
                  );
            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [left, status],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(child: left),
                status,
              ],
            );
          },
        ),
        _WarrantyAndAccessoriesRow(
          data: data,
          canEditAccessories: !isClosed,
          onEditAccessories: onEditAccessories,
        ),
        OrderPhysicalDeviceCard(
          physicalDevice: physical,
          operationalAlerts: operationalAlerts,
          onEdit: onEditPhysicalDevice,
        ),
      ],
    );
  }
}

/// Resumo compacto da OS no layout mobile (< 800px): código, status, selos,
/// origem, cliente com telefones/observação e aparelho com ciclo médio.
class OrderMobileSummaryHeader extends StatelessWidget {
  final OrderDetailsViewData data;
  final OperationalAlerts? operationalAlerts;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final VoidCallback onEditPhysicalDevice;
  final ValueChanged<int> onTapOriginOrder;
  final VoidCallback onTapCustomer;
  final ValueChanged<CustomerPhones>? onTapWhatsApp;

  const OrderMobileSummaryHeader({
    super.key,
    required this.data,
    this.operationalAlerts,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onEditPhysicalDevice,
    required this.onTapOriginOrder,
    required this.onTapCustomer,
    this.onTapWhatsApp,
  });

  CustomerPhones? _mainPhone(List<CustomerPhones> phones) =>
      phones.firstWhereOrNull((p) => p.isMain) ?? phones.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final isClosed = dc.isClosed;
    final mainPhone = _mainPhone(dc.customerPhones);
    final secondaryPhones = [
      for (final phone in dc.customerPhones)
        if (phone.id != mainPhone?.id) phone,
    ];
    final originOrderId = data.originOrderId;
    final hasRevisionAction =
        dc.revision || (!isClosed && data.hasPreviousDeliveredOrder);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // Os alvos de 44px já trazem a folga entre as linhas.
      spacing: 4,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            _UrgencyToggle(
              hasUrgency: dc.hasUrgency,
              disabled: isClosed,
              onTap: onToggleUrgency,
            ),
            if (dc.revision)
              Opacity(
                opacity: isClosed ? 0.5 : 1,
                child: const WsFlagBadge.revision(),
              ),
            if (originOrderId != null)
              _OriginOrderChip(
                originOrderId: originOrderId,
                onTap: () => onTapOriginOrder(originOrderId),
              ),
            if (hasRevisionAction)
              Opacity(
                opacity: isClosed ? 0.5 : 1,
                child: _ReclassifyRevisionButton(
                  isRevision: dc.revision,
                  disabled: isClosed,
                  onTap: onTapRevision,
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CustomerLink(customerName: dc.customerName, onTap: onTapCustomer),
            if (mainPhone != null)
              _PhonesBlock(
                mainPhone: mainPhone,
                secondaryPhones: secondaryPhones,
                onTapWhatsApp: onTapWhatsApp,
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(Symbols.call, size: 15, color: WsColors.textMuted),
                  Flexible(
                    child: Text(
                      'Telefone: Não informado',
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            if (data.customerNotes?.trim().isNotEmpty ?? false)
              _CustomerObservation(notes: data.customerNotes!.trim()),
          ],
        ),
        const SizedBox(height: 4),
        OrderPhysicalDeviceCard(
          physicalDevice: data.physicalDevice,
          operationalAlerts: operationalAlerts,
          onEdit: onEditPhysicalDevice,
        ),
      ],
    );
  }
}

/// Garantia e acessórios (com edição) empilhados, usados em "Mais detalhes
/// da OS" no layout mobile.
class OrderWarrantyAndAccessoriesSection extends StatelessWidget {
  final OrderDetailsViewData data;
  final bool canEditAccessories;
  final VoidCallback onEditAccessories;

  const OrderWarrantyAndAccessoriesSection({
    super.key,
    required this.data,
    required this.canEditAccessories,
    required this.onEditAccessories,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        _WarrantyBadge(
          isDisposed: dc.deviceStatus == StatusEnum.disposed,
          warrantyDays: data.warrantyDays,
          warrantyExpiresAt: data.warrantyExpiresAt,
          isWithinWarranty: data.isWithinWarranty,
        ),
        _AccessoriesHeaderSection(
          accessories: data.accessories,
          canEdit: canEditAccessories,
          onEdit: onEditAccessories,
        ),
      ],
    );
  }
}

class _OrderHeading extends StatelessWidget {
  final OrderDetailsViewData data;
  final bool isClosed;
  final CustomerPhones? mainPhone;
  final List<CustomerPhones> secondaryPhones;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final ValueChanged<int> onTapOriginOrder;
  final VoidCallback onTapCustomer;
  final ValueChanged<CustomerPhones>? onTapWhatsApp;

  const _OrderHeading({
    required this.data,
    required this.isClosed,
    required this.mainPhone,
    required this.secondaryPhones,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onTapOriginOrder,
    required this.onTapCustomer,
    required this.onTapWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final originOrderId = data.originOrderId;
    final hasRevisionAction =
        dc.revision || (!isClosed && data.hasPreviousDeliveredOrder);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              orderCodeLabel(dc.deviceId),
              style: WsTextStyles.displaySm.copyWith(
                fontFamily: WsFonts.mono,
                color: WsColors.textPrimary,
              ),
            ),
            if (originOrderId != null)
              _OriginOrderChip(
                originOrderId: originOrderId,
                onTap: () => onTapOriginOrder(originOrderId),
              ),
            _UrgencyToggle(
              hasUrgency: dc.hasUrgency,
              disabled: isClosed,
              onTap: onToggleUrgency,
            ),
            if (hasRevisionAction)
              Opacity(
                opacity: isClosed ? 0.5 : 1,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (dc.revision) const WsFlagBadge.revision(),
                    _ReclassifyRevisionButton(
                      isRevision: dc.revision,
                      disabled: isClosed,
                      onTap: onTapRevision,
                    ),
                  ],
                ),
              ),
          ],
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            _CustomerLink(customerName: dc.customerName, onTap: onTapCustomer),
            if (mainPhone != null) ...[
              Text(
                '•',
                style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
              ),
              _PhonesBlock(
                mainPhone: mainPhone!,
                secondaryPhones: secondaryPhones,
                onTapWhatsApp: onTapWhatsApp,
              ),
            ] else
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(Symbols.call, size: 15, color: WsColors.textMuted),
                  Text(
                    'Telefone: Não informado',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (data.customerNotes?.trim().isNotEmpty ?? false)
          _CustomerObservation(notes: data.customerNotes!.trim()),
      ],
    );
  }
}

class _OriginOrderChip extends StatelessWidget {
  final int originOrderId;
  final VoidCallback onTap;

  const _OriginOrderChip({required this.originOrderId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'orderDetails.originOrderLink',
      button: true,
      child: WsTouchTarget(
        child: Material(
          color: WsColors.violetTint.withValues(alpha: 0.6),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: WsColors.violetBorder),
          ),
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            hoverColor: WsColors.violetTint,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Flexible(
                    child: Text(
                      'Origem: ${orderCodeLabel(originOrderId)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.labelMd.copyWith(
                        fontFamily: WsFonts.mono,
                        color: WsColors.violet,
                      ),
                    ),
                  ),
                  const Icon(
                    Symbols.open_in_new,
                    size: 13,
                    color: WsColors.violet,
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

class _UrgencyToggle extends StatelessWidget {
  final bool hasUrgency;
  final bool disabled;
  final VoidCallback onTap;

  const _UrgencyToggle({
    required this.hasUrgency,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badge = hasUrgency
        ? const WsFlagBadge.urgent()
        : Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: WsColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: WsColors.borderStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const Icon(
                  Symbols.hourglass_disabled,
                  size: 14,
                  color: WsColors.textMuted,
                ),
                Text(
                  'Não urgente',
                  style: WsTextStyles.labelMd.copyWith(
                    color: WsColors.textMuted,
                  ),
                ),
              ],
            ),
          );
    final content = Semantics(
      identifier: 'orderDetails.urgency',
      button: true,
      enabled: !disabled,
      child: WsTouchTarget(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            mouseCursor: disabled
                ? MouseCursor.defer
                : SystemMouseCursors.click,
            onTap: disabled ? null : onTap,
            borderRadius: BorderRadius.circular(6),
            child: badge,
          ),
        ),
      ),
    );
    return Tooltip(
      message: disabled
          ? 'OS encerrada: urgência não pode ser alterada'
          : hasUrgency
          ? 'Marcar como não urgente'
          : 'Marcar como urgente',
      child: Opacity(opacity: disabled ? 0.5 : 1, child: content),
    );
  }
}

class _ReclassifyRevisionButton extends StatelessWidget {
  final bool isRevision;
  final bool disabled;
  final VoidCallback onTap;

  const _ReclassifyRevisionButton({
    required this.isRevision,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = isRevision ? 'Reclassificar revisão' : 'Marcar como revisão';
    return Tooltip(
      message: disabled ? 'OS encerrada: revisão não pode ser alterada' : label,
      child: Semantics(
        identifier: 'orderDetails.revision',
        button: true,
        enabled: !disabled,
        child: WsTouchTarget(
          child: Material(
            color: WsColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: const BorderSide(color: WsColors.border),
            ),
            child: InkWell(
              mouseCursor: disabled
                  ? MouseCursor.defer
                  : SystemMouseCursors.click,
              onTap: disabled ? null : onTap,
              hoverColor: WsColors.surfaceSubtle,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Icon(
                      Symbols.swap_horiz,
                      size: 14,
                      color: WsColors.textSecondary,
                    ),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.labelMd.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerLink extends StatelessWidget {
  final String customerName;
  final VoidCallback onTap;

  const _CustomerLink({required this.customerName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'orderDetails.customerLink',
      button: true,
      child: WsTouchTarget(
        alignment: AlignmentDirectional.centerStart,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            borderRadius: BorderRadius.circular(WsRadius.xs),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(Symbols.person, size: 16, color: WsColors.primary),
                  Flexible(
                    child: Text(
                      'Cliente: ${customerName.capitalizeAllWords}',
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: WsColors.primary,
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

class _CustomerObservation extends StatelessWidget {
  final String notes;

  const _CustomerObservation({required this.notes});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'orderDetails.customerNotes',
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Symbols.sticky_note_2,
                size: 16,
                color: WsColors.textMuted,
              ),
            ),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Observação do cliente: '),
                    TextSpan(
                      text: notes,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: WsColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Telefones do cliente: o principal fica visível com o atalho de WhatsApp e a
/// pílula "+N" abre um menu flutuante com os secundários, cada um com seu
/// próprio atalho.
class _PhonesBlock extends StatefulWidget {
  final CustomerPhones mainPhone;
  final List<CustomerPhones> secondaryPhones;
  final ValueChanged<CustomerPhones>? onTapWhatsApp;

  const _PhonesBlock({
    required this.mainPhone,
    required this.secondaryPhones,
    this.onTapWhatsApp,
  });

  @override
  State<_PhonesBlock> createState() => _PhonesBlockState();
}

class _PhonesBlockState extends State<_PhonesBlock> {
  final _menuController = MenuController();

  VoidCallback? _tapFor(CustomerPhones phone) {
    final onTap = widget.onTapWhatsApp;
    return onTap == null ? null : () => onTap(phone);
  }

  VoidCallback? _tapSecondaryFor(CustomerPhones phone) {
    final onTap = widget.onTapWhatsApp;
    if (onTap == null) return null;
    return () {
      if (_menuController.isOpen) _menuController.close();
      onTap(phone);
    };
  }

  @override
  Widget build(BuildContext context) {
    final secondary = widget.secondaryPhones;
    final hasSecondary = secondary.isNotEmpty;
    final main = widget.mainPhone;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        const Icon(Symbols.call, size: 15, color: WsColors.textMuted),
        SelectableText(
          BrFormat.phone(main.number).isEmpty
              ? 'Não informado'
              : BrFormat.phone(main.number),
          style: WsTextStyles.bodySm.copyWith(
            fontFamily: WsFonts.mono,
            fontWeight: FontWeight.w500,
            color: WsColors.textPrimary,
          ),
        ),
        if (_tapFor(main) != null)
          WhatsAppActionButton(
            phone: main.number,
            phoneLabel: main.alias,
            semanticsIdentifier: 'orderDetails.whatsapp.${main.id}',
            onLaunched: _tapFor(main),
          ),
        const _MainPhoneBadge(),
        if (hasSecondary)
          MenuAnchor(
            controller: _menuController,
            alignmentOffset: const Offset(0, 6),
            style: _phonesMenuStyle(),
            builder: (context, controller, _) => Semantics(
              identifier: 'orderDetails.phones.toggle',
              button: true,
              expanded: controller.isOpen,
              child: WsTouchTarget(
                child: Material(
                  color: WsColors.surfaceSubtle,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: WsColors.border),
                  ),
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: () => controller.isOpen
                        ? controller.close()
                        : controller.open(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            '+${secondary.length}',
                            style: WsTextStyles.labelMd.copyWith(
                              color: WsColors.textSecondary,
                            ),
                          ),
                          Icon(
                            controller.isOpen
                                ? Symbols.expand_less
                                : Symbols.expand_more,
                            size: 14,
                            color: WsColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            menuChildren: [
              SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                      child: Text(
                        'TELEFONES SECUNDÁRIOS',
                        style: WsTextStyles.labelMd.copyWith(
                          color: WsColors.textMuted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    for (final phone in secondary)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: _SecondaryPhoneRow(
                          phone: phone,
                          onWhatsAppTap: _tapSecondaryFor(phone),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

MenuStyle _phonesMenuStyle() => MenuStyle(
  backgroundColor: const WidgetStatePropertyAll(WsColors.surface),
  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
  elevation: const WidgetStatePropertyAll(8),
  shadowColor: WidgetStatePropertyAll(
    WsColors.textPrimary.withValues(alpha: 0.16),
  ),
  padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
  minimumSize: const WidgetStatePropertyAll(Size(260, 0)),
  maximumSize: const WidgetStatePropertyAll(Size(340, double.infinity)),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
      side: BorderSide(color: WsColors.border),
    ),
  ),
);

class _SecondaryPhoneRow extends StatelessWidget {
  final CustomerPhones phone;
  final VoidCallback? onWhatsAppTap;

  const _SecondaryPhoneRow({required this.phone, this.onWhatsAppTap});

  Future<void> _copyPhone() async {
    final formatted = BrFormat.phone(phone.number);
    final value = formatted.isEmpty ? phone.number : formatted;
    await Clipboard.setData(ClipboardData(text: value));
    SnackBarUtil().showSuccess('Telefone copiado');
  }

  @override
  Widget build(BuildContext context) {
    final formatted = BrFormat.phone(phone.number);
    final label = phone.alias.trim().isEmpty
        ? 'telefone secundário'
        : phone.alias.trim();
    return Row(
      spacing: 6,
      children: [
        Expanded(
          child: Text(
            '${phone.alias}: $formatted',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
          ),
        ),
        Semantics(
          identifier: 'orderDetails.phone.copy.${phone.id}',
          button: true,
          label: 'Copiar $label',
          child: Tooltip(
            message: 'Copiar $label',
            child: IconButton(
              onPressed: _copyPhone,
              mouseCursor: SystemMouseCursors.click,
              icon: const Icon(Symbols.content_copy, size: 14),
              style: IconButton.styleFrom(
                fixedSize: const Size(24, 24),
                minimumSize: const Size(24, 24),
                maximumSize: const Size(24, 24),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                enabledMouseCursor: SystemMouseCursors.click,
                foregroundColor: WsColors.textSecondary,
                backgroundColor: WsColors.surface,
                side: const BorderSide(color: WsColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.xs),
                ),
              ).touchSafe(context),
            ),
          ),
        ),
        if (onWhatsAppTap != null)
          WhatsAppActionButton(
            phone: phone.number,
            phoneLabel: phone.alias,
            semanticsIdentifier: 'orderDetails.whatsapp.${phone.id}',
            desktopButtonSize: const Size(24, 24),
            desktopIconSize: 18,
            onLaunched: onWhatsAppTap,
          ),
      ],
    );
  }
}

class _MainPhoneBadge extends StatelessWidget {
  const _MainPhoneBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: WsColors.successTint,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Text(
        'Principal',
        style: WsTextStyles.labelMd.copyWith(color: WsColors.success),
      ),
    );
  }
}

class _WarrantyAndAccessoriesRow extends StatelessWidget {
  final OrderDetailsViewData data;
  final bool canEditAccessories;
  final VoidCallback onEditAccessories;

  const _WarrantyAndAccessoriesRow({
    required this.data,
    required this.canEditAccessories,
    required this.onEditAccessories,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final warranty = _WarrantyBadge(
      isDisposed: dc.deviceStatus == StatusEnum.disposed,
      warrantyDays: data.warrantyDays,
      warrantyExpiresAt: data.warrantyExpiresAt,
      isWithinWarranty: data.isWithinWarranty,
    );
    final accessories = _AccessoriesHeaderSection(
      accessories: data.accessories,
      canEdit: canEditAccessories,
      onEdit: onEditAccessories,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [warranty, accessories],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 12,
          children: [
            warranty,
            Expanded(child: accessories),
          ],
        );
      },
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
    final expiresAt = warrantyExpiresAt;
    final String text;
    Color background;
    Color border;
    Color foreground;
    if (isDisposed || days == null || days <= 0) {
      text = 'Sem garantia';
      background = WsColors.surfaceSubtle;
      border = WsColors.border;
      foreground = WsColors.textSecondary;
    } else if (expiresAt == null) {
      text = 'Garantia: $days dias após entrega';
      background = WsColors.surfaceSubtle;
      border = WsColors.border;
      foreground = WsColors.textPrimary;
    } else if (isWithinWarranty) {
      text = 'Garantia: $days dias · válida até ${BrFormat.date(expiresAt)}';
      background = WsColors.successTint;
      border = WsColors.success.withValues(alpha: 0.2);
      foreground = WsColors.success;
    } else {
      text = 'Garantia expirada em ${BrFormat.date(expiresAt)}';
      background = WsColors.warningTint;
      border = WsColors.warning.withValues(alpha: 0.25);
      foreground = WsColors.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(
            Symbols.verified_user,
            size: 14,
            color: foreground == WsColors.textPrimary
                ? WsColors.textMuted
                : foreground,
          ),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
            ),
          ),
        ],
      ),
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
      spacing: 6,
      runSpacing: 6,
      children: [
        Text(
          'Acessórios:',
          style: WsTextStyles.fieldLabel.copyWith(
            color: WsColors.textSecondary,
          ),
        ),
        if (items.isEmpty)
          Text(
            'Nenhum',
            style: WsTextStyles.caption.copyWith(
              fontStyle: FontStyle.italic,
              color: WsColors.textMuted,
            ),
          )
        else ...[
          for (final item in visible)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: WsColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(WsRadius.pill),
                border: Border.all(color: WsColors.border),
              ),
              child: Text(
                // Exibição com inicial maiúscula; o valor salvo continua
                // exatamente como cadastrado.
                item.capitalizeFirst,
                style: WsTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.w500,
                  color: WsColors.textPrimary,
                ),
              ),
            ),
          if (hasOverflow)
            Semantics(
              identifier: 'orderDetails.accessories.toggleMore',
              button: true,
              child: WsTouchTarget(
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: () => setState(() => _expanded = !_expanded),
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    child: Text(
                      _expanded ? 'Ver menos' : 'Ver mais (+$hiddenCount)',
                      style: WsTextStyles.labelMd.copyWith(
                        fontWeight: FontWeight.w500,
                        color: WsColors.primary,
                      ),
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
            child: WsTouchTarget(
              child: Material(
                color: WsColors.primaryTint,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                  side: BorderSide(
                    color: WsColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  onTap: widget.onEdit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        const Icon(
                          Symbols.edit,
                          size: 12,
                          color: WsColors.primary,
                        ),
                        Text(
                          'Editar',
                          style: WsTextStyles.labelMd.copyWith(
                            fontWeight: FontWeight.w500,
                            color: WsColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Card do aparelho físico na OS: código, nome/cores, identificação, série,
/// observações físicas, edição e o ciclo médio do tipo do aparelho.
class OrderPhysicalDeviceCard extends StatelessWidget {
  final PhysicalDeviceModel physicalDevice;
  final OperationalAlerts? operationalAlerts;
  final VoidCallback onEdit;

  const OrderPhysicalDeviceCard({
    super.key,
    required this.physicalDevice,
    this.operationalAlerts,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final alerts = operationalAlerts;
    final average = alerts?.forDeviceType(physicalDevice.typeName);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final leading = _DeviceIdentity(physicalDevice: physicalDevice);
              final editButton = Semantics(
                identifier: 'orderDetails.editPhysicalDevice',
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: WsColors.textPrimary,
                    backgroundColor: WsColors.surface,
                    side: const BorderSide(color: WsColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ).touchSafe(context),
                  icon: const Icon(
                    Symbols.edit,
                    size: 16,
                    color: WsColors.primary,
                  ),
                  label: const Text('Editar aparelho'),
                ),
              );
              if (constraints.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [leading, editButton],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 12,
                children: [
                  Expanded(child: leading),
                  editButton,
                ],
              );
            },
          ),
          if (alerts != null) ...[
            const Divider(height: 1, thickness: 1, color: WsColors.border),
            _DeviceCycleNote(
              deviceTypeName: physicalDevice.typeName,
              average: average,
            ),
          ],
        ],
      ),
    );
  }
}

class _DeviceIdentity extends StatelessWidget {
  final PhysicalDeviceModel physicalDevice;

  const _DeviceIdentity({required this.physicalDevice});

  IconData get _typeIcon {
    final type = physicalDevice.typeName.toLowerCase();
    if (type.contains('notebook') || type.contains('laptop')) {
      return Symbols.laptop_mac;
    }
    if (type.contains('celular') || type.contains('smartphone')) {
      return Symbols.smartphone;
    }
    return Symbols.devices_other;
  }

  @override
  Widget build(BuildContext context) {
    final physical = physicalDevice;
    final label = physical.label.trim();
    final serial = physical.serialNumber.trim();
    final notes = physical.physicalNotes.trim();
    final meta = [
      _DeviceMetaValue(
        label: 'Identificação',
        value: label.isEmpty ? 'Não informado' : label,
      ),
      _DeviceMetaValue(
        label: 'Série',
        value: serial.isEmpty ? 'Não informado' : serial,
        monoValue: true,
      ),
      _DeviceMetaValue(
        label: 'Obs. físicas',
        value: notes.isEmpty ? 'Não informado' : notes,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            border: Border.all(color: WsColors.border),
          ),
          child: Icon(_typeIcon, size: 20, color: WsColors.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  WsDeviceCodeBadge(code: physical.code),
                  Text(
                    physical.fullName.capitalizeAllWords,
                    style: WsTextStyles.titleSm.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  for (final color in physical.colors)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: WsColors.surface,
                        borderRadius: BorderRadius.circular(WsRadius.pill),
                        border: Border.all(color: WsColors.border),
                      ),
                      child: Text(
                        color.capitalizeFirst,
                        style: WsTextStyles.labelMd.copyWith(
                          fontWeight: FontWeight.w500,
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              if (WsTouchTarget.isMobile(context))
                // Uma informação por linha: sem o "•" solto no fim.
                ...meta
              else
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final (i, value) in meta.indexed) ...[
                      if (i > 0) const _MetaSeparator(),
                      value,
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeviceMetaValue extends StatelessWidget {
  final String label;
  final String value;
  final bool monoValue;

  const _DeviceMetaValue({
    required this.label,
    required this.value,
    this.monoValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          TextSpan(
            text: value,
            style: WsTextStyles.bodySm.copyWith(
              fontFamily: monoValue ? WsFonts.mono : null,
              fontWeight: FontWeight.w500,
              color: WsColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaSeparator extends StatelessWidget {
  const _MetaSeparator();

  @override
  Widget build(BuildContext context) {
    return Text(
      '•',
      style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
    );
  }
}

class _DeviceCycleNote extends StatelessWidget {
  final String deviceTypeName;
  final AverageRepairDaysByDeviceType? average;

  const _DeviceCycleNote({required this.deviceTypeName, required this.average});

  String get _plainText {
    final type = deviceTypeName.trim();
    final days = average?.averageDays;
    if (days == null) return 'Sem amostra de ciclo médio para $type';
    final rounded = days.round();
    final formatted = '$rounded dia${rounded == 1 ? '' : 's'}';
    return 'Ciclo médio para $type: $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final text = _plainText;
    final days = average?.averageDays;
    final formatted = days == null
        ? null
        : '${days.round()} dia${days.round() == 1 ? '' : 's'}';
    return Semantics(
      identifier: 'orderDetails.repairCycle.deviceType',
      container: true,
      label: text,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 6,
        children: [
          const Icon(Symbols.schedule, size: 16, color: WsColors.textMuted),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatted == null
                        ? text
                        : 'Ciclo médio para $deviceTypeName: ',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                  if (formatted != null)
                    TextSpan(
                      text: formatted,
                      style: WsTextStyles.bodySm.copyWith(
                        fontFamily: WsFonts.mono,
                        fontWeight: FontWeight.w600,
                        color: WsColors.textPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
