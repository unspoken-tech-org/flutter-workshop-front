import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/new_order_sheets.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';
import 'package:flutter_workshop_front/widgets/service_order/repair_cycle_metrics.dart';
import 'package:material_symbols_icons/symbols.dart';

class OrderSubmissionPayload {
  final String problem;
  final List<String> accessories;
  final int warrantyDays;
  final bool hasUrgency;
  final bool isRevision;
  final String? originOrderId;
  final String notes;
  final Money? inspectionFee;

  const OrderSubmissionPayload({
    required this.problem,
    required this.accessories,
    required this.warrantyDays,
    required this.hasUrgency,
    required this.isRevision,
    this.originOrderId,
    required this.notes,
    this.inspectionFee,
  });
}

class OrderStepSection extends StatefulWidget {
  final NewOrderCustomer customer;
  final NewOrderDevice? selectedDevice;
  final NewDeviceDraft? newDeviceDraft;

  /// Ciclo médio de reparo por tipo (WORKS-12); `null` esconde o indicador.
  final OperationalAlerts? operationalAlerts;

  final VoidCallback onChangeDeviceOrCustomer;
  final void Function(OrderSubmissionPayload payload) onSubmitOrder;

  /// OS de origem explícita vinda da rota (A13). Quando presente, tem
  /// precedência sobre a última OS entregue do aparelho.
  final int? originOrderId;

  /// Dados da OS de origem explícita, carregados pela página (A13).
  final NewOrderLastOrder? originOrder;

  /// Controles opcionais exibidos logo antes do botão "Abrir OS" (ex.:
  /// confirmação automática por WhatsApp).
  final Widget? notificationSection;

  /// Recebe o detector de digitação dos dados da OS.
  final NewOrderFormGuard? formGuard;

  const OrderStepSection({
    super.key,
    required this.customer,
    required this.selectedDevice,
    required this.newDeviceDraft,
    this.operationalAlerts,
    required this.onChangeDeviceOrCustomer,
    required this.onSubmitOrder,
    this.originOrderId,
    this.originOrder,
    this.notificationSection,
    this.formGuard,
  });

  @override
  State<OrderStepSection> createState() => _OrderStepSectionState();
}

class _OrderStepSectionState extends State<OrderStepSection> {
  final _formKey = GlobalKey<FormState>();
  final _problemController = TextEditingController();
  final _warrantyDaysController = TextEditingController(text: '90');
  final _inspectionFeeController = TextEditingController();
  final _notesController = TextEditingController();

  late final List<String> _registeredAccessories = List<String>.from(
    context.read<NewOrderCatalog>().accessories,
  );
  final List<String> _selectedAccessories = [];
  bool _hasUrgency = false;
  bool _isRevision = false;

  /// Valor de revisão calculado por [_syncWarrantyDefaults]; só difere dele
  /// quando o usuário mexe na revisão.
  bool _defaultRevision = false;
  late final bool Function() _hasInputFn = _hasInput;

  @override
  void initState() {
    super.initState();
    _syncWarrantyDefaults();
    widget.formGuard?.attach(_hasInputFn);
  }

  /// Texto, acessório, urgência ou revisão fora do padrão, ou garantia diferente
  /// do padrão de 90 dias.
  bool _hasInput() =>
      _problemController.text.trim().isNotEmpty ||
      _selectedAccessories.isNotEmpty ||
      _warrantyDaysController.text.trim() != '90' ||
      _inspectionFeeController.text.trim().isNotEmpty ||
      _notesController.text.trim().isNotEmpty ||
      _hasUrgency ||
      _isRevision != _defaultRevision;

