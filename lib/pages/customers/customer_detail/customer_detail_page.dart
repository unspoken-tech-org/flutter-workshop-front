import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/controllers/customer_detail_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_shimmer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_header_card.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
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

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _detailController),
        ChangeNotifierProvider.value(value: _devicesController),
      ],
      child: ProviderUiMessageListener<CustomerDetailController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
                          (context, detailController, devicesController, _) {
                            if (detailController.isFetching) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const CustomerDetailShimmer(),
                              );
                            }
                            final customer = detailController.customer;
                            if (customer == null) {
                              if (detailController.errorMessage != null) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      EmptyListWidget(
                                        message: detailController.errorMessage!,
                                      ),
                                      const SizedBox(height: 12),
                                      Semantics(
                                        identifier: 'customerDetail.retry',
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            unawaited(
                                              detailController.fetchCustomer(
                                                widget.customerId,
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.refresh),
                                          label: const Text('Tentar novamente'),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return const EmptyListWidget(
                                message: 'Nenhum cliente encontrado.',
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 16,
                              children: [
                                CustomerHeaderCard(
                                  customer: customer,
                                  physicalDeviceCount:
                                      devicesController.devices.length,
                                  totalOrdersCount:
                                      devicesController.totalOrdersCount,
                                  isSaving: detailController.isSaving,
                                  onSaveCustomer: (input) {
                                    detailController.updatedCustomerData =
                                        input;
                                    return detailController.updateCustomer(
                                      widget.customerId,
                                    );
                                  },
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
