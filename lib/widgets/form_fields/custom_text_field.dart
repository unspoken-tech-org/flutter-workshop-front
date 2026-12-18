import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';

class CustomTextField extends StatefulWidget {
  final String? headerLabel;
  final String? fieldLabel;
  final String? value;
  final IconData? icon;
  final TextEditingController? controller;
  final bool readOnly;
  final bool enabled;

  /// Seleciona todo o texto ao receber foco. O padrão da plataforma é `true`
  /// em web/desktop; campos que re-requestam foco com a semântica forçada
  /// selecionavam o texto digitado.
  final bool? selectAllOnFocus;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final String? prefixText;
  final int? maxLines;

  /// Altura de linha do texto; `null` mantém a padrão do campo.
  final StrutStyle? strutStyle;
  final int? maxLength;
  final int? errorMaxLines;
  final String? hintText;
  final String? helperText;
  final TextStyle? helperStyle;
  final int? helperMaxLines;
  final FocusNode? focusNode;
  final Widget? suffixIcon;
  final Color? selectedBorderColor;
  final String? Function(String?)? validator;
  final void Function(String?)? onSave;
  final void Function(String)? onFieldSubmitted;
  final void Function(String)? onChanged;
  final VoidCallback? onTap;

  /// Força o valor em `JetBrains Mono`; `null` (padrão) aplica sozinho em
  /// campos numéricos (CPF/CNPJ, telefone e valores mascarados).
  final bool? monospace;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  const CustomTextField({
    super.key,
    this.semanticsIdentifier,
    this.headerLabel,
    this.fieldLabel,
    this.value,
    this.icon,
    this.controller,
    this.readOnly = false,
    this.enabled = true,
    this.selectAllOnFocus,
    this.inputFormatters,
    this.keyboardType,
    this.prefixText,
    this.hintText,
    this.helperText,
    this.helperStyle,
    this.helperMaxLines = 2,
    this.focusNode,
    this.suffixIcon,
    this.selectedBorderColor,
    this.validator,
    this.onSave,
    this.onFieldSubmitted,
    this.onChanged,
    this.onTap,
    this.monospace,
    this.maxLines = 1,
    this.strutStyle,
    this.maxLength,
    this.errorMaxLines = 1,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  // Controller próprio, de vida longa, usado quando o pai não fornece um.
  // Criar o controller no build apagava o texto digitado a cada rebuild.
  TextEditingController? _internalController;

  TextEditingController get _effectiveController =>
      widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.value);
    }
  }

  @override
  void didUpdateWidget(covariant CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && _internalController == null) {
      _internalController = TextEditingController(text: widget.value);
      return;
    }
    if (widget.controller != null && _internalController != null) {
      _internalController!.dispose();
      _internalController = null;
      return;
    }
    if (_internalController == null) return;

    // Só sobrescreve o texto quando o valor de origem muda ou quando o campo
    // sai do modo de edição (ex.: cancelar); rebuilds comuns preservam o
    // rascunho digitado.
    final valueChanged = widget.value != oldWidget.value;
    final editingEnded = widget.readOnly && !oldWidget.readOnly;
    if (valueChanged || editingEnded) {
      _syncTextAfterBuild();
    }
  }

  // Alterar o texto notifica o TextFormField, que avisa o Form ancestral
  // (setState). Fazer isso dentro de didUpdateWidget dispara
  // "setState() called during build"; por isso a sincronização vai para
  // depois do frame.
  void _syncTextAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = _internalController;
      if (!mounted || controller == null) return;
      final text = widget.value ?? '';
      if (controller.text != text) controller.text = text;
    });
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  bool get _isMonospace {
    final explicit = widget.monospace;
    if (explicit != null) return explicit;
    final keyboard = widget.keyboardType;
    if (keyboard == TextInputType.phone ||
        keyboard == TextInputType.number ||
        keyboard?.index == TextInputType.number.index) {
      return true;
    }
    final formatters = widget.inputFormatters;
    if (formatters == null) return false;
    return formatters.any(
      (formatter) =>
          formatter is CpfCnpjFormatter ||
          formatter is PhoneNumberFormatter ||
          formatter is CurrencyInputFormatter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final headerLabel = widget.headerLabel;
    return KeyboardRevealTarget(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headerLabel != null) WsFieldLabel(headerLabel),
          Semantics(
            identifier: widget.semanticsIdentifier,
            child: TextFormField(
              controller: _effectiveController,
              readOnly: widget.readOnly,
              enabled: widget.enabled,
              selectAllOnFocus: widget.selectAllOnFocus,
              inputFormatters: widget.inputFormatters,
              keyboardType: widget.keyboardType,
              maxLines: widget.maxLines,
              strutStyle: widget.strutStyle,
              maxLength: widget.maxLength,
              focusNode: widget.focusNode,
              validator: widget.validator,
              onSaved: widget.onSave,
              onFieldSubmitted: widget.onFieldSubmitted,
              onChanged: widget.onChanged,
              onTap: widget.onTap,
              decoration:
                  WsFieldDecoration.standard(
                    labelText: widget.fieldLabel,
                    hintText: widget.hintText,
                    helperText: widget.helperText,
                    helperStyle: widget.helperStyle,
                    helperMaxLines: widget.helperMaxLines,
                    suffixIcon: widget.suffixIcon,
                    prefixText: widget.prefixText,
                    prefixIcon: widget.icon != null
                        ? Icon(
                            widget.icon,
                            size: 20,
                            color: WsColors.textSecondary,
                          )
                        : null,
                    errorMaxLines: widget.errorMaxLines ?? 1,
                    enabled: widget.enabled,
                    enabledBorderColor: widget.selectedBorderColor,
                  ).copyWith(
                    hintStyle: _isMonospace
                        ? WsFieldDecoration.monoHintStyle
                        : WsFieldDecoration.hintStyle,
                  ),
              style: _isMonospace
                  ? WsFieldDecoration.monoValueStyle
                  : WsFieldDecoration.valueStyle,
            ),
          ),
        ],
      ),
    );
  }
}
