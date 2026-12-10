import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/repair_cycle_metrics.dart';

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
        : 'A OS de origem (#${origin.orderId}) não tinha garantia. Marcar como revisão mesmo assim?';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WsDialog(
        title: 'Marcar como revisão fora da garantia',
        subtitle: 'OS de origem #${origin.orderId}',
        icon: Icons.warning_amber_rounded,
        semanticsPrefix: 'newOrder.revisionExpiredDialog',
        body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(WsRadius.md),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Text(
                warningMessage,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange.shade900,
                  height: 1.35,
                ),
              ),
            ),
            Text(
              'A nova OS será vinculada à OS #${origin.orderId} e a taxa de orçamento ficará zerada e bloqueada (revisão sem cobrança).',
              style: const TextStyle(
                fontSize: 13,
                color: WsColors.textSecondary,
                height: 1.4,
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
      _selectedAccessories.remove(item);
    });
  }

  void _toggleQuickSuggestion(String item) {
    setState(() {
      if (_selectedAccessories.contains(item)) {
        _selectedAccessories.remove(item);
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

    return WsCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 18,
          children: [
            const Row(
              spacing: 8,
              children: [
                Icon(Icons.assignment_outlined, color: WsColors.primaryDark),
                Expanded(
                  child: Text(
                    'Passo 3 — Dados da Ordem de Serviço',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            SelectedContextBanner(
              customer: widget.customer,
              existingDevice: existing,
              newDeviceDraft: draft,
              onChangeTap: widget.onChangeDeviceOrCustomer,
            ),
            if (widget.operationalAlerts case final alerts?)
              RepairCycleMetrics(alerts: alerts, deviceTypeName: deviceType),
            CustomTextField(
              semanticsIdentifier: 'newOrder.problemInput',
              controller: _problemController,
              headerLabel: 'Defeito relatado pelo cliente *',
              hintText:
                  'Ex: Não liga, faz barulho metálico no mandril e solta faísca',
              maxLines: 3,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Descreva o defeito relatado'
                  : null,
            ),
            _AccessoriesSelectorSection(
              deviceType: deviceType,
              contextualSuggestions: contextualSuggestions,
              registeredAccessories: _registeredAccessories,
              selectedAccessories: _selectedAccessories,
              onToggleSuggestion: _toggleQuickSuggestion,
              onAddAccessory: _addAccessory,
              onRemoveAccessory: _removeAccessory,
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 560;
                final warrantyField = CustomTextField(
                  semanticsIdentifier: 'newOrder.warrantyDaysInput',
                  controller: _warrantyDaysController,
                  headerLabel: 'Prazo de garantia (dias) *',
                  hintText: '90',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  icon: Icons.verified_user_outlined,
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed < 0) {
                      return 'Informe um número válido de dias';
                    }
                    return null;
                  },
                );
                final urgencyBox = Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: WsColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: _SwitchOptionTile(
                    title: 'Urgência',
                    subtitle: 'Priorizar atendimento na bancada.',
                    trailingLeading: UrgencyChip(hasUrgency: _hasUrgency),
                    value: _hasUrgency,
                    semanticsIdentifier: 'newOrder.urgencySwitch',
                    onChanged: (v) => setState(() => _hasUrgency = v),
                  ),
                );

                if (isCompact) {
                  return Column(
                    spacing: 14,
                    children: [warrantyField, urgencyBox],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 16,
                  children: [
                    Expanded(child: warrantyField),
                    Expanded(child: urgencyBox),
                  ],
                );
              },
            ),
            if (originOrder != null)
              _RevisionWarrantySection(
                originOrder: originOrder,
                isRevision: _isRevision,
                onChanged: _handleRevisionToggle,
              ),
            CustomTextField(
              semanticsIdentifier: 'newOrder.orderNotesInput',
              controller: _notesController,
              headerLabel: 'Observações internas da OS (opcional)',
              hintText: 'Ex: Cliente pediu para ligar antes de trocar peças',
              maxLines: 2,
            ),
            if (!_isRevision)
              CustomTextField(
                semanticsIdentifier: 'newOrder.inspectionFeeInput',
                controller: _inspectionFeeController,
                headerLabel: 'Taxa de Orçamento (opcional)',
                hintText:
                    'Opcional — ex: R\$ 35,00 (deixe vazio se não houver)',
                icon: Icons.attach_money,
                keyboardType: TextInputType.number,
                inputFormatters: [CurrencyInputFormatter()],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  const CustomTextField(
                    key: ValueKey('revisionFeeBlocked'),
                    semanticsIdentifier: 'newOrder.inspectionFeeBlockedInput',
                    value: 'R\$ 0,00',
                    readOnly: true,
                    enabled: false,
                    headerLabel: 'Taxa de Orçamento',
                    icon: Icons.attach_money,
                  ),
                  Text(
                    'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ?widget.notificationSection,
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                identifier: 'newOrder.submitOrderButton',
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Text(
                    'Abrir OS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccessoriesSelectorSection extends StatelessWidget {
  final String deviceType;
  final List<String> contextualSuggestions;
  final List<String> registeredAccessories;
  final List<String> selectedAccessories;
  final void Function(String item) onToggleSuggestion;
  final void Function(String item) onAddAccessory;
  final void Function(String item) onRemoveAccessory;

  const _AccessoriesSelectorSection({
    required this.deviceType,
    required this.contextualSuggestions,
    required this.registeredAccessories,
    required this.selectedAccessories,
    required this.onToggleSuggestion,
    required this.onAddAccessory,
    required this.onRemoveAccessory,
  });

  @override
  Widget build(BuildContext context) {
    final extraSelected = selectedAccessories
        .where((item) => !contextualSuggestions.contains(item))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          deviceType.isNotEmpty
              ? 'Acessórios entregues com o aparelho (sugestões para $deviceType)'
              : 'Acessórios entregues com o aparelho',
          style: const TextStyle(
            color: WsColors.textPrimary,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...contextualSuggestions.map((item) {
              final selected = selectedAccessories.contains(item);
              return Semantics(
                identifier: 'newOrder.accessoryChip.$item',
                child: FilterChip(
                  // Exibição com inicial maiúscula; o valor enviado continua
                  // exatamente como cadastrado.
                  label: Text(item.capitalizeFirst),
                  selected: selected,
                  selectedColor: WsColors.primaryTint,
                  onSelected: (_) => onToggleSuggestion(item),
                ),
              );
            }),
            ...extraSelected.map(
              (item) => Semantics(
                identifier: 'newOrder.selectedAccessory.$item',
                child: InputChip(
                  label: Text(item.capitalizeFirst),
                  backgroundColor: WsColors.primaryTint,
                  deleteIconColor: WsColors.primaryDark,
                  onDeleted: () => onRemoveAccessory(item),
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
      hintText: 'Pesquisar acessório cadastrado ou digitar um novo...',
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
          if (selectedAccessories.contains(item)) continue;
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

    final String subtitle;
    if (inWarranty) {
      subtitle =
          'Sugerido automaticamente porque o aparelho está dentro da garantia.';
    } else if (expiresAt != null) {
      subtitle =
          'Garantia da OS #${originOrder.orderId} venceu em ${BrFormat.date(expiresAt)}. Marcar como revisão exige confirmação.';
    } else {
      subtitle =
          'A OS #${originOrder.orderId} não tinha garantia. Marcar como revisão exige confirmação.';
    }

    final Color borderColor;
    if (isRevision && inWarranty) {
      borderColor = Colors.green.shade300;
    } else if (isRevision && !inWarranty) {
      borderColor = const Color(0xFFFCD34D);
    } else {
      borderColor = WsColors.border;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _SwitchOptionTile(
            title: 'Revisão / Retorno em garantia',
            subtitle: subtitle,
            trailingLeading: RevisionChip(revision: isRevision),
            value: isRevision,
            semanticsIdentifier: 'newOrder.revisionSwitch',
            onChanged: onChanged,
          ),
          if (isRevision)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: inWarranty
                    ? Colors.green.shade50
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: inWarranty
                      ? Colors.green.shade200
                      : const Color(0xFFFCD34D),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(
                    Icons.link,
                    size: 18,
                    color: inWarranty
                        ? Colors.green.shade800
                        : Colors.orange.shade900,
                  ),
                  Expanded(
                    child: Text(
                      inWarranty
                          ? 'Vinculada à OS #${originOrder.orderId} — '
                                '${originOrder.serviceSummary} · '
                                '${originOrder.completedAgoLabel} (dentro da garantia)'
                          : expiresAt != null
                          ? 'Vinculada à OS #${originOrder.orderId} — '
                                '${originOrder.serviceSummary} · '
                                'garantia vencida em ${BrFormat.date(expiresAt)}'
                          : 'Vinculada à OS #${originOrder.orderId} — '
                                '${originOrder.serviceSummary} · '
                                'OS de origem sem garantia',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: inWarranty
                            ? Colors.green.shade900
                            : Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    final title = isExisting
        ? '${existingDevice!.apCode} • ${existingDevice!.typeBrandModel}'
        : 'Novo aparelho: ${newDeviceDraft?.type ?? ''} ${newDeviceDraft?.brand ?? ''} ${newDeviceDraft?.model ?? ''}';
    final label = (isExisting ? existingDevice!.label : newDeviceDraft?.label)
        ?.trim();
    // Identificação é opcional: sem ela, a linha some em vez de ficar vazia.
    final subtitle = label == null || label.isEmpty
        ? null
        : 'Identificação: $label';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.primaryTint.withAlpha(90),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 520;
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                'Cliente: ${customer.name} (${customer.phone})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (existingDevice?.isOriginWithinWarranty ?? false)
                    const WsWarrantyBadge(),
                ],
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: WsColors.textSecondary,
                  ),
                ),
            ],
          );

          final changeButton = Semantics(
            identifier: 'newOrder.changeCustomerOrDevice',
            child: OutlinedButton.icon(
              onPressed: onChangeTap,
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: const Text('Trocar'),
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [info, changeButton],
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: info),
              const SizedBox(width: 12),
              changeButton,
            ],
          );
        },
      ),
    );
  }
}

class _SwitchOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget trailingLeading;
  final bool value;
  final String semanticsIdentifier;
  final void Function(bool value) onChanged;

  const _SwitchOptionTile({
    required this.title,
    required this.subtitle,
    required this.trailingLeading,
    required this.value,
    required this.semanticsIdentifier,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Row(
                spacing: 8,
                children: [
                  trailingLeading,
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          identifier: semanticsIdentifier,
          child: Switch(
            thumbColor: WidgetStateProperty.all(Colors.white),
            activeTrackColor: Colors.black87,
            trackOutlineColor: WidgetStateProperty.all(
              value ? Colors.black87 : Colors.blueGrey.shade100,
            ),
            trackColor: WidgetStateProperty.all(
              value ? Colors.black87 : Colors.blueGrey.shade100,
            ),
            hoverColor: Colors.transparent,
            activeThumbColor: Colors.white,
            inactiveTrackColor: Colors.blueGrey.shade100,
            value: value,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
