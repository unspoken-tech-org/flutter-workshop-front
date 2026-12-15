import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Card de busca de clientes do Stitch: largura total, campo `surface-subtle`
/// com lupa, placeholder e "×" que só aparece quando há texto.
///
/// [onChanged] é chamado com debounce de [debounceTime] ms; o "×" cancela o
/// debounce pendente, limpa o campo e chama [onClear].
class CustomerSearchField extends StatefulWidget {
  final void Function(String) onChanged;
  final void Function() onClear;
  final int debounceTime;

  /// Layout compacto do celular (Stitch "Clientes — Mobile"): campo direto
  /// sobre o canvas, sem o card externo do desktop.
  final bool compact;

  const CustomerSearchField({
    super.key,
    required this.onChanged,
    required this.onClear,
    this.debounceTime = 300,
    this.compact = false,
  });

  @override
  State<CustomerSearchField> createState() => CustomerSearchFieldState();
}

class CustomerSearchFieldState extends State<CustomerSearchField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late final Debouncer _debouncer = Debouncer(
    milliseconds: widget.debounceTime,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// Limpa o texto e cancela um debounce pendente (usado pelo "×" e pelo
  /// botão "Limpar busca" do estado sem resultado).
  void clear() {
    _debouncer.cancel();
    _controller.clear();
    _focusNode.requestFocus();
    widget.onClear();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _debouncer.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Widget _input({required bool compact}) {
    final focused = _focusNode.hasFocus;
    final hasText = _controller.text.isNotEmpty;
    final textStyle = compact ? WsTextStyles.bodySm : WsTextStyles.bodyMd;
    final clearButton = hasText
        ? Semantics(
            identifier: 'customersList.searchField.clear',
            button: true,
            child: Tooltip(
              message: 'Limpar busca',
              child: IconButton(
                onPressed: clear,
                icon: const Icon(Symbols.close, size: 18),
                style: IconButton.styleFrom(
                  fixedSize: const Size(28, 28),
                  minimumSize: const Size(28, 28),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: WsColors.textMuted,
                  backgroundColor: compact
                      ? WsColors.surface
                      : WsColors.surfaceHover,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          )
        : SizedBox(width: compact ? 12 : 8);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: focused || compact
            ? WsColors.surface
            : WsColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: focused ? WsColors.primary : WsColors.border,
          width: focused ? 1.5 : 1,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: WsColors.primary.withValues(alpha: 0.15),
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Row(
        spacing: compact ? 8 : 10,
        children: [
          SizedBox(width: compact ? 12 : 4),
          Icon(
            Symbols.search,
            size: compact ? 18 : 20,
            color: WsColors.textMuted,
          ),
          Expanded(
            child: Semantics(
              identifier: 'customersList.searchField',
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: 1,
                style: textStyle.copyWith(color: WsColors.textPrimary),
                cursorColor: WsColors.primary,
                onChanged: (value) {
                  _debouncer.run(() => widget.onChanged(value));
                },
                decoration: InputDecoration(
                  hintText:
                      'Buscar por nome, CPF/CNPJ, telefone, e-mail ou código...',
                  hintStyle: textStyle.copyWith(color: WsColors.textMuted),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    vertical: compact ? 12 : 10,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          clearButton,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _input(compact: true);
    return WsCard(
      padding: const EdgeInsets.all(16),
      child: _input(compact: false),
    );
  }
}
