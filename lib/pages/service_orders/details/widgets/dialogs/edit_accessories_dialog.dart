import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';

/// A16 / Decisão 12: modal de edição de acessórios deixados na OS,
/// usando combobox pesquisável com cadastro de novo item e chips removíveis.
class EditAccessoriesDialog extends StatefulWidget {
  final int orderId;
  final List<String> initialAccessories;

  final List<String> catalog;

  const EditAccessoriesDialog({
    this.catalog = const [],
    super.key,
    required this.orderId,
    required this.initialAccessories,
  });

  static Future<List<String>?> show(
    BuildContext context, {
    required int orderId,
    required List<String> initialAccessories,
  }) {
    final catalog = context.read<OrderDetailsCatalog>().accessories;
    return showDialog<List<String>>(
      context: context,
      builder: (_) => EditAccessoriesDialog(
        catalog: catalog,
        orderId: orderId,
        initialAccessories: initialAccessories,
      ),
    );
  }

  @override
  State<EditAccessoriesDialog> createState() => _EditAccessoriesDialogState();
}

class _EditAccessoriesDialogState extends State<EditAccessoriesDialog> {
  late final List<String> _selected;
  late final List<String> _catalog;

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialAccessories);
    _catalog = List<String>.from(widget.catalog);
    for (final item in _selected) {
      if (!_catalog.any((c) => c.toLowerCase() == item.toLowerCase())) {
        _catalog.add(item);
      }
    }
  }

  void _addAccessory(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final alreadySelected = _selected.any(
      (a) => a.toLowerCase() == trimmed.toLowerCase(),
    );
    if (alreadySelected) return;
    setState(() {
      _selected.add(trimmed);
      if (!_catalog.any((c) => c.toLowerCase() == trimmed.toLowerCase())) {
        _catalog.add(trimmed);
      }
    });
  }

  void _removeAccessory(String item) {
    setState(() {
      _selected.remove(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final suggestions = _catalog
        .where(
          (item) =>
              !_selected.any((s) => s.toLowerCase() == item.toLowerCase()),
        )
        .take(5)
        .toList();

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
      ),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 580 ? width : 540),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: WsColors.primaryTint,
                    foregroundColor: WsColors.primary,
                    child: Icon(Icons.inventory_2_outlined, size: 22),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          'Editar acessórios',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'OS #${widget.orderId} · Itens deixados com o aparelho',
                          style: const TextStyle(color: WsColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'orderDetails.accessoriesDialog.close',
                    child: IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 6,
                      children: [
                        const Text(
                          'Adicionar acessório',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        SearchableDropdownFormField<_AccessoryOption>(
                          semanticsIdentifier:
                              'orderDetails.accessoriesDialog.search',
                          hintText:
                              'Pesquisar no catálogo ou digitar para cadastrar...',
                          clearOnAccept: true,
                          getId: (item) => item.id,
                          getName: (item) => item.displayLabel,
                          searchFn: (query) async {
                            final trimmed = query.trim();
                            final lower = trimmed.toLowerCase();
                            final matches = <_AccessoryOption>[];

                            for (var i = 0; i < _catalog.length; i++) {
                              final item = _catalog[i];
                              final isSelected = _selected.any(
                                (s) => s.toLowerCase() == item.toLowerCase(),
                              );
                              if (isSelected) continue;
                              if (lower.isEmpty ||
                                  item.toLowerCase().contains(lower)) {
                                matches.add(
                                  _AccessoryOption(
                                    id: i + 1,
                                    displayLabel: item,
                                    value: item,
                                  ),
                                );
                              }
                            }

                            final exactExists =
                                _catalog.any((c) => c.toLowerCase() == lower) ||
                                _selected.any((s) => s.toLowerCase() == lower);
                            if (trimmed.isNotEmpty && !exactExists) {
                              matches.add(
                                _AccessoryOption(
                                  id: -1,
                                  displayLabel: 'Cadastrar novo: "$trimmed"',
                                  value: trimmed,
                                ),
                              );
                            }
                            return matches;
                          },
                          onAccept: (option) => _addAccessory(option.value),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(
                          'SELECIONADOS (${_selected.length})',
                          style: const TextStyle(
                            fontSize: 11,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textMuted,
                          ),
                        ),
                        if (_selected.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: WsColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(WsRadius.sm),
                              border: Border.all(color: WsColors.border),
                            ),
                            child: const Text(
                              'Nenhum acessório selecionado.',
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: WsColors.textMuted,
                              ),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final item in _selected)
                                InputChip(
                                  label: Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: WsColors.primaryDark,
                                    ),
                                  ),
                                  backgroundColor: WsColors.primaryTint,
                                  side: const BorderSide(
                                    color: WsColors.primaryBorder,
                                  ),
                                  deleteIconColor: WsColors.primary,
                                  onDeleted: () => _removeAccessory(item),
                                ),
                            ],
                          ),
                      ],
                    ),
                    if (suggestions.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          const Text(
                            'SUGESTÕES RÁPIDAS',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w600,
                              color: WsColors.textMuted,
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final suggestion in suggestions)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.add,
                                    size: 15,
                                    color: WsColors.primary,
                                  ),
                                  label: Text(
                                    suggestion,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                  backgroundColor: WsColors.surfaceSubtle,
                                  side: const BorderSide(
                                    color: WsColors.border,
                                  ),
                                  onPressed: () => _addAccessory(suggestion),
                                ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  Semantics(
                    identifier: 'orderDetails.accessoriesDialog.cancel',
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'orderDetails.accessoriesDialog.save',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: WsColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(156, 40),
                      ),
                      onPressed: () => Navigator.of(context).pop(_selected),
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Salvar acessórios'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
