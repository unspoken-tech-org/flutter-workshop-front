import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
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
    List<String> catalog = const [],
  }) {
    // O catálogo vem por parâmetro: o `Provider<OrderDetailsCatalog>` nasce
    // dentro do `build` da página, então um `read` com o contexto do `State`
    // dela lançava `ProviderNotFoundException` antes do `showDialog`.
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
    final suggestions = _catalog
        .where(
          (item) =>
              !_selected.any((s) => s.toLowerCase() == item.toLowerCase()),
        )
        .take(5)
        .toList();

    return WsDialog(
      title: 'Editar acessórios',
      subtitle:
          '${orderCodeLabel(widget.orderId)} · Itens deixados com o aparelho',
      icon: Icons.inventory_2_outlined,
      tone: WsDialogTone.primary,
      size: WsDialogSize.md,
      semanticsPrefix: 'orderDetails.accessoriesDialog',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text(
                'Adicionar acessório',
                style: WsTextStyles.fieldLabel.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              SearchableDropdownFormField<_AccessoryOption>(
                semanticsIdentifier: 'orderDetails.accessoriesDialog.search',
                hintText: 'Pesquisar no catálogo ou digitar para cadastrar...',
                clearOnAccept: true,
                getId: (item) => item.id,
                getName: (item) => item.displayLabel,
                getSemanticsKey: (item) => CatalogNameKey.of(item.value),
                createLabel: 'Criar novo acessório',
                onCreate: _addAccessory,
                canCreate: (query) =>
                    !_selected.any((item) => isSameCatalogName(item, query)),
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
                    if (lower.isEmpty || item.toLowerCase().contains(lower)) {
                      matches.add(
                        _AccessoryOption(
                          id: i + 1,
                          displayLabel: item,
                          value: item,
                        ),
                      );
                    }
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
                style: WsTextStyles.badge.copyWith(
                  letterSpacing: 0.6,
                  color: WsColors.textMuted,
                ),
              ),
              if (_selected.isEmpty)
                WsDialogCallout(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Nenhum acessório selecionado.',
                    style: WsTextStyles.bodySmall.copyWith(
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
                          // Exibição com inicial maiúscula; o valor salvo
                          // continua exatamente como cadastrado.
                          item.capitalizeFirst,
                          style: WsTextStyles.bodySmall.copyWith(
                            fontWeight: FontWeight.w500,
                            color: WsColors.primaryDark,
                          ),
                        ),
                        backgroundColor: WsColors.primaryTint,
                        side: const BorderSide(color: WsColors.primaryBorder),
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
                Text(
                  'SUGESTÕES RÁPIDAS',
                  style: WsTextStyles.badge.copyWith(
                    letterSpacing: 0.6,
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
                          suggestion.capitalizeFirst,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        backgroundColor: WsColors.surfaceSubtle,
                        side: const BorderSide(color: WsColors.border),
                        onPressed: () => _addAccessory(suggestion),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.accessoriesDialog.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Salvar acessórios',
        icon: Icons.save_outlined,
        semanticsIdentifier: 'orderDetails.accessoriesDialog.save',
        onPressed: () => Navigator.of(context).pop(_selected),
      ),
      onClose: () => Navigator.of(context).pop(),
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