  @override
  void didUpdateWidget(covariant OrderStepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDevice?.apCode != oldWidget.selectedDevice?.apCode ||
        widget.originOrderId != oldWidget.originOrderId ||
        widget.originOrder?.orderId != oldWidget.originOrder?.orderId) {
      _syncWarrantyDefaults();
    }
  }

  /// OS de origem da revisão: a explícita da rota (A13) ou, no fluxo normal,
  /// a última OS entregue do aparelho selecionado.
  NewOrderLastOrder? get _origin =>
      widget.originOrder ?? widget.selectedDevice?.effectiveLastDeliveredOrder;

  int? get _originId => widget.originOrderId ?? _origin?.orderId;

  void _syncWarrantyDefaults() {
    final origin = _origin;
    _isRevision = origin != null && origin.isWithinWarranty;
    _defaultRevision = _isRevision;
  }

  Future<void> _handleRevisionToggle(bool nextValue) async {
    if (!nextValue) {
      setState(() => _isRevision = false);
      return;
    }

    final origin = _origin;
    if (origin == null) return;

    if (origin.isWithinWarranty) {
      setState(() => _isRevision = true);
      return;
    }

    final expiresAt = origin.warrantyExpiresAt;
    final warningMessage = expiresAt != null
        ? 'A garantia venceu em ${BrFormat.date(expiresAt)}. Marcar como revisão mesmo assim?'
        : 'A OS de origem (${newOrderOrderCode(origin.orderId)}) não tinha garantia. Marcar como revisão mesmo assim?';

    final bool? confirmed;
    if (MediaQuery.sizeOf(context).width < 800) {
      confirmed = await showNewOrderRevisionExpiredSheet(
        context,
        originCode: newOrderOrderCode(origin.orderId),
        warningMessage: warningMessage,
      );
    } else {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => WsDialog(
          title: 'Marcar como revisão fora da garantia',
          subtitle: 'OS de origem ${newOrderOrderCode(origin.orderId)}',
          icon: Symbols.warning,
          tone: WsDialogTone.warning,
          size: WsDialogSize.md,
          semanticsPrefix: 'newOrder.revisionExpiredDialog',
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              WsDialogCallout(
                tone: WsDialogTone.warning,
                child: Text(
                  warningMessage,
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.warningText,
                  ),
                ),
              ),
              Text(
                'A nova OS será vinculada à ${newOrderOrderCode(origin.orderId)} e a taxa de orçamento ficará zerada e bloqueada (revisão sem cobrança).',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
          secondaryAction: WsDialogAction(
            label: 'Cancelar',
            semanticsIdentifier: 'newOrder.revisionExpiredDialog.cancel',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          primaryAction: WsDialogAction(
            label: 'Marcar mesmo assim',
            semanticsIdentifier: 'newOrder.revisionExpiredDialog.confirm',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
          onClose: () => Navigator.of(dialogContext).pop(false),
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isRevision = confirmed == true);
  }

  @override
  void dispose() {
    widget.formGuard?.detach(_hasInputFn);
    _problemController.dispose();
    _warrantyDaysController.dispose();
    _inspectionFeeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addAccessory(String item) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_registeredAccessories.any(
        (a) => a.toLowerCase() == trimmed.toLowerCase(),
      )) {
        _registeredAccessories.add(trimmed);
      }
      if (!_selectedAccessories.any(
        (a) => a.toLowerCase() == trimmed.toLowerCase(),
      )) {
        _selectedAccessories.add(trimmed);
      }
    });
  }

  void _removeAccessory(String item) {
    setState(() {
      _selectedAccessories.removeWhere(
        (a) => a.toLowerCase() == item.toLowerCase(),
      );
    });
  }

  void _toggleQuickSuggestion(String item) {
    setState(() {
      if (_selectedAccessories.any(
        (a) => a.toLowerCase() == item.toLowerCase(),
      )) {
        _selectedAccessories.removeWhere(
          (a) => a.toLowerCase() == item.toLowerCase(),
        );
      } else {
        _selectedAccessories.add(item);
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final warrantyDays =
        int.tryParse(_warrantyDaysController.text.trim()) ?? 90;
    final origin = _origin;
    final effectiveRevision = _isRevision && origin != null;
    final linkedOrderId = effectiveRevision
        ? (_originId ?? origin.orderId).toString()
        : null;

    widget.onSubmitOrder(
      OrderSubmissionPayload(
        problem: _problemController.text.trim(),
        accessories: List<String>.from(_selectedAccessories),
        warrantyDays: warrantyDays,
        hasUrgency: _hasUrgency,
        isRevision: effectiveRevision,
        originOrderId: linkedOrderId,
        notes: _notesController.text.trim(),
        inspectionFee: effectiveRevision
            ? null
            : Money.tryParseBr(_inspectionFeeController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.selectedDevice;
    final draft = widget.newDeviceDraft;
    final originOrder = _origin;
    final deviceType = existing?.type ?? draft?.type ?? '';
    final contextualSuggestions = context
        .watch<NewOrderCatalog>()
        .suggestionsFor(deviceType);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;
    final isNarrow = isMobile || width < 640;

    final problemField = CustomTextField(
      semanticsIdentifier: 'newOrder.problemInput',
      controller: _problemController,
      headerLabel: 'Defeito relatado pelo cliente *',
      hintText: 'Ex: Não liga, faz barulho metálico no mandril e solta faísca',
      maxLines: 3,
      validator: (v) => (v == null || v.trim().isEmpty)
          ? 'Descreva o defeito relatado'
          : null,
    );
    final accessories = _AccessoriesSelectorSection(
      contextualSuggestions: contextualSuggestions,
      registeredAccessories: _registeredAccessories,
      selectedAccessories: _selectedAccessories,
      onToggleSuggestion: _toggleQuickSuggestion,
      onAddAccessory: _addAccessory,
      onRemoveAccessory: _removeAccessory,
    );
    final warrantyField = CustomTextField(
      semanticsIdentifier: 'newOrder.warrantyDaysInput',
      controller: _warrantyDaysController,
      headerLabel: 'Prazo de garantia (dias) *',
      hintText: '90',
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (v) {
        final parsed = int.tryParse((v ?? '').trim());
        if (parsed == null || parsed < 0) {
          return 'Informe um número válido de dias';
        }
        return null;
      },
    );
    final feeField = _isRevision
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              const CustomTextField(
                key: ValueKey('revisionFeeBlocked'),
                semanticsIdentifier: 'newOrder.inspectionFeeBlockedInput',
                value: '0,00',
                prefixText: 'R\$ ',
                readOnly: true,
                enabled: false,
                headerLabel: 'Taxa de Orçamento',
              ),
              Text(
                'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
                style: WsTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.w400,
                  color: WsColors.textMuted,
                ),
              ),
            ],
          )
        : CustomTextField(
            semanticsIdentifier: 'newOrder.inspectionFeeInput',
            controller: _inspectionFeeController,
            headerLabel: 'Taxa de Orçamento (opcional)',
            hintText: '0,00',
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
          );
    final priority = _PrioritySelector(
      hasUrgency: _hasUrgency,
      onChanged: (value) => setState(() => _hasUrgency = value),
    );
    final notesField = CustomTextField(
      semanticsIdentifier: 'newOrder.orderNotesInput',
      controller: _notesController,
      headerLabel: 'Observações internas da OS (opcional)',
      hintText: 'Ex: Cliente pediu para ligar antes de trocar peças',
      maxLines: 2,
    );
    final revisionSection = originOrder != null
        ? _RevisionWarrantySection(
            originOrder: originOrder,
            isRevision: _isRevision,
            onChanged: _handleRevisionToggle,
          )
        : null;
    final contextBanner = SelectedContextBanner(
      customer: widget.customer,
      existingDevice: existing,
      newDeviceDraft: draft,
      onChangeTap: widget.onChangeDeviceOrCustomer,
    );
    final alerts = widget.operationalAlerts;
    final Widget? repairStrip = alerts == null
        ? null
        : _RepairCycleStrip(alerts: alerts, deviceTypeName: deviceType);

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          contextBanner,
          ?repairStrip,
          WsCard(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  problemField,
                  accessories,
                  warrantyField,
                  priority,
                  notesField,
                  feeField,
                  ?revisionSection,
                  ?widget.notificationSection,
                  Semantics(
                    identifier: 'newOrder.submitOrderButton',
                    button: true,
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        textStyle: WsTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                        iconSize: 18,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Icon(Symbols.check, size: 18),
                          Flexible(child: Text('Abrir OS')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return WsCard(
      padding: EdgeInsets.all(isNarrow ? 20 : 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 20,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  'Dados da Ordem de Serviço',
                  style: WsTextStyles.headlineMd.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                Text(
                  'Registre o defeito relatado, acessórios entregues e prazo de garantia.',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ),
            contextBanner,
            ?repairStrip,
            problemField,
            accessories,
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 620;
                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [warrantyField, feeField],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(child: warrantyField),
                    Expanded(child: feeField),
                  ],
                );
              },
            ),
            priority,
            notesField,
            ?widget.notificationSection,
            ?revisionSection,
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: WsColors.border)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final backButton = Semantics(
                    identifier: 'newOrder.backToStep2',
                    button: true,
                    child: OutlinedButton(
                      onPressed: widget.onChangeDeviceOrCustomer,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Icon(Symbols.arrow_back, size: 16),
                          Flexible(child: Text('Voltar')),
                        ],
                      ),
                    ),
                  );
                  final submitButton = Semantics(
                    identifier: 'newOrder.submitOrderButton',
                    button: true,
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          Icon(Symbols.check, size: 16),
                          Flexible(child: Text('Abrir OS')),
                        ],
                      ),
                    ),
                  );
                  if (constraints.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [backButton, submitButton],
                    );
                  }
                  return Row(
                    children: [backButton, const Spacer(), submitButton],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  final bool hasUrgency;
  final ValueChanged<bool> onChanged;

  const _PrioritySelector({required this.hasUrgency, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 800;
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          'Prioridade da OS',
          style: WsTextStyles.bodyMd.copyWith(
            fontWeight: FontWeight.w500,
            color: WsColors.textPrimary,
          ),
        ),
        Text(
          'Define a ordem de atendimento na bancada.',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
      ],
    );
    final normal = _PriorityOption(
      label: 'Normal',
      icon: Symbols.schedule,
      selected: !hasUrgency,
      semanticsIdentifier: 'newOrder.urgencySwitch.normal',
      onTap: () => onChanged(false),
      fillWidth: isMobile,
    );
    final urgent = _PriorityOption(
      label: 'Urgente',
      icon: Symbols.hourglass_top,
      selected: hasUrgency,
      semanticsIdentifier: 'newOrder.urgencySwitch.urgent',
      onTap: () => onChanged(true),
      fillWidth: isMobile,
    );
    final segmented = Semantics(
      identifier: 'newOrder.urgencySwitch',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: WsColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.border),
        ),
        child: isMobile
            ? Row(
                spacing: 2,
                children: [
                  Expanded(child: normal),
                  Expanded(child: urgent),
                ],
              )
            : Wrap(spacing: 2, runSpacing: 2, children: [normal, urgent]),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [texts, segmented],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [texts, segmented],
            );
          }
          return Row(
            spacing: 16,
            children: [
              Expanded(child: texts),
              segmented,
            ],
          );
        },
      ),
    );
  }
}

