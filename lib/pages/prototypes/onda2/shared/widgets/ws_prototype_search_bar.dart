import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Reusable capsule search bar ("Busca 1") for Onda 2 prototypes.
class WsPrototypeSearchBar extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final String semanticsIdentifier;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final String? badgeLabel;
  final Color? badgeBackgroundColor;
  final Color? badgeBorderColor;
  final Color? badgeTextColor;

  const WsPrototypeSearchBar({
    super.key,
    this.controller,
    required this.hintText,
    required this.semanticsIdentifier,
    required this.onChanged,
    this.onClear,
    this.badgeLabel,
    this.badgeBackgroundColor,
    this.badgeBorderColor,
    this.badgeTextColor,
  });

  @override
  State<WsPrototypeSearchBar> createState() => _WsPrototypeSearchBarState();
}

class _WsPrototypeSearchBarState extends State<WsPrototypeSearchBar> {
  final FocusNode _focusNode = FocusNode();
  TextEditingController? _internalController;
  bool _hasFocus = false;

  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    _effectiveController.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(covariant WsPrototypeSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onTextChange);
      _effectiveController.addListener(_onTextChange);
    }
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _hasFocus = _focusNode.hasFocus);
    }
  }

  void _onTextChange() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleClear() {
    _effectiveController.clear();
    if (widget.onClear != null) {
      widget.onClear!();
    } else {
      widget.onChanged('');
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _effectiveController.removeListener(_onTextChange);
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _effectiveController.text.isNotEmpty;
    final hasBadge = widget.badgeLabel != null && widget.badgeLabel!.isNotEmpty;

    return Semantics(
      identifier: widget.semanticsIdentifier,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: WsColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: _hasFocus ? WsColors.primary : Colors.grey.shade300,
            width: _hasFocus ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hasFocus ? 0.08 : 0.04),
              blurRadius: _hasFocus ? 12 : 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: _hasFocus ? WsColors.primary : Colors.grey.shade600,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _effectiveController,
                focusNode: _focusNode,
                onChanged: widget.onChanged,
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            if (hasBadge) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.badgeBackgroundColor ?? Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.badgeBorderColor ?? Colors.indigo.shade200,
                  ),
                ),
                child: Text(
                  widget.badgeLabel!,
                  style: WsTextStyles.caption.copyWith(
                    color: widget.badgeTextColor ?? WsColors.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (hasText) ...[
              const SizedBox(width: 4),
              Semantics(
                identifier: '${widget.semanticsIdentifier}.clear',
                child: IconButton(
                  onPressed: _handleClear,
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Limpar busca',
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
