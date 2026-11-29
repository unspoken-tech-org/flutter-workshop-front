import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_controller.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';
import 'package:provider/provider.dart';

class ServiceOrderDetailsPage extends StatefulWidget {
  static const String route = 'service_order_details';

  const ServiceOrderDetailsPage({super.key, required this.orderId});

  final int orderId;

  @override
  State<ServiceOrderDetailsPage> createState() =>
      _ServiceOrderDetailsPageState();
}

class _ServiceOrderDetailsPageState extends State<ServiceOrderDetailsPage> {
  late final ServiceOrderDetailsController _controller;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _controller = ServiceOrderDetailsController(
      orderId: widget.orderId,
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSelectStatus(StatusEnum next) async {
    if (next == StatusEnum.delivered) {
      final order = _controller.order;
      final days = order?.warrantyDays ?? 0;
      final until = _controller.previewWarrantyUntil(DateTime.now());
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => WsDialog(
          title: 'Confirmar entrega da OS',
          semanticsPrefix: 'orderDetails.deliveryDialog',
          body: Text(
            days > 0 && until != null
                ? 'Garantia de $days dias até ${until.formatDate()}. Deseja marcar esta OS como Entregue?'
                : 'Esta OS será entregue sem garantia contratada (0 dias). Deseja confirmar?',
          ),
          secondaryAction: WsDialogAction(
            label: 'Cancelar',
            semanticsIdentifier: 'orderDetails.deliveryDialog.cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          primaryAction: WsDialogAction(
            label: 'Confirmar entrega',
            semanticsIdentifier: 'orderDetails.deliveryDialog.confirm',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ),
      );
      if (confirmed != true) return;
    }
    await _controller.changeStatus(next);
  }

  Future<void> _handleToggleRevision(ServiceOrder order) async {
    if (order.status.isClosed) return;
    final next = !order.revision;
    if (next && !order.inWarranty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => WsDialog(
          title: 'Confirmar revisão fora da garantia',
          semanticsPrefix: 'orderDetails.revisionDialog',
          body: const Text(
            'A garantia de origem está vencida ou não existe. Marcar como revisão zerará os valores cobráveis. Deseja continuar?',
          ),
          secondaryAction: WsDialogAction(
            label: 'Cancelar',
            semanticsIdentifier: 'orderDetails.revisionDialog.cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          primaryAction: WsDialogAction(
            label: 'Marcar revisão',
            semanticsIdentifier: 'orderDetails.revisionDialog.confirm',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ),
      );
      if (confirmed != true) return;
    }
    await _controller.setRevision(revision: next);
  }

  Future<void> _openEditProblemDialog(ServiceOrder order) async {
    final problemCtrl = TextEditingController(text: order.problem);
    final obsCtrl = TextEditingController(text: order.observation ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => WsDialog(
        title: 'Editar dados da OS',
        semanticsPrefix: 'orderDetails.editDialog',
        body: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: WsSpacing.md,
          children: [
            TextField(
              controller: problemCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Problema relatado'),
            ),
            TextField(
              controller: obsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Observações'),
            ),
          ],
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier: 'orderDetails.editDialog.cancel',
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Salvar',
          semanticsIdentifier: 'orderDetails.editDialog.save',
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (saved == true) {
      await _controller.updateOrder(
        UpdateServiceOrderInput(
          problem: problemCtrl.text.trim(),
          observation: obsCtrl.text.trim(),
        ),
      );
    }
    problemCtrl.dispose();
    obsCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<ServiceOrderDetailsController>(
        child: WsScaffold(
          child: Consumer<ServiceOrderDetailsController>(
            builder: (context, controller, _) {
              if (controller.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              final order = controller.order;
              if (order == null) {
                return const Center(
                  child: Text('Ordem de serviço não encontrada.'),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WsSpacing.lg,
                  children: [
                    WsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: WsSpacing.md,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(order.code, style: WsTextStyles.h2),
                              if (order.status.isClosed)
                                StatusLockedPill(status: order.status)
                              else
                                StatusSelector(
                                  status: order.status,
                                  onSelect: _handleSelectStatus,
                                ),
                              GestureDetector(
                                onTap: order.status.isClosed
                                    ? null
                                    : () =>
                                          controller.setUrgency(!order.urgency),
                                child: UrgencyChip(hasUrgency: order.urgency),
                              ),
                              GestureDetector(
                                onTap: () => _handleToggleRevision(order),
                                child: RevisionChip(revision: order.revision),
                              ),
                              if (order.warrantyUntil != null)
                                WsWarrantyBadge(
                                  label: order.inWarranty
                                      ? 'Garantia até ${order.warrantyUntil!.formatDate()}'
                                      : 'Garantia vencida em ${order.warrantyUntil!.formatDate()}',
                                  expired: !order.inWarranty,
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              WsDeviceCodeBadge(
                                code: order.customerDevice.code,
                              ),
                              Text(
                                order.customerDevice.displayName,
                                style: WsTextStyles.h4,
                              ),
                              Text(
                                '· ${order.customer.name}',
                                style: WsTextStyles.body1.copyWith(
                                  color: WsColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          if (order.canUndoClose)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton.icon(
                                onPressed: controller.undoCloseCommand.running
                                    ? null
                                    : controller.undoClose,
                                icon: const Icon(Icons.undo),
                                label: const Text('Desfazer encerramento'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    WsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: WsSpacing.sm,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Dados da OS', style: WsTextStyles.h4),
                              if (!order.status.isClosed)
                                TextButton.icon(
                                  onPressed: () =>
                                      _openEditProblemDialog(order),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Editar'),
                                ),
                            ],
                          ),
                          Text('Problema: ${order.problem}'),
                          if (order.observation != null &&
                              order.observation!.isNotEmpty)
                            Text('Observações: ${order.observation}'),
                          Text('Entrada: ${order.entryDate.formatDateTime()}'),
                          if (order.departureDate != null)
                            Text(
                              'Saída: ${order.departureDate!.formatDateTime()}',
                            ),
                          Text('Garantia: ${order.warrantyDays ?? 0} dias'),
                        ],
                      ),
                    ),
                    WsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: WsSpacing.sm,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Pagamentos', style: WsTextStyles.h4),
                              if (order.revision)
                                Text(
                                  'Revisão: pagamento desabilitado',
                                  style: WsTextStyles.caption.copyWith(
                                    color: WsColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            'Total: ${order.totalCharged.toBrCurrency} · Pago: ${order.totalPaid.toBrCurrency} · Restante: ${order.remainingValue.toBrCurrency}',
                          ),
                          for (final p in order.payments)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${p.paymentValue.toBrCurrency} · ${p.paymentType}',
                              ),
                              subtitle: Text(p.paymentDate.formatDateTime()),
                            ),
                        ],
                      ),
                    ),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          label: Text(
                            'Contatos (${order.customerContacts.length})',
                          ),
                        ),
                        ButtonSegment(
                          value: 1,
                          label: Text(
                            'Histórico do Aparelho (${order.otherOrdersOfSameDevice.length})',
                          ),
                        ),
                        ButtonSegment(
                          value: 2,
                          label: Text(
                            'Outros Aparelhos (${order.otherCustomerDevices.length})',
                          ),
                        ),
                      ],
                      selected: {_selectedTab},
                      onSelectionChanged: (s) =>
                          setState(() => _selectedTab = s.first),
                    ),
                    if (_selectedTab == 0)
                      WsCard(
                        child: order.customerContacts.isEmpty
                            ? const Text('Nenhum contato registrado.')
                            : Column(
                                spacing: WsSpacing.sm,
                                children: [
                                  for (final c in order.customerContacts)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(c.conversation ?? 'Contato'),
                                      subtitle: Text(
                                        c.lastContact.formatDateTime(),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    if (_selectedTab == 1)
                      Column(
                        spacing: WsSpacing.sm,
                        children: [
                          if (order.otherOrdersOfSameDevice.isEmpty)
                            const WsCard(
                              child: Text('Nenhuma outra OS neste aparelho.'),
                            )
                          else
                            for (final other in order.otherOrdersOfSameDevice)
                              OrderStatusStripeCard.fromSummary(
                                order: other,
                                semanticsId:
                                    'orderDetails.historyOrder.${other.id}',
                                onTap: () =>
                                    WsNavigator.pushServiceOrderDetails(
                                      context,
                                      other.id,
                                    ),
                              ),
                        ],
                      ),
                    if (_selectedTab == 2)
                      WsCard(
                        child: order.otherCustomerDevices.isEmpty
                            ? const Text(
                                'Nenhum outro aparelho cadastrado para este cliente.',
                              )
                            : Column(
                                spacing: WsSpacing.sm,
                                children: [
                                  for (final d in order.otherCustomerDevices)
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: WsDeviceCodeBadge(code: d.code),
                                      title: Text(d.displayName),
                                      subtitle: d.label != null
                                          ? Text(d.label!)
                                          : null,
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
      ),
    );
  }
}
