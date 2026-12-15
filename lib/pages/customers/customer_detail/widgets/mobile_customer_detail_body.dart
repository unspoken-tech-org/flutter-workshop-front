import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_header_card.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Layout mobile (< 800px) de Detalhe do Cliente (Stitch "Detalhe do Cliente
/// — Mobile"): ficha do cliente compacta com edição inline, aparelhos
/// empilhados e rodapé fixo ("Nova OS" ou Cancelar/Salvar alterações).
///
/// O layout desktop (>= 800px) continua no arquivo da página.
class MobileCustomerDetailBody extends StatefulWidget {
  final CustomerModel customer;
  final int customerId;
  final int physicalDeviceCount;
  final int totalOrdersCount;
  final CustomerDevicesController devicesController;
  final bool isSaving;
  final Future<bool> Function(InputCustomer input) onSaveCustomer;
  final VoidCallback onNewOrder;

  const MobileCustomerDetailBody({
    super.key,
    required this.customer,
    required this.customerId,
    required this.physicalDeviceCount,
    required this.totalOrdersCount,
    required this.devicesController,
    required this.isSaving,
    required this.onSaveCustomer,
    required this.onNewOrder,
  });

  @override
  State<MobileCustomerDetailBody> createState() =>
      _MobileCustomerDetailBodyState();
}

class _MobileCustomerDetailBodyState extends State<MobileCustomerDetailBody> {
  final GlobalKey<CustomerHeaderCardState> _headerKey =
      GlobalKey<CustomerHeaderCardState>();
  final ScrollController _scrollController = ScrollController();
  bool _isEditing = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _handleEditingChanged(bool editing) {
    if (!mounted || _isEditing == editing) return;
    setState(() => _isEditing = editing);
    if (editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(0);
      });
    }
  }

  void _cancelEditing() {
    _headerKey.currentState?.cancelEditing();
  }

  void _saveEditing() {
    final headerState = _headerKey.currentState;
    if (headerState == null) return;
    unawaited(headerState.saveEditing());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: KeyboardRevealScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 20,
              children: [
                CustomerHeaderCard(
                  key: _headerKey,
                  compact: true,
                  customer: widget.customer,
                  physicalDeviceCount: widget.physicalDeviceCount,
                  totalOrdersCount: widget.totalOrdersCount,
                  isSaving: widget.isSaving,
                  onSaveCustomer: widget.onSaveCustomer,
                  onEditingChanged: _handleEditingChanged,
                ),
                CustomerDevicesSection(
                  customerId: widget.customerId,
                  controller: widget.devicesController,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
        _MobileDetailFooter(
          isEditing: _isEditing,
          isSaving: widget.isSaving,
          onNewOrder: widget.onNewOrder,
          onCancel: _cancelEditing,
          onSave: _saveEditing,
        ),
      ],
    );
  }
}

class _MobileDetailFooter extends StatelessWidget {
  final bool isEditing;
  final bool isSaving;
  final VoidCallback onNewOrder;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _MobileDetailFooter({
    required this.isEditing,
    required this.isSaving,
    required this.onNewOrder,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: isEditing ? _editActions() : _newOrderAction(),
        ),
      ),
    );
  }

  Widget _newOrderAction() {
    return Semantics(
      identifier: 'customerDetail.newOrderButton',
      button: true,
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onNewOrder,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: WsTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: const Icon(Symbols.add, size: 20),
          label: const Text('Nova OS'),
        ),
      ),
    );
  }

  Widget _editActions() {
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: Semantics(
            identifier: 'customerDetail.cancelEditCustomer',
            button: true,
            child: OutlinedButton(
              onPressed: isSaving ? null : onCancel,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: WsTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                ),
              ),
              child: const Text(
                'Cancelar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            identifier: 'customerDetail.saveEditCustomer',
            button: true,
            child: FilledButton.icon(
              onPressed: isSaving ? null : onSave,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: WsTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                ),
              ),
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : const Icon(Symbols.check, size: 18),
              label: const Text(
                'Salvar alterações',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