class _PriorityOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final String semanticsIdentifier;
  final VoidCallback onTap;
  final bool fillWidth;

  const _PriorityOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.semanticsIdentifier,
    required this.onTap,
    this.fillWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = semanticsIdentifier.endsWith('.urgent');
    final foreground = selected
        ? (isUrgent ? WsColors.danger : WsColors.textPrimary)
        : WsColors.textMuted;
    final background = selected
        ? (isUrgent ? WsColors.dangerTint : WsColors.surface)
        : WsColors.surfaceContainerLow;

    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      selected: selected,
      child: WsTouchTarget(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: fillWidth ? 9 : 6,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(6),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: WsColors.textPrimary.withValues(alpha: 0.08),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: fillWidth
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                spacing: 6,
                children: [
                  Icon(icon, size: 16, color: foreground),
                  Flexible(
                    child: Text(
                      label,
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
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

class _RepairCycleStrip extends StatelessWidget {
  final OperationalAlerts alerts;
  final String deviceTypeName;

  const _RepairCycleStrip({required this.alerts, required this.deviceTypeName});

  @override
  Widget build(BuildContext context) {
    final type = deviceTypeName.trim();
    final displayType = type.capitalizeAllWords;
    final byType = type.isEmpty ? null : alerts.forDeviceType(type);
    final general = RepairCycleMetrics.formatDays(alerts.averageRepairDays);
    final category = RepairCycleMetrics.formatDays(byType?.averageDays);
    final showTypeName = type.isNotEmpty && byType?.averageDays != null;

    final generalPart = Semantics(
      identifier: 'newOrder.repairCycle.general',
      container: true,
      label: 'Geral · $general',
      excludeSemantics: true,
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Geral:',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
          ),
          Text(
            general,
            style: WsTextStyles.monoSm.copyWith(
              fontWeight: FontWeight.w600,
              color: WsColors.textPrimary,
            ),
          ),
        ],
      ),
    );
    final categoryPart = Semantics(
      identifier: 'newOrder.repairCycle.deviceType',
      container: true,
      label: displayType.isEmpty
          ? 'Categoria · $category'
          : '$displayType · $category',
      excludeSemantics: true,
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Categoria:',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
          ),
          if (showTypeName)
            Text(
              displayType,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
          Text(
            category,
            style: WsTextStyles.monoSm.copyWith(
              fontWeight: FontWeight.w600,
              color: WsColors.textPrimary,
            ),
          ),
        ],
      ),
    );

    final isMobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: WsColors.infoTint,
        borderRadius: BorderRadius.circular(
          isMobile ? WsRadius.md : WsRadius.sm,
        ),
        border: Border.all(color: WsColors.info.withValues(alpha: 0.20)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final title = Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const Icon(Symbols.schedule, size: 16, color: WsColors.info),
              Flexible(
                child: Text(
                  'Referência de prazo · Últimos 90 dias',
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w500,
                    color: WsColors.info,
                  ),
                ),
              ),
            ],
          );
          final values = Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              generalPart,
              Text(
                '•',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.borderStrong,
                ),
              ),
              if (type.isNotEmpty)
                categoryPart
              else
                Semantics(
                  identifier: 'newOrder.repairCycle.deviceType',
                  container: true,
                  label: 'Categoria · $category',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Text(
                        'Categoria:',
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                      Text(
                        category,
                        style: WsTextStyles.monoSm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
          if (constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [title, values],
            );
          }
          return Row(
            spacing: 16,
            children: [
              Expanded(child: title),
              values,
            ],
          );
        },
      ),
    );
  }
}

