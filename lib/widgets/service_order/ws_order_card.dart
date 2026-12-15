import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Card padrão de OS do Design System "Bancada" (Stitch "OS Recentes").
///
/// Mostra o número `OS-<id>` em JetBrains Mono (sem o código do aparelho), o
/// status com nome completo, os selos compactos Urgente/Revisão quando
/// aplicáveis, o aparelho, o problema em uma linha, o cliente e as datas de
/// entrada/saída. Sem faixa lateral; hover e toque usam [InkWell].
class WsOrderCard extends StatefulWidget {
  final String semanticsId;
  final int orderNumber;
  final StatusEnum status;
  final String problem;

  /// Linhas do problema antes de cortar com reticências.
  final int problemMaxLines;
  final DateTime entryDate;
  final DateTime? departureDate;
  final bool hasUrgency;
  final bool isRevision;
  final String? deviceName;

  /// Identificação do aparelho (etiqueta que diferencia aparelhos iguais),
  /// abaixo do nome. Vazia ou `null` não ocupa espaço.
  final String? deviceLabel;
  final String? customerName;

  /// Fim da garantia; `null` (padrão) não mostra o selo.
  final DateTime? warrantyUntil;
  final bool inWarranty;

  /// Texto do selo de garantia quando a data não está disponível
  /// (ex.: "Garantia 90d ativa"); substitui o texto montado pela data.
  final String? warrantyLabel;

  /// Valor em R$, à direita do cliente ou, sem a linha do cliente, à direita
  /// das datas. `null` (padrão) e valores zerados ficam ocultos.
  final Money? trailingValue;

  /// Fase 3 (Detalhe do Cliente / Unificação): esconde a linha do cliente.
  final bool showCustomer;

  /// Fase 3 (Detalhe do Cliente / Unificação): esconde o nome do aparelho.
  final bool showDevice;

  /// Conteúdo extra exibido dentro do card, abaixo do rodapé, separado por
  /// divisor (ex.: detalhes expandidos do Histórico do Aparelho).
  final Widget? expandedContent;

  /// Indicador opcional à direita do selo de status (ex.: chevron de expandir).
  final Widget? trailing;

  /// Seta à direita do rodapé, para cards que abrem a OS fora de uma lista.
  final bool showChevron;

  /// Densidade compacta do celular (Stitch mobile: padding 16px, gaps 12px).
  final bool compact;

  final VoidCallback? onTap;

  const WsOrderCard({
    super.key,
    required this.semanticsId,
    required this.orderNumber,
    required this.status,
    required this.problem,
    this.problemMaxLines = 1,
    required this.entryDate,
    this.departureDate,
    this.hasUrgency = false,
    this.isRevision = false,
    this.deviceName,
    this.deviceLabel,
    this.customerName,
    this.warrantyUntil,
    this.inWarranty = false,
    this.warrantyLabel,
    this.trailingValue,
    this.showCustomer = true,
    this.showDevice = true,
    this.expandedContent,
    this.trailing,
    this.showChevron = false,
    this.compact = false,
    this.onTap,
  });

  /// [showDetails] acrescenta identificação, garantia e valor total (Lista de
  /// OS). A Início fica com o card enxuto.
  factory WsOrderCard.fromSummary({
    Key? key,
    required ServiceOrderSummary order,
    required String semanticsId,
    required VoidCallback? onTap,
    bool showCustomer = true,
    bool showDevice = true,
    bool showDetails = false,
    Money? trailingValue,
    bool compact = false,
  }) {
    return WsOrderCard(
      key: key,
      semanticsId: semanticsId,
      orderNumber: order.id,
      status: order.status,
      problem: order.problem,
      entryDate: order.entryDate,
      departureDate: order.departureDate,
      hasUrgency: order.urgency,
      isRevision: order.revision,
      deviceName: order.displayDeviceName,
      deviceLabel: showDetails && showDevice ? order.label : null,
      customerName: order.customerName,
      warrantyUntil: showDetails ? order.warrantyUntil : null,
      inWarranty: order.inWarranty,
      trailingValue: trailingValue ?? (showDetails ? order.totalValue : null),
      showCustomer: showCustomer,
      showDevice: showDevice,
      compact: compact,
      onTap: onTap,
    );
  }

  @override
  State<WsOrderCard> createState() => _WsOrderCardState();
}

class _WsOrderCardState extends State<WsOrderCard> {
  bool _hovered = false;

  static String _code(int id) => 'OS-${id.toString().padLeft(4, '0')}';

