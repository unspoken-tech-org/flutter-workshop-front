import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';

/// Opção de [WsDropdownFormField] com apresentação rica opcional.
///
/// [semanticsKey] é a chave estável usada no `Semantics.identifier` da opção
/// (`<semanticsIdentifier>.<semanticsKey ?? value>`). Use-a quando `value` não
/// for legível ou estável o bastante para um id (ex.: enums, objetos).
class WsDropdownOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final String? description;
  final bool enabled;
  final String? semanticsKey;

  const WsDropdownOption({
    required this.value,
    required this.label,
    this.icon,
    this.iconColor,
    this.description,
    this.enabled = true,
    this.semanticsKey,
  });
}

/// Dropdown de formulário com valor controlado e opções ricas (ícone, cor e
/// descrição), no visual do Design System.
///
/// Diferente de `DropdownButtonFormField.initialValue`, [value] é a fonte da
/// verdade depois do primeiro build: quando o pai troca [value], a exibição
/// acompanha; quando o usuário seleciona, apenas [onChanged] é chamado. Por
/// isso o dropdown interno usa `value` (controlado) em vez do valor guardado
/// pelo `FormField`, que serve só para validação e estado do formulário.
class WsDropdownFormField<T> extends StatefulWidget {
  /// Valor selecionado. `null` mostra [hintText].
  final T? value;

  final List<WsDropdownOption<T>> items;

  /// Chamado com o valor da opção escolhida. O widget não muda a exibição
  /// sozinho: quem controla precisa refletir a escolha em [value].
  final ValueChanged<T>? onChanged;

  final FormFieldValidator<T>? validator;
  final String? headerLabel;
  final String? hintText;
  final bool enabled;
  final bool isExpanded;
  final int errorMaxLines;

  /// Altura de cada item do menu. Por padrão 64 quando alguma opção tem
  /// [WsDropdownOption.description] (duas linhas) e 48 quando não tem.
  final double? itemHeight;

  /// `Semantics.identifier` (`<page>.<element>`) do gatilho. Cada opção recebe
  /// `<semanticsIdentifier>.<semanticsKey ?? value>`.
  final String? semanticsIdentifier;

  const WsDropdownFormField({
    super.key,
    required this.value,
    required this.items,
    this.onChanged,
    this.validator,
    this.headerLabel,
    this.hintText,
    this.enabled = true,
    this.isExpanded = true,
    this.errorMaxLines = 1,
    this.itemHeight,
    this.semanticsIdentifier,
  });

  @override
  State<WsDropdownFormField<T>> createState() => _WsDropdownFormFieldState<T>();
}

class _WsDropdownFormFieldState<T> extends State<WsDropdownFormField<T>> {
  static const double _itemHeightWithDescription = 64;
  static const double _menuMaxHeight = 320;

  final _fieldKey = GlobalKey<FormFieldState<T>>();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant WsDropdownFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Mantém o estado do FormField (validação/estado do Form) em sincronia com
    // o valor controlado, inclusive quando o pai limpa ou troca a seleção.
    // `didChange` avisa o Form ancestral; chamá-lo dentro do build dispara
    // "setState() called during build", então a sincronização vai para depois
    // do frame (mesmo padrão de `CustomTextField`).
    if (oldWidget.value != widget.value) {
      _syncFieldValueAfterBuild();
    }
  }

  void _syncFieldValueAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final field = _fieldKey.currentState;
      if (field == null || field.value == widget.value) return;
      field.didChange(widget.value);
    });
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasDescription =>
      widget.items.any((item) => (item.description ?? '').isNotEmpty);

  double get _itemHeight =>
      widget.itemHeight ??
      (_hasDescription ? _itemHeightWithDescription : kMinInteractiveDimension);

  WsDropdownOption<T>? get _selectedOption {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return null;
  }

  String? _optionIdentifier(WsDropdownOption<T> option) {
    final identifier = widget.semanticsIdentifier;
    if (identifier == null) return null;
    return '$identifier.${option.semanticsKey ?? option.value}';
  }

  void _handleChanged(FormFieldState<T> field, T value) {
    field.didChange(value);
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final headerLabel = widget.headerLabel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (headerLabel != null) WsFieldLabel(headerLabel),
        FormField<T>(
          key: _fieldKey,
          initialValue: widget.value,
          validator: widget.validator,
          builder: _buildField,
        ),
      ],
    );
  }

  Widget _buildField(FormFieldState<T> field) {
    final selected = _selectedOption;
    return Semantics(
      identifier: widget.semanticsIdentifier,
      child: InputDecorator(
        decoration: _decoration(field.errorText),
        isEmpty: selected == null,
        isFocused: _focusNode.hasFocus,
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: selected?.value,
            items: [for (final option in widget.items) _buildMenuItem(option)],
            selectedItemBuilder: (_) => [
              for (final option in widget.items)
                _WsDropdownOptionContent<T>(option: option, compact: true),
            ],
            onChanged: widget.enabled
                ? (value) {
                    if (value == null) return;
                    _handleChanged(field, value);
                  }
                : null,
            hint: widget.hintText == null
                ? null
                : Text(
                    widget.hintText!,
                    overflow: TextOverflow.ellipsis,
                    style: WsFieldDecoration.hintStyle,
                  ),
            style: DefaultTextStyle.of(
              context,
            ).style.merge(WsFieldDecoration.valueStyle),
            isDense: true,
            isExpanded: widget.isExpanded,
            itemHeight: _itemHeight,
            menuMaxHeight: _menuMaxHeight,
            focusNode: _focusNode,
            dropdownColor: WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            icon: const Icon(Icons.expand_more),
            iconSize: 20,
            iconEnabledColor: WsColors.textMuted,
            iconDisabledColor: WsColors.textMuted,
          ),
        ),
      ),
    );
  }

  DropdownMenuItem<T> _buildMenuItem(WsDropdownOption<T> option) {
    final selected = option.value == widget.value;
    return DropdownMenuItem<T>(
      value: option.value,
      enabled: option.enabled,
      child: Semantics(
        identifier: _optionIdentifier(option),
        child: Row(
          spacing: WsSpacing.sm,
          children: [
            Expanded(child: _WsDropdownOptionContent<T>(option: option)),
            if (selected)
              const Icon(Icons.check, size: 16, color: WsColors.primary),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String? errorText) {
    return WsFieldDecoration.standard(
      errorText: errorText,
      errorMaxLines: widget.errorMaxLines,
      enabled: widget.enabled,
    );
  }
}

/// Conteúdo de uma opção: ícone opcional + rótulo e, no menu, descrição.
///
/// [compact] é usado no gatilho fechado, onde o item precisa caber em uma
/// linha (sem descrição) para o dropdown não crescer em altura.
class _WsDropdownOptionContent<T> extends StatelessWidget {
  final WsDropdownOption<T> option;
  final bool compact;

  const _WsDropdownOptionContent({required this.option, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final enabled = option.enabled;
    final labelStyle = compact
        ? WsTextStyles.body
        : WsTextStyles.body.copyWith(
            color: enabled ? WsColors.textPrimary : WsColors.textMuted,
          );
    final description = option.description;
    final icon = option.icon;
    return Row(
      spacing: WsSpacing.sm,
      children: [
        if (icon != null)
          Icon(
            icon,
            size: 18,
            color: enabled
                ? (option.iconColor ?? WsColors.textSecondary)
                : WsColors.textMuted,
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
              if (!compact &&
                  description != null &&
                  description.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
