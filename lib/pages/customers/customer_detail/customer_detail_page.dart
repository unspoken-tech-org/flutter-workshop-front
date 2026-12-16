import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/controllers/customer_detail_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_shimmer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_header_card.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/mobile_customer_detail_body.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class CustomerDetailPage extends StatefulWidget {
  static const String route = 'customer_detail';
  final int customerId;

  const CustomerDetailPage({super.key, required this.customerId});

  @override
  State<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage>
    with RefreshOnReturn<CustomerDetailPage> {
  static const double _mobileBreakpoint = 800;

  late final CustomerDetailController _detailController;
  late final CustomerDevicesController _devicesController;

  @override
  void initState() {
    super.initState();
    _detailController = CustomerDetailController(
      context.read<CustomerRepository>(),
    );
    _devicesController = CustomerDevicesController(
      customerId: widget.customerId,
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_detailController.fetchCustomer(widget.customerId));
    unawaited(_devicesController.load());
  }

  @override
  void dispose() {
    _detailController.dispose();
    _devicesController.dispose();
    super.dispose();
  }

  /// Relê cliente e aparelhos ao voltar de outra rota (ex.: OS recém-criada
  /// para um aparelho deste cliente), sem trocar o conteúdo pelo shimmer.
  @override
  Future<void> refreshOnReturn() async {
    await Future.wait([
      _detailController.refresh(widget.customerId),
      _devicesController.load(),
    ]);
  }

  Future<bool> _saveCustomer(
    CustomerDetailController detailController,
    InputCustomer input,
  ) {
    detailController.updatedCustomerData = input;
    return detailController.updateCustomer(widget.customerId);
  }

  Widget _buildMobileContent(
    BuildContext context,
    CustomerDetailController detailController,
    CustomerDevicesController devicesController,
  ) {
    if (detailController.isFetching) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: WsCard(
          padding: EdgeInsets.all(20),
          child: CustomerDetailShimmer(singleColumn: true),
        ),
      );
    }
    final customer = detailController.customer;
    if (customer == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: detailController.errorMessage != null
            ? _CustomerStateCard(
                icon: Symbols.cloud_off,
                message: detailController.errorMessage!,
                action: Semantics(
                  identifier: 'customerDetail.retry',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      unawaited(
                        detailController.fetchCustomer(widget.customerId),
                      );
                    },
                    icon: const Icon(Symbols.refresh, size: 18),
                    label: const Text('Tentar novamente'),
                  ),
                ),
              )
            : const _CustomerStateCard(
                icon: Symbols.person_search,
                message: 'Nenhum cliente encontrado.',
              ),
      );
    }
    return MobileCustomerDetailBody(
      customer: customer,
      customerId: widget.customerId,
      physicalDeviceCount: devicesController.devices.length,
      totalOrdersCount: devicesController.totalOrdersCount,
      devicesController: devicesController,
      isSaving: detailController.isSaving,
      onSaveCustomer: (input) => _saveCustomer(detailController, input),
      onNewOrder: () => unawaited(
        WsNavigator.pushNewServiceOrder(context, customerId: widget.customerId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < _mobileBreakpoint;
    final horizontal = isMobile ? WsSpacing.lg : WsSpacing.pageMargin;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _detailController),
        ChangeNotifierProvider.value(value: _devicesController),
      ],
      child: ProviderUiMessageListener<CustomerDetailController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          hasMobileFooter: true,
          mobileTitle: Consumer<CustomerDetailController>(
            builder: (context, controller, _) => WsMobileAppBarTitle(
              controller.isFetching
                  ? 'Ficha do Cliente'
                  : controller.customer?.name ?? 'Ficha do Cliente',
              maxLines: 2,
            ),
          ),
          child: isMobile
              ? Consumer2<CustomerDetailController, CustomerDevicesController>(
                  builder: (context, detailController, devicesController, _) =>
                      _buildMobileContent(
                        context,
                        detailController,
                        devicesController,
                      ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontal,
                    vertical: WsSpacing.xl,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: WsSpacing.pageMaxWidth,
                      ),
                      child:
                          Consumer2<
                            CustomerDetailController,
                            CustomerDevicesController
                          >(
                            builder:
                                (
                                  context,
                                  detailController,
                                  devicesController,
                                  _,
                                ) {
                                  if (detailController.isFetching) {
                                    return const WsCard(
                                      padding: EdgeInsets.all(20),
                                      child: CustomerDetailShimmer(),
                                    );
                                  }
                                  final customer = detailController.customer;
                                  if (customer == null) {
                                    if (detailController.errorMessage != null) {
                                      return _CustomerStateCard(
                                        icon: Symbols.cloud_off,
                                        message: detailController.errorMessage!,
                                        action: Semantics(
                                          identifier: 'customerDetail.retry',
                                          button: true,
                                          child: OutlinedButton.icon(
                                            onPressed: () {
                                              unawaited(
                                                detailController.fetchCustomer(
                                                  widget.customerId,
                                                ),
                                              );
                                            },
                                            icon: const Icon(
                                              Symbols.refresh,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Tentar novamente',
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                    return const _CustomerStateCard(
                                      icon: Symbols.person_search,
                                      message: 'Nenhum cliente encontrado.',
                                    );
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: WsSpacing.xl,
                                    children: [
                                      CustomerHeaderCard(
                                        customer: customer,
                                        physicalDeviceCount:
                                            devicesController.devices.length,
                                        totalOrdersCount:
                                            devicesController.totalOrdersCount,
                                        isSaving: detailController.isSaving,
                                        onSaveCustomer: (input) =>
                                            _saveCustomer(
                                              detailController,
                                              input,
                                            ),
                                      ),
                                      CustomerDevicesSection(
                                        customerId: widget.customerId,
                                        controller: devicesController,
                                      ),
                                    ],
                                  );
                                },
                          ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _CustomerStateCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final Widget? action;

  const _CustomerStateCard({
    required this.icon,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final actionWidget = action;
    return WsCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: WsColors.surfaceContainerLow,
              shape: BoxShape.circle,
              border: Border.all(color: WsColors.border),
            ),
            child: Icon(icon, size: 24, color: WsColors.textSecondary),
          ),
          const SizedBox(height: WsSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: WsTextStyles.bodyMd.copyWith(color: WsColors.textPrimary),
          ),
          if (actionWidget != null) ...[
            const SizedBox(height: WsSpacing.md),
            actionWidget,
          ],
        ],
      ),
    );
  }
}