  static String _shortDateTime(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)} ${two(value.hour)}:${two(value.minute)}';
  }

  String? get _warrantyText {
    final label = widget.warrantyLabel?.trim() ?? '';
    if (label.isNotEmpty) return label;
    final until = widget.warrantyUntil;
    if (until == null) return null;
    return widget.inWarranty
        ? 'Garantia até ${until.formatDate()}'
        : 'Garantia vencida em ${until.formatDate()}';
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.trailingValue;
    final showValue = value != null && value.isPositive;
    final customerName = widget.customerName?.trim();
    final showCustomer =
        widget.showCustomer && customerName != null && customerName.isNotEmpty;
    final deviceName = widget.deviceName?.trim();
    final showDevice =
        widget.showDevice && deviceName != null && deviceName.isNotEmpty;
    final deviceLabel = widget.deviceLabel?.trim() ?? '';
    final warrantyText = _warrantyText;

    final borderColor = _hovered ? WsColors.borderStrong : WsColors.border;
    final compact = widget.compact;
    final headerGap = compact ? 6.0 : 8.0;

    return Semantics(
      identifier: widget.semanticsId,
      container: true,
      button: widget.onTap != null,
      child: Material(
        color: WsColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: BorderSide(color: borderColor),
        ),
        child: InkWell(
          mouseCursor: widget.onTap == null
              ? MouseCursor.defer
              : SystemMouseCursors.click,
          onTap: widget.onTap,
          onHover: widget.onTap == null
              ? null
              : (hovered) => setState(() => _hovered = hovered),
          hoverColor: Colors.transparent,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: EdgeInsets.all(compact ? 16 : 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          _code(widget.orderNumber),
                          // Stitch: `font-mono font-semibold text-body-md` (14/20).
                          style: WsTextStyles.monoMd.copyWith(
                            fontSize: 14,
                            height: 20 / 14,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        if (widget.hasUrgency) ...[
                          SizedBox(width: headerGap),
                          const WsFlagBadge.urgent(compact: true),
                        ],
                        if (widget.isRevision) ...[
                          SizedBox(width: headerGap),
                          const WsFlagBadge.revision(compact: true),
                        ],
                        SizedBox(width: headerGap),
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: headerGap,
                              children: [
                                Flexible(
                                  child: WsStatusBadge(status: widget.status),
                                ),
                                if (widget.trailing != null) widget.trailing!,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    if (showDevice) ...[
                      Text(
                        deviceName.capitalizeAllWords,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.titleSm.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: compact ? 2 : 4),
                    ],
                    if (deviceLabel.isNotEmpty) ...[
                      _DeviceLabelLine(label: deviceLabel),
                      SizedBox(height: compact ? 2 : 4),
                    ],
                    Text(
                      widget.problem,
                      maxLines: widget.problemMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                    if (warrantyText != null) ...[
                      SizedBox(height: compact ? 10 : 12),
                      _WarrantyTag(
                        label: warrantyText,
                        active: widget.inWarranty,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: compact ? 12 : 16),
                Container(
                  padding: EdgeInsets.only(top: compact ? 10 : 12),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: WsColors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: compact ? 6 : 8,
                    children: [
                      if (showCustomer)
                        Row(
                          spacing: 8,
                          children: [
                            const Icon(
                              Symbols.person,
                              size: 16,
                              color: WsColors.textMuted,
                            ),
                            Expanded(
                              child: Text(
                                customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: WsTextStyles.bodySm.copyWith(
                                  color: WsColors.textPrimary,
                                ),
                              ),
                            ),
                            if (showValue)
                              Text(
                                value.toBrCurrency,
                                style: WsTextStyles.titleSm.copyWith(
                                  color: WsColors.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      _FooterDates(
                        entryDate: widget.entryDate,
                        departureDate: widget.departureDate,
                        trailingValue: showValue && !showCustomer
                            ? value
                            : null,
                        showChevron: widget.showChevron,
                      ),
                    ],
                  ),
                ),
                if (widget.expandedContent != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.only(top: 12),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: WsColors.border)),
                    ),
                    child: widget.expandedContent!,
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

class _DeviceLabelLine extends StatelessWidget {
  final String label;

  const _DeviceLabelLine({required this.label});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Identificação do aparelho',
      child: Row(
        spacing: 6,
        children: [
          const Icon(Symbols.label, size: 16, color: WsColors.textMuted),
          Expanded(
            child: Text(
              label.capitalizeFirst,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
                color: WsColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Garantia da OS. É marcação, não status: canto de 6px. Vencida fica neutra.
class _WarrantyTag extends StatelessWidget {
  final String label;
  final bool active;

  const _WarrantyTag({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    final foreground = active ? WsColors.success : WsColors.textSecondary;
    final background = active
        ? WsColors.successTint
        : WsColors.surfaceContainerLow;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(6),
          border: active ? null : Border.all(color: WsColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              active ? Symbols.verified_user : Symbols.gpp_maybe,
              size: 14,
              color: foreground,
            ),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.labelMd.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterDates extends StatelessWidget {
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money? trailingValue;
  final bool showChevron;

  const _FooterDates({
    required this.entryDate,
    required this.departureDate,
    required this.trailingValue,
    required this.showChevron,
  });

  @override
  Widget build(BuildContext context) {
    final dateStyle = WsTextStyles.monoSm.copyWith(
      fontWeight: FontWeight.w600,
      color: WsColors.textSecondary,
    );
    final departure = departureDate;
    final exitLabel = departure == null
        ? 'Saída: —'
        : 'Saída: ${_WsOrderCardState._shortDateTime(departure)}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 8,
      children: [
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Entrada: ${_WsOrderCardState._shortDateTime(entryDate)}',
                style: dateStyle,
              ),
              Text(
                exitLabel,
                style: dateStyle.copyWith(color: WsColors.textMuted),
              ),
            ],
          ),
        ),
        if (trailingValue != null)
          Text(
            trailingValue!.toBrCurrency,
            style: WsTextStyles.monoMd.copyWith(color: WsColors.textPrimary),
          ),
        if (showChevron)
          const Icon(
            Symbols.chevron_right,
            size: 20,
            color: WsColors.textMuted,
          ),
      ],
    );
  }
}
