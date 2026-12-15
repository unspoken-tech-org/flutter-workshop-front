import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart'
    show StatusEnumVisuals;
import 'package:material_symbols_icons/symbols.dart';

const _flowStatuses = [
  StatusEnum.newDevice,
  StatusEnum.inProgress,
  StatusEnum.waitingApproval,
  StatusEnum.approved,
  StatusEnum.notApproved,
  StatusEnum.ready,
];

const _closingStatuses = [StatusEnum.delivered, StatusEnum.disposed];

/// Seletor de status da OS no padrão do DS "Bancada": pílula na cor do status
/// e menu em grupos "Andamento"/"Encerrar OS" com descrição em cada opção.
///
/// Mantém os identificadores do contrato E2E: gatilho `orderDetails.status` e
/// opções `orderDetails.status.<dbName do enum>`.
class OrderStatusSelector extends StatelessWidget {
  final StatusEnum status;
  final ValueChanged<StatusEnum> onSelect;

  const OrderStatusSelector({
    super.key,
    required this.status,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: _menuStyle(),
      builder: (context, controller, _) => _StatusTrigger(
        status: status,
        isOpen: controller.isOpen,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        const _SectionLabel('Andamento'),
        for (final option in _flowStatuses)
          _StatusOption(
            option: option,
            selected: option == status,
            onTap: () => onSelect(option),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Divider(height: 1, color: WsColors.border),
        ),
        const _SectionLabel('Encerrar OS'),
        for (final option in _closingStatuses)
          _StatusOption(
            option: option,
            selected: option == status,
            onTap: () => onSelect(option),
          ),
      ],
    );
  }
}

/// Status de uma OS encerrada (`Entregue`/`Descartado`): mesma pílula, sem menu
/// e com cadeado. Mantém o identificador `orderDetails.statusLocked`.
class OrderStatusLockedPill extends StatelessWidget {
  final StatusEnum status;

  const OrderStatusLockedPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final pair = WsStatusBadge.colorsFor(status);
    return Tooltip(
      message: 'OS encerrada: status não pode ser alterado',
      child: Semantics(
        identifier: 'orderDetails.statusLocked',
        label: 'Status da OS: ${status.displayName} (encerrada)',
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          decoration: ShapeDecoration(
            color: pair.background,
            shape: StadiumBorder(
              side: BorderSide(color: pair.foreground.withValues(alpha: 0.2)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              _StatusDot(color: pair.foreground),
              Flexible(
                child: Text(
                  status.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: pair.foreground,
                  ),
                ),
              ),
              Icon(Symbols.lock, size: 14, color: pair.foreground),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _StatusTrigger extends StatelessWidget {
  final StatusEnum status;
  final bool isOpen;
  final VoidCallback onTap;

  const _StatusTrigger({
    required this.status,
    required this.isOpen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pair = WsStatusBadge.colorsFor(status);
    return Semantics(
      identifier: 'orderDetails.status',
      button: true,
      label: 'Alterar status da OS (${status.displayName})',
      child: WsTouchTarget(
        child: Material(
          color: pair.background,
          shape: StadiumBorder(
            side: BorderSide(color: pair.foreground.withValues(alpha: 0.2)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            hoverColor: pair.foreground.withValues(alpha: 0.08),
            splashColor: WsColors.primaryOverlay,
            highlightColor: WsColors.primaryOverlay,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  _StatusDot(color: pair.foreground),
                  Flexible(
                    child: Text(
                      status.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: pair.foreground,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 120),
                    child: Icon(
                      Symbols.expand_more,
                      size: 18,
                      color: pair.foreground,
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

MenuStyle _menuStyle() => MenuStyle(
  backgroundColor: const WidgetStatePropertyAll(WsColors.surface),
  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
  elevation: const WidgetStatePropertyAll(8),
  shadowColor: WidgetStatePropertyAll(
    WsColors.textPrimary.withValues(alpha: 0.16),
  ),
  padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
  minimumSize: const WidgetStatePropertyAll(Size(300, 0)),
  maximumSize: const WidgetStatePropertyAll(Size(320, double.infinity)),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
      side: BorderSide(color: WsColors.border),
    ),
  ),
);

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Text(
        text.toUpperCase(),
        style: WsTextStyles.labelMd.copyWith(
          color: WsColors.textMuted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _StatusOption extends StatelessWidget {
  final StatusEnum option;
  final bool selected;
  final VoidCallback onTap;

  const _StatusOption({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pair = WsStatusBadge.colorsFor(option);
    return Semantics(
      identifier: 'orderDetails.status.${option.name}',
      selected: selected,
      child: MenuItemButton(
        onPressed: selected ? null : onTap,
        style: MenuItemButton.styleFrom(
          backgroundColor: selected ? pair.background : null,
          disabledForegroundColor: WsColors.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: _StatusDot(color: pair.foreground),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    option.displayName,
                    style: WsTextStyles.bodySm.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? pair.foreground : WsColors.textPrimary,
                    ),
                  ),
                  Text(
                    option.description,
                    style: WsTextStyles.labelMd.copyWith(
                      fontWeight: FontWeight.w400,
                      color: WsColors.textMuted,
                      fontFamily: WsFonts.inter,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
