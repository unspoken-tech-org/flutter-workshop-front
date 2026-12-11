import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Barra de busca padrão do Design System: cápsula com sombra sutil, lupa,
/// limpar `X` e badge inline opcional.
///
/// [onChanged] é chamado com debounce de [debounceTime] ms; limpar cancela o
/// debounce pendente e chama [onClear].
class WsSearchBarWidget extends StatefulWidget {
  /// Texto de dica exibido com o campo vazio.
  final String labelText;
  final void Function(String)? onChanged;
  final void Function()? onClear;
  final int debounceTime;

  /// Foco do campo, para a tela focar a busca (ex.: ao voltar de outra
  /// tela). Sem ele, o widget cria e descarta o próprio.
  final FocusNode? focusNode;

  /// Avisa quando o campo ganha ou perde o foco (ex.: para rolar até ele com
  /// o teclado aberto). Opcional: sem ele, o comportamento não muda.
  final ValueChanged<bool>? onFocusChanged;

  /// `Semantics.identifier` of the field (`<page>.search`): several pages
  /// share the same label, and an offstage page stays in the tree.
  final String semanticsIdentifier;

  /// Badge opcional à direita do texto (ex.: filtro ativo).
  final String? badgeLabel;

  /// Cores do badge; padrão é o tint primário.
  final Color badgeBackgroundColor;
  final Color badgeBorderColor;
  final Color badgeTextColor;

  const WsSearchBarWidget({
    super.key,
    required this.labelText,
    required this.onChanged,
    required this.onClear,
    required this.semanticsIdentifier,
    this.debounceTime = 300,
    this.onFocusChanged,
    this.focusNode,
    this.badgeLabel,
    this.badgeBackgroundColor = WsColors.primaryTint,
    this.badgeBorderColor = WsColors.primaryBorder,
    this.badgeTextColor = WsColors.primaryDark,
  });

  @override
  State<WsSearchBarWidget> createState() => _WsSearchBarWidgetState();
}

class _WsSearchBarWidgetState extends State<WsSearchBarWidget> {
  final TextEditingController _searchController = TextEditingController();
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());
  late final Debouncer _debouncer = Debouncer(
    milliseconds: widget.debounceTime,
  );

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    setState(() {});
    widget.onFocusChanged?.call(_focusNode.hasFocus);
  }

  @override
  void didUpdateWidget(WsSearchBarWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChange);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusNode.removeListener(_onFocusChange);
    _ownFocusNode?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleClear() {
    _debouncer.cancel();
    _searchController.clear();
    setState(() {});
    widget.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _focusNode.hasFocus;
    final hasText = _searchController.text.isNotEmpty;
    final badge = widget.badgeLabel;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.only(left: WsSpacing.lg, right: WsSpacing.xs),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(
          color: hasFocus ? WsColors.primary : WsColors.border,
          width: hasFocus ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: hasFocus ? 0.08 : 0.04),
            blurRadius: hasFocus ? 12 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        spacing: WsSpacing.sm,
        children: [
          Icon(
            Icons.search_rounded,
            color: hasFocus ? WsColors.primary : WsColors.textSecondary,
          ),
          Expanded(
            child: Semantics(
              identifier: widget.semanticsIdentifier,
              child: TextField(
                controller: _searchController,
                focusNode: _focusNode,
                style: WsTextStyles.body,
                onChanged: (value) {
                  _debouncer.run(() => widget.onChanged?.call(value));
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: widget.labelText,
                  hintStyle: WsTextStyles.body.copyWith(
                    color: WsColors.textSecondary,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          if (badge != null && badge.isNotEmpty)
            _SearchBadge(
              label: badge,
              backgroundColor: widget.badgeBackgroundColor,
              borderColor: widget.badgeBorderColor,
              textColor: widget.badgeTextColor,
            ),
          if (hasText)
            Semantics(
              identifier: '${widget.semanticsIdentifier}.clear',
              child: IconButton(
                onPressed: _handleClear,
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Limpar busca',
                visualDensity: VisualDensity.compact,
              ),
            )
          else
            const SizedBox(width: WsSpacing.sm),
        ],
      ),
    );
  }
}

class _SearchBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  const _SearchBadge({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.sm,
        vertical: WsSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: borderColor),
      ),
      child: Text(label, style: WsTextStyles.badge.copyWith(color: textColor)),
    );
  }
}
