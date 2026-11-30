import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/controllers/order_details_prototype_controller.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/closed_order_banner.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/edit_physical_device_dialog.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/reclassify_revision_dialog.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/undo_closure_dialog.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/order_header_and_device_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/order_payments_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/order_tabs_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/prototype_scenario_bar.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:provider/provider.dart';

/// Protótipo interativo da Tela 2 — Detalhes da OS (Onda 2).
class ServiceOrderDetailsPrototypePage extends StatefulWidget {
  static const route = 'proto-order-details';
  final OrderScenario initialScenario;

  const ServiceOrderDetailsPrototypePage({
    super.key,
    this.initialScenario = OrderScenario.openRevision,
  });

  @override
  State<ServiceOrderDetailsPrototypePage> createState() =>
      _ServiceOrderDetailsPrototypePageState();
}

class _ServiceOrderDetailsPrototypePageState
    extends State<ServiceOrderDetailsPrototypePage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    unawaited(
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }

  void _showFeedback(BuildContext context, String message) {
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess(message);
  }

  Future<void> _handleReclassifyRevision(
    BuildContext context,
    OrderDetailsPrototypeController controller,
  ) async {
    final dc = controller.deviceCustomer;
    final confirmed = await ReclassifyRevisionDialog.show(
      context,
      orderId: dc.deviceId,
      currentIsRevision: dc.revision,
    );
    if (confirmed != true || !context.mounted) return;
    final newRevision = !dc.revision;
    controller.reclassifyRevision(isRevision: newRevision);
    _showFeedback(
      context,
      newRevision
          ? 'OS #${dc.deviceId} marcada como revisão.'
          : 'OS #${dc.deviceId} reclassificada como OS cobrável.',
    );
  }

  Future<void> _handleUndoClosure(
    BuildContext context,
    OrderDetailsPrototypeController controller,
  ) async {
    final remaining = controller.data.undoRemaining;
    if (remaining == null) return;
    final confirmed = await UndoClosureDialog.show(
      context,
      orderId: controller.deviceCustomer.deviceId,
      remaining: remaining,
    );
    if (confirmed != true || !context.mounted) return;
    controller.undoClosure();
    _showFeedback(
      context,
      'Encerramento desfeito: OS #${controller.deviceCustomer.deviceId} voltou para Em andamento.',
    );
  }

  Future<void> _handleEditPhysicalDevice(
    BuildContext context,
    OrderDetailsPrototypeController controller,
  ) async {
    final updated = await EditPhysicalDeviceDialog.show(
      context,
      device: controller.physicalDevice,
    );
    if (updated == null || !context.mounted) return;
    controller.updatePhysicalDevice(updated);
    _showFeedback(
      context,
      'Aparelho físico ${updated.code} atualizado com sucesso.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OrderDetailsPrototypeController(
        initialScenario: widget.initialScenario,
      ),
      child: WsScaffold(
        backgroundColor: WsColors.surfaceSubtle,
        floatingActionButton: Semantics(
          identifier: 'proto.orderDetails.scrollToTop',
          child: FloatingActionButton(
            backgroundColor: Colors.white70,
            onPressed: _scrollToTop,
            child: const Icon(Icons.arrow_upward, color: Colors.black87),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        child: Consumer<OrderDetailsPrototypeController>(
          builder: (context, controller, _) {
            final data = controller.data;
            final dc = data.deviceCustomer;

            return SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: WsSpacing.pageMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      PrototypeScenarioBar(
                        currentScenario: controller.scenario,
                        onSelect: controller.selectScenario,
                      ),
                      if (dc.isClosed)
                        ClosedOrderBanner(
                          data: data,
                          onUndoClosure: data.canUndoClosure
                              ? () => unawaited(
                                  _handleUndoClosure(context, controller),
                                )
                              : null,
                          onOpenNewOrder: () => _showFeedback(
                            context,
                            'Simulação: abrindo nova OS para o aparelho ${data.physicalDevice.code} (${data.physicalDevice.fullName}).',
                          ),
                        ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 1050;
                          final mainOrderCard = WsCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 20,
                              children: [
                                OrderHeaderAndDeviceCard(
                                  data: data,
                                  onToggleUrgency: controller.toggleUrgency,
                                  onTapRevision: () => unawaited(
                                    _handleReclassifyRevision(
                                      context,
                                      controller,
                                    ),
                                  ),
                                  onSelectStatus: (status) {
                                    controller.updateStatus(status);
                                    _showFeedback(
                                      context,
                                      'Status atualizado para "${status.displayName}".',
                                    );
                                  },
                                  onEditPhysicalDevice: () => unawaited(
                                    _handleEditPhysicalDevice(
                                      context,
                                      controller,
                                    ),
                                  ),
                                  onTapOriginOrder: (originId) => _showFeedback(
                                    context,
                                    'Simulação: navegando para a OS de origem #$originId.',
                                  ),
                                  onTapCustomer: () => _showFeedback(
                                    context,
                                    'Simulação: navegando para o cliente ${dc.customerName}.',
                                  ),
                                ),
                                const Divider(
                                  color: WsColors.border,
                                  height: 1,
                                ),
                                OrderOperationalSections(
                                  data: data,
                                  isEditing: controller.isEditing,
                                  onStartEditing: controller.startEditing,
                                  onCancelEditing: controller.cancelEditing,
                                  onSave:
                                      ({
                                        required problem,
                                        required budget,
                                        required observation,
                                        required accessories,
                                        required warrantyDays,
                                        required budgetFee,
                                        required serviceValue,
                                        required technicianName,
                                        required entryDate,
                                      }) {
                                        controller.saveOperationalEdits(
                                          problem: problem,
                                          budget: budget,
                                          observation: observation,
                                          accessories: accessories,
                                          warrantyDays: warrantyDays,
                                          budgetFee: budgetFee,
                                          serviceValue: serviceValue,
                                          technicianName: technicianName,
                                          entryDate: entryDate,
                                        );
                                        _showFeedback(
                                          context,
                                          'Alterações da OS #${dc.deviceId} salvas no protótipo.',
                                        );
                                      },
                                ),
                              ],
                            ),
                          );

                          final paymentsCard = OrderPaymentsCard(
                            deviceCustomer: dc,
                            onAddPayment: (result) {
                              controller.addPayment(
                                paymentType: result.paymentType,
                                category: result.category,
                                amount: result.amount,
                                paymentDate: result.paymentDate,
                                receivedBy: result.receivedBy,
                              );
                              _showFeedback(
                                context,
                                'Pagamento de ${result.amount.toBrCurrency} registrado no protótipo.',
                              );
                            },
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 20,
                              children: [
                                Expanded(flex: 2, child: mainOrderCard),
                                Expanded(flex: 1, child: paymentsCard),
                              ],
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 16,
                            children: [mainOrderCard, paymentsCard],
                          );
                        },
                      ),
                      OrderTabsSection(
                        data: data,
                        onAddContact: (result) {
                          controller.addContact(
                            type: result.type,
                            technicianName: result.technicianName,
                            phone: result.phone,
                            deviceStatus: result.deviceStatus,
                            hasMadeContact: result.hasMadeContact,
                            lastContact: result.lastContact,
                            conversation: result.conversation,
                          );
                          _showFeedback(
                            context,
                            'Contato registrado no protótipo.',
                          );
                        },
                        onEditContact: (contactId, result) {
                          controller.editContact(
                            contactId,
                            type: result.type,
                            technicianName: result.technicianName,
                            phone: result.phone,
                            deviceStatus: result.deviceStatus,
                            hasMadeContact: result.hasMadeContact,
                            lastContact: result.lastContact,
                            conversation: result.conversation,
                          );
                          _showFeedback(
                            context,
                            'Contato atualizado no protótipo.',
                          );
                        },
                        onTapOrder: (orderId) => _showFeedback(
                          context,
                          'Simulação: abrindo detalhes da OS #$orderId.',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
