import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

const _flowStatuses = [
  StatusEnum.newDevice,
  StatusEnum.inProgress,
  StatusEnum.waitingApproval,
  StatusEnum.approved,
  StatusEnum.notApproved,
  StatusEnum.ready,
];

const _closingStatuses = [StatusEnum.delivered, StatusEnum.disposed];

/// Ícone e descrição curta de cada status (D-8), usados no seletor e nas
/// pílulas de status dos cards.
extension StatusEnumVisuals on StatusEnum {
  IconData get icon => switch (this) {
    StatusEnum.newDevice => Icons.fiber_new_outlined,
    StatusEnum.inProgress => Icons.build_outlined,
    StatusEnum.waitingApproval => Icons.hourglass_top_rounded,
    StatusEnum.approved => Icons.thumb_up_alt_outlined,
    StatusEnum.notApproved => Icons.thumb_down_alt_outlined,
    StatusEnum.ready => Icons.check_circle_outline,
    StatusEnum.delivered => Icons.handshake_outlined,
    StatusEnum.disposed => Icons.delete_outline,
    StatusEnum.unknown => Icons.help_outline,
  };

  String get description => switch (this) {
    StatusEnum.newDevice => 'Recebido, aguardando análise',
    StatusEnum.inProgress => 'Em análise ou conserto na bancada',
    StatusEnum.waitingApproval => 'Orçamento enviado ao cliente',
    StatusEnum.approved => 'Cliente aprovou o orçamento',
    StatusEnum.notApproved => 'Cliente recusou o orçamento',
    StatusEnum.ready => 'Conserto concluído, aguardando retirada',
    StatusEnum.delivered => 'Retirado pelo cliente; começa a garantia',
    StatusEnum.disposed => 'Aparelho descartado; encerra a OS',
    StatusEnum.unknown => '',
  };
}

/// Gatilho: pílula com a cor, o ícone do status e a seta.
class _StatusTrigger extends StatelessWidget {
  final StatusEnum status;
  final bool isOpen;

  /// `null` deixa o gatilho travado (OS encerrada): cadeado no lugar da seta.
  final VoidCallback? onTap;

  const _StatusTrigger({
    required this.status,
    required this.isOpen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (background, border, text) = status.colors;
    final locked = onTap == null;
    return Semantics(
      identifier: locked
          ? 'proto.orderDetails.statusLocked'
          : 'proto.orderDetails.status',
      button: !locked,
      label: locked
          ? 'Status da OS: ${status.displayName} (encerrada)'
          : 'Alterar status da OS (${status.displayName})',
      child: Material(
        color: background,
        shape: StadiumBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(status.icon, size: 16, color: text),
                Text(
                  status.displayName,
                  style: TextStyle(
                    color: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (locked)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Icon(Icons.lock_outline, size: 14, color: text),
                  )
                else
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: text,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Status de uma OS encerrada (Entregue/Descartado): mesma pílula do
/// [StatusSelector], sem menu e com cadeado.
class StatusLockedPill extends StatelessWidget {
  final StatusEnum status;

  const StatusLockedPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'OS encerrada: status não pode ser alterado',
      child: _StatusTrigger(status: status, isOpen: false, onTap: null),
    );
  }
}

/// Status só leitura para cards e listagens: a mesma pílula do
/// [StatusSelector] (cor e ícone do status), sem seta, cadeado nem menu.
class StatusPill extends StatelessWidget {
  final StatusEnum status;

  /// Versão menor, para linhas densas.
  final bool dense;

  const StatusPill({super.key, required this.status, this.dense = false});

  @override
  Widget build(BuildContext context) {
    final (background, border, text) = status.colors;
    return Container(
      padding: dense
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(side: BorderSide(color: border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: dense ? 4 : 6,
        children: [
          Icon(status.icon, size: dense ? 13 : 16, color: text),
          Flexible(
            child: Text(
              status.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: text,
                fontSize: dense ? 11.5 : 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícone do status num quadrado tingido (o mesmo do menu do [StatusSelector]).
class StatusIconTile extends StatelessWidget {
  final StatusEnum status;
  final double size;

  const StatusIconTile({super.key, required this.status, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final (background, _, text) = status.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.sm),
      ),
      child: Icon(status.icon, size: size * 0.55, color: text),
    );
  }
}

MenuStyle _menuStyle({double? width}) => MenuStyle(
  backgroundColor: const WidgetStatePropertyAll(WsColors.surface),
  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
  elevation: const WidgetStatePropertyAll(8),
  shadowColor: WidgetStatePropertyAll(Colors.black.withValues(alpha: 0.18)),
  padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
  minimumSize: width == null ? null : WidgetStatePropertyAll(Size(width, 0)),
  maximumSize: width == null
      ? null
      : WidgetStatePropertyAll(Size(width, double.infinity)),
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
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w700,
          color: WsColors.textMuted,
        ),
      ),
    );
  }
}

/// Seletor de status da OS (D-8): ícone, nome e descrição, com "Encerrar OS" separado.
class StatusSelector extends StatelessWidget {
  final StatusEnum status;
  final ValueChanged<StatusEnum> onSelect;

  const StatusSelector({
    super.key,
    required this.status,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: _menuStyle(width: 300),
      builder: (context, controller, _) => _StatusTrigger(
        status: status,
        isOpen: controller.isOpen,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        const _SectionLabel('Andamento'),
        for (final option in _flowStatuses)
          _ListOption(
            option: option,
            selected: option == status,
            onTap: () => onSelect(option),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Divider(height: 1, color: WsColors.border),
        ),
        const _SectionLabel('Encerrar OS'),
        for (final option in _closingStatuses)
          _ListOption(
            option: option,
            selected: option == status,
            onTap: () => onSelect(option),
          ),
      ],
    );
  }
}

class _ListOption extends StatelessWidget {
  final StatusEnum option;
  final bool selected;
  final VoidCallback onTap;

  const _ListOption({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (background, _, text) = option.colors;
    return Semantics(
      identifier: 'proto.orderDetails.status.${option.name}',
      child: MenuItemButton(
        onPressed: selected ? null : onTap,
        style: MenuItemButton.styleFrom(
          backgroundColor: selected ? WsColors.primaryTint : null,
          disabledForegroundColor: WsColors.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
        ),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(WsRadius.sm),
              ),
              child: Icon(option.icon, size: 18, color: text),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.displayName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: WsColors.textPrimary,
                    ),
                  ),
                  Text(
                    option.description,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: WsColors.primary,
              ),
          ],
        ),
      ),
    );
  }
}
