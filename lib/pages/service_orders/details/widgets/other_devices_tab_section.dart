import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Aba "Outros Aparelhos" do cliente: código AP, tipo/marca/modelo/cores,
/// série, qtd. de OS, garantia e resumo da última OS clicável.
class OtherDevicesTabSection extends StatelessWidget {
  final List<OtherPhysicalDeviceSummary> devices;
  final ValueChanged<int> onTapOrder;

  const OtherDevicesTabSection({
    super.key,
    required this.devices,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) {
      return const EmptyListWidget(
        message: 'Não foram encontrados outros aparelhos para este cliente',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        for (final device in devices)
          OtherDeviceCard(device: device, onTapOrder: onTapOrder),
      ],
    );
  }
}

/// Card de um outro aparelho físico do cliente (aba "Outros Aparelhos").
class OtherDeviceCard extends StatelessWidget {
  final OtherPhysicalDeviceSummary device;
  final ValueChanged<int> onTapOrder;

  const OtherDeviceCard({
    super.key,
    required this.device,
    required this.onTapOrder,
  });

  IconData get _typeIcon {
    final type = device.typeName.toLowerCase();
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
    final latest = device.latestOrder;
    final latestOrderId = latest?.orderId ?? device.lastOrderId;
    final latestStatus = latest?.status ?? device.lastOrderStatus;
    final serial = device.serialNumber?.trim() ?? '';
    final label = device.label?.trim() ?? '';
    final colors = device.colors;
    final title = colors.isEmpty
        ? device.fullTitle
        : '${device.fullTitle} (${colors.join(', ')})';

    return WsCard(
      onTap: latestOrderId == null ? null : () => onTapOrder(latestOrderId),
      semanticsIdentifier: 'orderDetails.otherDevice.${device.code}',
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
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
                        WsDeviceCodeBadge(code: device.code),
                        Text(
                          title,
                          style: WsTextStyles.titleSm.copyWith(
                            color: WsColors.textPrimary,
                          ),
                        ),
                        if (label.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WsColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(
                                WsRadius.pill,
                              ),
                              border: Border.all(color: WsColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4,
                              children: [
                                const Icon(
                                  Symbols.label,
                                  size: 13,
                                  color: WsColors.textMuted,
                                ),
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: WsTextStyles.labelMd.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: WsColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (serial.isNotEmpty)
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Série: '),
                                TextSpan(
                                  text: serial,
                                  style: WsTextStyles.bodySm.copyWith(
                                    fontFamily: WsFonts.mono,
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
                        // A API só informa a última OS, não o total.
                        if (latestOrderId == null)
                          Text(
                            'Nenhuma OS registrada',
                            style: WsTextStyles.bodySm.copyWith(
                              color: WsColors.textSecondary,
                            ),
                          ),
                        if (device.withinWarranty) const WsWarrantyBadge(),
                      ],
                    ),
                  ],
                ),
              ),
              if (latestOrderId != null)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Symbols.chevron_right,
                    size: 20,
                    color: WsColors.textMuted,
                  ),
                ),
            ],
          ),
          if (latestOrderId != null) ...[
            Text(
              'ÚLTIMA OS',
              style: WsTextStyles.labelMd.copyWith(
                color: WsColors.textMuted,
                letterSpacing: 0.6,
              ),
            ),
            Semantics(
              identifier: 'orderDetails.otherDevice.${device.code}.latestOrder',
              container: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceHover,
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                  border: Border.all(color: WsColors.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          orderCodeLabel(latestOrderId),
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        if (latest != null && latest.problem.trim().isNotEmpty)
                          Text(
                            latest.problem,
                            overflow: TextOverflow.ellipsis,
                            style: WsTextStyles.bodySm.copyWith(
                              color: WsColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    if (latestStatus != null &&
                        latestStatus != StatusEnum.unknown)
                      WsStatusBadge(
                        status: latestStatus,
                        fontSize: 12,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
