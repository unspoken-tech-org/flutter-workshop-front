import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:provider/provider.dart';

class CustomerDevicesSection extends StatefulWidget {
  final int customerId;

  const CustomerDevicesSection({super.key, required this.customerId});

  @override
  State<CustomerDevicesSection> createState() => _CustomerDevicesSectionState();
}

class _CustomerDevicesSectionState extends State<CustomerDevicesSection> {
  late final CustomerDevicesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CustomerDevicesController(
      customerId: widget.customerId,
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<CustomerDevicesController>(
        child: Consumer<CustomerDevicesController>(
          builder: (context, controller, _) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WsSpacing.md,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Aparelhos do Cliente',
                            style: WsTextStyles.h4,
                          ),
                          if (controller.duplicateDevicesCount > 0)
                            Semantics(
                              identifier: 'customerDetail.duplicatesChip',
                              button: true,
                              child: ActionChip(
                                avatar: const Icon(
                                  Icons.merge_type,
                                  size: 16,
                                  color: WsColors.primary,
                                ),
                                label: Text(
                                  '${controller.duplicateDevicesCount} possível(is) duplicado(s) · Revisar',
                                ),
                                onPressed: () =>
                                    WsNavigator.pushDuplicateMerge(context),
                              ),
                            ),
                        ],
                      ),
                      Semantics(
                        identifier: 'customerDetail.newOrderButton',
                        button: true,
                        child: FilledButton.icon(
                          onPressed: () =>
                              WsNavigator.pushNewServiceOrder(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Nova OS'),
                        ),
                      ),
                    ],
                  ),
                  if (controller.isLoading && controller.devices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (controller.devices.isEmpty)
                    const EmptyListWidget(
                      message: 'Nenhum aparelho cadastrado para este cliente.',
                    )
                  else
                    for (final device in controller.devices)
                      WsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: WsSpacing.sm,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                WsDeviceCodeBadge(code: device.code),
                                Text(
                                  device.displayName,
                                  style: WsTextStyles.h5,
                                ),
                                if (device.warrantyUntil != null)
                                  WsWarrantyBadge(
                                    label: device.inWarranty == true
                                        ? 'Garantia até ${device.warrantyUntil!.formatDate()}'
                                        : 'Garantia vencida em ${device.warrantyUntil!.formatDate()}',
                                    expired: device.inWarranty != true,
                                  ),
                                if (device.disposed)
                                  const Chip(
                                    label: Text('Descartado'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                if (device.hasOpenOrder)
                                  const Chip(
                                    label: Text('OS em aberto'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            if (device.label != null &&
                                device.label!.trim().isNotEmpty)
                              Text(
                                'Identificação: ${device.label}',
                                style: WsTextStyles.body2.copyWith(
                                  color: WsColors.textSecondary,
                                ),
                              ),
                            if (device.serialNumber != null &&
                                device.serialNumber!.trim().isNotEmpty)
                              Text(
                                'Nº de série: ${device.serialNumber}',
                                style: WsTextStyles.caption.copyWith(
                                  color: WsColors.textSecondary,
                                ),
                              ),
                            if (device.lastOrder case final last?)
                              OrderStatusCompactCard(
                                semanticsId:
                                    'customerDetail.device.${device.id}.lastOrder.${last.id}',
                                orderNumber: last.id,
                                status: last.status,
                                problem: last.problem,
                                entryDate: last.entryDate,
                                departureDate: last.departureDate,
                                value: last.serviceValue + last.budgetFee,
                                hasUrgency: last.urgency,
                                isRevision: last.revision,
                                onTap: () => unawaited(
                                  WsNavigator.pushServiceOrderDetails(
                                    context,
                                    last.id,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