class _AccessoriesSelectorSection extends StatelessWidget {
  final List<String> contextualSuggestions;
  final List<String> registeredAccessories;
  final List<String> selectedAccessories;
  final void Function(String item) onToggleSuggestion;
  final void Function(String item) onAddAccessory;
  final void Function(String item) onRemoveAccessory;

  const _AccessoriesSelectorSection({
    required this.contextualSuggestions,
    required this.registeredAccessories,
    required this.selectedAccessories,
    required this.onToggleSuggestion,
    required this.onAddAccessory,
    required this.onRemoveAccessory,
  });

  bool _isSelected(String item) => selectedAccessories.any(
    (selected) => selected.toLowerCase() == item.toLowerCase(),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          'Acessórios entregues com o aparelho (múltipla seleção)',
          style: WsTextStyles.bodySm.copyWith(
            fontWeight: FontWeight.w500,
            color: WsColors.textPrimary,
          ),
        ),
        if (selectedAccessories.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in selectedAccessories)
                Semantics(
                  identifier: 'newOrder.selectedAccessory.$item',
                  child: InputChip(
                    label: Text(item.capitalizeFirst),
                    onDeleted: () => onRemoveAccessory(item),
                    deleteIcon: const Icon(Symbols.close, size: 14),
                    backgroundColor: WsColors.surface,
                    side: const BorderSide(color: WsColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(WsRadius.xs),
                    ),
                    labelStyle: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        _AccessorySearchCombobox(
          registeredAccessories: registeredAccessories,
          selectedAccessories: selectedAccessories,
          onSelectOrAdd: onAddAccessory,
        ),
        if (contextualSuggestions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: WsTouchTarget.isMobile(context) ? 0 : 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Sugestões:',
                style: WsTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.w500,
                  color: WsColors.textMuted,
                ),
              ),
              for (final item in contextualSuggestions)
                Semantics(
                  identifier: 'newOrder.accessoryChip.$item',
                  button: true,
                  selected: _isSelected(item),
                  child: WsTouchTarget(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        mouseCursor: SystemMouseCursors.click,
                        onTap: () => onToggleSuggestion(item),
                        borderRadius: BorderRadius.circular(WsRadius.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _isSelected(item)
                                ? WsColors.primaryTint
                                : WsColors.surface,
                            borderRadius: BorderRadius.circular(WsRadius.pill),
                            border: Border.all(
                              color: _isSelected(item)
                                  ? WsColors.primaryBorder
                                  : WsColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4,
                            children: [
                              Icon(
                                _isSelected(item) ? Symbols.check : Symbols.add,
                                size: 14,
                                color: _isSelected(item)
                                    ? WsColors.primary
                                    : WsColors.textMuted,
                              ),
                              Text(
                                item.capitalizeFirst,
                                style: WsTextStyles.labelMd.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: _isSelected(item)
                                      ? WsColors.primary
                                      : WsColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _AccessoryOption {
  final int id;
  final String displayLabel;
  final String value;

  const _AccessoryOption({
    required this.id,
    required this.displayLabel,
    required this.value,
  });
}

class _AccessorySearchCombobox extends StatelessWidget {
  final List<String> registeredAccessories;
  final List<String> selectedAccessories;
  final void Function(String item) onSelectOrAdd;

  const _AccessorySearchCombobox({
    required this.registeredAccessories,
    required this.selectedAccessories,
    required this.onSelectOrAdd,
  });

  @override
  Widget build(BuildContext context) {
    return SearchableDropdownFormField<_AccessoryOption>(
      semanticsIdentifier: 'newOrder.accessoryCombobox',
      hintText: 'Buscar ou adicionar acessório...',
      clearOnAccept: true,
      getId: (item) => item.id,
      getName: (item) => item.displayLabel,
      getSemanticsKey: (item) => CatalogNameKey.of(item.value),
      createLabel: 'Criar novo acessório',
      onCreate: onSelectOrAdd,
      canCreate: (query) =>
          !selectedAccessories.any((item) => isSameCatalogName(item, query)),
      searchFn: (query) async {
        final trimmed = query.trim();
        final lowerQuery = trimmed.toLowerCase();
        final matches = <_AccessoryOption>[];

        for (var i = 0; i < registeredAccessories.length; i++) {
          final item = registeredAccessories[i];
          if (selectedAccessories.any(
            (selected) => selected.toLowerCase() == item.toLowerCase(),
          )) {
            continue;
          }
          if (lowerQuery.isEmpty || item.toLowerCase().contains(lowerQuery)) {
            matches.add(
              _AccessoryOption(id: i + 1, displayLabel: item, value: item),
            );
          }
        }

        return matches;
      },
      onAccept: (option) => onSelectOrAdd(option.value),
    );
  }
}

class _RevisionWarrantySection extends StatelessWidget {
  final NewOrderLastOrder originOrder;
  final bool isRevision;
  final void Function(bool value) onChanged;

  const _RevisionWarrantySection({
    required this.originOrder,
    required this.isRevision,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final inWarranty = originOrder.isWithinWarranty;
    final expiresAt = originOrder.warrantyExpiresAt;
    final originCode = newOrderOrderCode(originOrder.orderId);

    final String subtitle;
    if (inWarranty) {
      subtitle =
          'Sugerido automaticamente porque o aparelho está dentro da garantia.';
    } else if (expiresAt != null) {
      subtitle =
          'Garantia da $originCode venceu em ${BrFormat.date(expiresAt)}. Marcar como revisão exige confirmação.';
    } else {
      subtitle =
          'A $originCode não tinha garantia. Marcar como revisão exige confirmação.';
    }

    final callout = isRevision
        ? Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: inWarranty ? WsColors.violetTint : WsColors.warningTint,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              border: Border.all(
                color: inWarranty
                    ? WsColors.violetBorder
                    : WsColors.warning.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(
                  Symbols.verified_user,
                  size: 16,
                  color: inWarranty ? WsColors.violet : WsColors.warning,
                ),
                Expanded(
                  child: Text(
                    inWarranty
                        ? 'Vinculada à $originCode • '
                              'Garantia ativa até ${BrFormat.date(expiresAt!)} — '
                              'revisão sem cobrança de taxa de orçamento ou serviço'
                        : expiresAt != null
                        ? 'Vinculada à $originCode — '
                              '${originOrder.serviceSummary} · '
                              'garantia vencida em ${BrFormat.date(expiresAt)}'
                        : 'Vinculada à $originCode — '
                              '${originOrder.serviceSummary} · '
                              'OS de origem sem garantia',
                    style: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                      color: inWarranty
                          ? WsColors.violet
                          : WsColors.warningText,
                    ),
                  ),
                ),
              ],
            ),
          )
        : null;

    final isMobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              const Icon(Symbols.history, size: 18, color: WsColors.violet),
              Expanded(
                child: Text(
                  'Esta OS é uma revisão (retorno de garantia)',
                  style: WsTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w500,
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                identifier: 'newOrder.revisionSwitch',
                child: Switch(
                  value: isRevision,
                  onChanged: onChanged,
                  thumbColor: const WidgetStatePropertyAll(WsColors.surface),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? WsColors.violet
                        : WsColors.borderStrong,
                  ),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
          Text(
            subtitle,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          ?callout,
        ],
      ),
    );
  }
}

class SelectedContextBanner extends StatelessWidget {
  final NewOrderCustomer customer;
  final NewOrderDevice? existingDevice;
  final NewDeviceDraft? newDeviceDraft;
  final VoidCallback onChangeTap;

  const SelectedContextBanner({
    super.key,
    required this.customer,
    required this.existingDevice,
    required this.newDeviceDraft,
    required this.onChangeTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExisting = existingDevice != null;
    final label = (isExisting ? existingDevice!.label : newDeviceDraft?.label)
        ?.trim();
    final baseTitle = isExisting
        ? existingDevice!.typeBrandModel
        : [
                newDeviceDraft?.type ?? '',
                newDeviceDraft?.brand ?? '',
                newDeviceDraft?.model ?? '',
              ]
              .where((part) => part.trim().isNotEmpty)
              .join(' ')
              .capitalizeAllWords;
    final title = label != null && label.isNotEmpty
        ? '$baseTitle ($label)'
        : baseTitle;
    final phone = BrFormat.phone(customer.phone);

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(Symbols.person, size: 16, color: WsColors.primary),
            Text(
              'Cliente:',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            Text(
              customer.name,
              style: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w600,
                color: WsColors.textPrimary,
              ),
            ),
            if (phone.isNotEmpty)
              Text(
                phone,
                style: WsTextStyles.monoSm.copyWith(color: WsColors.textMuted),
              ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(Symbols.devices, size: 16, color: WsColors.primary),
            Text(
              'Aparelho:',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            if (isExisting) WsDeviceCodeBadge(code: existingDevice!.apCode),
            Text(
              title,
              style: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w600,
                color: WsColors.textPrimary,
              ),
            ),
            if (existingDevice?.isOriginWithinWarranty ?? false)
              const WsWarrantyBadge(),
          ],
        ),
      ],
    );

    final changeButton = Semantics(
      identifier: 'newOrder.changeCustomerOrDevice',
      button: true,
      child: OutlinedButton.icon(
        onPressed: onChangeTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          iconSize: 16,
          textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
        ).touchSafe(context),
        icon: const Icon(Symbols.swap_horiz, size: 16),
        label: const Text('Trocar'),
      ),
    );

    final isMobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: isMobile ? WsColors.surface : WsColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isMobile) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(child: info),
                changeButton,
              ],
            );
          }
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [info, changeButton],
            );
          }
          return Row(
            spacing: 12,
            children: [
              Expanded(child: info),
              changeButton,
            ],
          );
        },
      ),
    );
  }
}

