import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class CustomerStepSection extends StatefulWidget {
  final MockCustomer? selectedCustomer;
  final bool isQuickRegister;
  final void Function(MockCustomer customer) onSelectCustomer;
  final void Function(bool quickRegister) onToggleQuickRegister;
  final void Function(MockCustomer createdCustomer) onCreateQuickCustomer;

  const CustomerStepSection({
    super.key,
    required this.selectedCustomer,
    required this.isQuickRegister,
    required this.onSelectCustomer,
    required this.onToggleQuickRegister,
    required this.onCreateQuickCustomer,
  });

  @override
  State<CustomerStepSection> createState() => _CustomerStepSectionState();
}

class _CustomerStepSectionState extends State<CustomerStepSection> {
  final _searchController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _documentController = TextEditingController();
  final _notesController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _documentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submitQuickCustomer() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final customer = MockCustomer(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      document: _documentController.text.trim().isEmpty
          ? null
          : _documentController.text.trim(),
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );
    widget.onCreateQuickCustomer(customer);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = NewOrderMockData.customers.where((c) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          (c.document?.toLowerCase().contains(q) ?? false);
    }).toList();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;
              const titleRow = Row(
                spacing: 8,
                children: [
                  Icon(Icons.person_outline),
                  Expanded(
                    child: Text(
                      'Passo 1 — Selecionar ou Cadastrar Cliente',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              );
              final toggleBtn = Semantics(
                identifier: 'proto.newOrder.toggleQuickCustomer',
                child: OutlinedButton.icon(
                  onPressed: () =>
                      widget.onToggleQuickRegister(!widget.isQuickRegister),
                  icon: Icon(
                    widget.isQuickRegister
                        ? Icons.people_outline
                        : Icons.person_add_alt_1_outlined,
                    size: 18,
                  ),
                  label: Text(
                    widget.isQuickRegister
                        ? 'Selecionar existente'
                        : 'Cadastro rápido de cliente',
                  ),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [titleRow, toggleBtn],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(child: titleRow),
                  toggleBtn,
                ],
              );
            },
          ),
          if (!widget.isQuickRegister) ...[
            CustomTextField(
              semanticsIdentifier: 'proto.newOrder.customerSearch',
              controller: _searchController,
              hintText: 'Filtrar por nome, telefone ou CPF/CNPJ...',
              icon: Icons.search,
              onChanged: (value) => setState(() => _query = value),
            ),
            Column(
              spacing: 10,
              children: filtered
                  .map(
                    (customer) => _CustomerOptionCard(
                      customer: customer,
                      isSelected: widget.selectedCustomer?.id == customer.id,
                      onTap: () => widget.onSelectCustomer(customer),
                    ),
                  )
                  .toList(),
            ),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nenhum cliente encontrado para "$_query". Use "Cadastro rápido de cliente".',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ),
          ] else ...[
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  CustomTextField(
                    semanticsIdentifier: 'proto.newOrder.quickCustomerName',
                    controller: _nameController,
                    headerLabel: 'Nome completo / Razão social *',
                    hintText: 'Ex: João Pedro Almeida',
                    icon: Icons.person_outline,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome do cliente'
                        : null,
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 520;
                      final phoneField = CustomTextField(
                        semanticsIdentifier:
                            'proto.newOrder.quickCustomerPhone',
                        controller: _phoneController,
                        headerLabel: 'Telefone / WhatsApp *',
                        hintText: '(11) 99999-9999',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe o telefone'
                            : null,
                      );
                      final docField = CustomTextField(
                        semanticsIdentifier: 'proto.newOrder.quickCustomerDoc',
                        controller: _documentController,
                        headerLabel: 'CPF / CNPJ (opcional)',
                        hintText: '000.000.000-00',
                        icon: Icons.badge_outlined,
                      );

                      if (isCompact) {
                        return Column(
                          spacing: 14,
                          children: [phoneField, docField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 14,
                        children: [
                          Expanded(child: phoneField),
                          Expanded(child: docField),
                        ],
                      );
                    },
                  ),
                  CustomTextField(
                    semanticsIdentifier: 'proto.newOrder.quickCustomerNotes',
                    controller: _notesController,
                    headerLabel: 'Observação do cliente (opcional)',
                    hintText: 'Ex: Prefere contato via WhatsApp',
                    maxLines: 2,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      identifier: 'proto.newOrder.quickCustomerSubmit',
                      child: ElevatedButton.icon(
                        onPressed: _submitQuickCustomer,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black87,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('Salvar cliente e avançar'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerOptionCard extends StatelessWidget {
  final MockCustomer customer;
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomerOptionCard({
    required this.customer,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final devicesCount = NewOrderMockData.devicesForCustomer(
      customer.id,
    ).length;

    return Semantics(
      identifier: 'proto.newOrder.customerCard.${customer.id}',
      child: HoverableCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        color: isSelected ? WsColors.primaryTint.withAlpha(90) : Colors.white,
        borderSide: BorderSide(
          color: isSelected ? WsColors.primary : const Color(0xFFE0E0E0),
          width: isSelected ? 1.5 : 1,
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: isSelected
                  ? WsColors.primaryDark
                  : Colors.grey.shade200,
              foregroundColor: isSelected ? Colors.white : Colors.black87,
              child: Text(customer.name.substring(0, 1).toUpperCase()),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    customer.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        customer.phone,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      if (customer.document != null)
                        Text(
                          customer.document!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                  if (customer.notes != null)
                    Text(
                      customer.notes!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$devicesCount aparelho${devicesCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.black54),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