/// Confirmação automática por WhatsApp no visual do Stitch (switch + telefone),
/// com os mesmos identifiers e mensagens do controle compartilhado.
class WhatsAppNotificationSection extends StatelessWidget {
  final String title;
  final bool notify;
  final ValueChanged<bool> onNotifyChanged;
  final List<CustomerPhones> phones;
  final int? selectedPhoneId;
  final ValueChanged<int?> onPhoneChanged;
  final List<String> blockedReasons;

  const WhatsAppNotificationSection({
    super.key,
    required this.title,
    required this.notify,
    required this.onNotifyChanged,
    required this.phones,
    required this.selectedPhoneId,
    required this.onPhoneChanged,
    this.blockedReasons = const [],
  });

  bool get _enabled => blockedReasons.isEmpty;

  @override
  Widget build(BuildContext context) {
    final options = phones.isEmpty
        ? const [
            WsDropdownOption<int>(
              value: notifyMainPhoneSentinel,
              label: 'Telefone principal',
              semanticsKey: 'main',
            ),
          ]
        : [
            for (final phone in phones)
              WsDropdownOption<int>(
                value: phone.id,
                label: NotifyCustomerControls.phoneLabel(phone),
                semanticsKey: '${phone.id}',
              ),
          ];
    final selected = phones.isEmpty
        ? notifyMainPhoneSentinel
        : (selectedPhoneId ?? defaultNotifyPhoneId(phones));
    final isMobile = MediaQuery.sizeOf(context).width < 800;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              const Icon(Symbols.chat, size: 18, color: WsColors.success),
              Expanded(
                child: Text(
                  title,
                  style: WsTextStyles.bodyMd.copyWith(
                    fontWeight: FontWeight.w500,
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                identifier: 'newOrder.notifyCustomer',
                child: Switch(
                  value: _enabled && notify,
                  onChanged: _enabled
                      ? (value) => onNotifyChanged(value)
                      : null,
                ),
              ),
            ],
          ),
          if (!_enabled)
            Semantics(
              identifier: 'newOrder.notifyBlocked',
              container: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: WsColors.warningTint,
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                  border: Border.all(
                    color: WsColors.warning.withValues(alpha: 0.20),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Symbols.info,
                        size: 16,
                        color: WsColors.warning,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          for (final reason in blockedReasons)
                            Text(
                              reason,
                              style: WsTextStyles.bodySm.copyWith(
                                color: WsColors.warning,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_enabled && notify) ...[
            const Divider(height: 1, thickness: 1, color: WsColors.border),
            WsDropdownFormField<int>(
              semanticsIdentifier: 'newOrder.notifyPhone',
              headerLabel: 'Telefone que recebe a mensagem',
              value: selected,
              items: options,
              onChanged: (value) => onPhoneChanged(
                value == notifyMainPhoneSentinel ? null : value,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
