import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Campo de texto com busca assíncrona e painel de sugestões.
///
/// Descartar o painel é `TapRegion`/`onTapOutside`, a primitiva do framework
/// para "toque fora" (a mesma de `RawAutocomplete` e dos menus do Material),
/// e a navegação por teclado é `CallbackShortcuts`. A lista usa `itemExtent`
/// fixo, então rolar centenas de itens não mede cada um.
typedef SearchFn<T> = Future<List<T>> Function(String query);

const double _kMaxOverlayHeight = 200.0;
const double _kOverlayRadius = 12.0;
const double _kItemPadding = 16.0;
const double _kItemHeight = 52.0;
const Color _kSelectedBorderColor = Color(0xFF6EE7B7);
const int _kDebounceMs = 300;
const Duration _kScrollDuration = Duration(milliseconds: 150);

/// A árvore de semântica do Flutter Web derruba o foco do `<input>` cerca de
/// 50 ms depois de cada atualização do painel; o reassert espera essa janela.
const Duration _kFocusReassertDelay = Duration(milliseconds: 150);

class SearchableDropdownFormField<T> extends StatefulWidget {
  final TextEditingController? _externalController;
  final String? headerLabelText;
  final String? hintText;
  final bool enabled;
  final SearchFn<T> searchFn;
  final String Function(T item) getName;
  final int Function(T item) getId;
  final void Function(T item) onAccept;
  final VoidCallback? onClear;
  final String? Function(String? value)? fieldValidator;
  final void Function(String? name)? onSave;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  /// Limpa o texto depois de escolher um item: para filtros cuja escolha
  /// já aparece em outro lugar (chips), o campo volta a ser só de busca.
  final bool clearOnAccept;

  const SearchableDropdownFormField({
    super.key,
    this.semanticsIdentifier,
    TextEditingController? controller,
    this.headerLabelText,
    this.hintText,
    this.enabled = true,
    required this.searchFn,
    required this.getName,
    required this.getId,
    required this.onAccept,
    this.onClear,
    this.fieldValidator,
    this.onSave,
    this.clearOnAccept = false,
  }) : _externalController = controller;

  @override
  State<SearchableDropdownFormField<T>> createState() =>
      _SearchableDropdownFormFieldState<T>();
}

class _SearchableDropdownFormFieldState<T>
    extends State<SearchableDropdownFormField<T>> {
  final Debouncer _debouncer = Debouncer(milliseconds: _kDebounceMs);
  final ScrollController _scrollController = ScrollController();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final FocusNode _focusNode = FocusNode();

  /// Grupo compartilhado entre o campo e o painel: toques dentro de qualquer
  /// um dos dois não contam como "fora" (`TapRegion.onTapOutside`).
  final Object _tapRegionGroup = Object();

  late final TextEditingController _controller;
  late final bool _ownsController;
  List<T> _suggestions = const [];
  String _currentQuery = '';
  bool _isSelected = false;
  int _highlightedIndex = -1;
  Timer? _focusReassertTimer;

  int get _totalItems => _suggestions.length;

  @override
  void initState() {
    super.initState();
    _controller = widget._externalController ?? TextEditingController();
    _ownsController = widget._externalController == null;
  }

  @override
  void didUpdateWidget(SearchableDropdownFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      setState(() {
        _isSelected = false;
        _currentQuery = '';
        _suggestions = const [];
        _highlightedIndex = -1;
      });
      _dismissOverlay();
      _controller.clear();
    }
    if (widget._externalController != oldWidget._externalController) {
      if (_ownsController) _controller.dispose();
      _controller = widget._externalController ?? TextEditingController();
      _ownsController = widget._externalController == null;
    }
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusReassertTimer?.cancel();
    _scrollController.dispose();
    _focusNode.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  /// Workaround de Flutter Web com a árvore de semântica forçada
  /// (`WEB_SEMANTICS=true`, usado por Maestro/agentes): cada atualização do
  /// painel de sugestões recria a árvore de semântica, e o `<input>` do campo
  /// perde o foco — o foco lógico volta para o escopo raiz e a digitação para.
  /// `requestFocus()` sozinho não reanexa o input; só um ciclo
  /// unfocus/requestFocus devolve o foco. Sem semântica forçada nada disso é
  /// necessário, então o workaround não roda em produção.
  void _reassertTextInputFocus() {
    if (!kIsWeb || !SemanticsBinding.instance.semanticsEnabled) return;
    if (!mounted || _isSelected || !_overlayController.isShowing) return;

    // Foco no escopo raiz = perdeu para o nada: recuperar. Foco em outro
    // controle (Tab para o botão de limpar, outro campo) não é roubado.
    final primary = FocusManager.instance.primaryFocus;
    final temOutroFoco =
        primary != null && primary != _focusNode && primary is! FocusScopeNode;
    if (temOutroFoco) return;

    _focusNode.unfocus();
    _focusNode.requestFocus();
  }

  void _scheduleFocusReassert() {
    if (!kIsWeb || !SemanticsBinding.instance.semanticsEnabled) return;
    _focusReassertTimer?.cancel();
    _focusReassertTimer = Timer(_kFocusReassertDelay, _reassertTextInputFocus);
  }

  /// Mantém o item destacado dentro da área visível. `itemExtent` garante que
  /// a altura de cada linha é exatamente [_kItemHeight], então a aritmética de
  /// offset não depende de medição.
  void _ensureHighlightedVisible() {
    if (_highlightedIndex < 0 || !_scrollController.hasClients) return;

    final position = _scrollController.position;
    final itemTop = _highlightedIndex * _kItemHeight;
    final itemBottom = itemTop + _kItemHeight;
    final viewportBottom = position.pixels + position.viewportDimension;

    if (itemBottom > viewportBottom) {
      unawaited(
        _scrollController.animateTo(
          itemBottom - position.viewportDimension,
          duration: _kScrollDuration,
          curve: Curves.easeOut,
        ),
      );
    } else if (itemTop < position.pixels) {
      unawaited(
        _scrollController.animateTo(
          itemTop,
          duration: _kScrollDuration,
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _moveHighlight(int step) {
    if (_totalItems == 0) return;
    setState(() {
      _highlightedIndex = (_highlightedIndex + step) % _totalItems;
    });
    _ensureHighlightedVisible();
  }

  void _selectItem(T item) {
    if (_overlayController.isShowing) _overlayController.hide();

    final name = widget.getName(item).capitalizeAllWords;
    setState(() {
      _isSelected = !widget.clearOnAccept;
      _highlightedIndex = -1;
      if (widget.clearOnAccept) {
        _currentQuery = '';
        _suggestions = const [];
      }
    });
    if (widget.clearOnAccept) {
      _controller.clear();
    } else {
      _controller.text = name;
    }
    widget.onAccept(item);
    _focusNode.unfocus();
  }

  void _selectItemAt(int index) {
    if (index < 0 || index >= _suggestions.length) return;
    _selectItem(_suggestions[index]);
  }

  void _selectHighlighted() {
    if (_highlightedIndex >= 0 && _highlightedIndex < _suggestions.length) {
      _selectItem(_suggestions[_highlightedIndex]);
      return;
    }
    if (_suggestions.isNotEmpty) {
      _selectItem(_suggestions.first);
    }
  }

  void _search(String query) {
    _currentQuery = query;
    _highlightedIndex = -1;
    if (query.isEmpty) {
      setState(() => _suggestions = const []);
      _dismissOverlay();
      return;
    }

    _debouncer.run(() async {
      try {
        final results = await widget.searchFn(query);
        if (!mounted || _currentQuery != query || _isSelected) return;
        setState(() => _suggestions = results);
        _showOverlay();
      } catch (e) {
        if (!mounted || _currentQuery != query || _isSelected) return;
        setState(() => _suggestions = const []);
        _dismissOverlay();
      }
    });
  }

  void _showOverlay() {
    if (_overlayController.isShowing) {
      setState(() {});
      _scheduleFocusReassert();
      return;
    }
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _overlayController.show();
    _scheduleFocusReassert();
  }

  void _dismissOverlay() {
    if (_overlayController.isShowing) _overlayController.hide();
    if (_highlightedIndex != -1) {
      setState(() => _highlightedIndex = -1);
    }
  }

  void _handleTapOutside(PointerDownEvent event) {
    _dismissOverlay();
  }

  void _clearSelection() {
    setState(() {
      _isSelected = false;
      _currentQuery = '';
      _suggestions = const [];
      _controller.clear();
    });
    _dismissOverlay();
    widget.onClear?.call();
  }

  Widget _buildPanel(BuildContext context, OverlayChildLayoutInfo layoutInfo) {
    return _DropdownOptionsPanel(
      layoutInfo: layoutInfo,
      labels: [
        for (final item in _suggestions)
          widget.getName(item).capitalizeAllWords,
      ],
      highlightedIndex: _highlightedIndex,
      scrollController: _scrollController,
      tapRegionGroup: _tapRegionGroup,
      onSelected: _selectItemAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: _handleTapOutside,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          if (_totalItems > 0) ...{
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                _moveHighlight(1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                _moveHighlight(-1),
          },
          if (_overlayController.isShowing)
            const SingleActivator(LogicalKeyboardKey.escape): _dismissOverlay,
        },
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: _overlayController,
          overlayChildBuilder: _buildPanel,
          child: CustomTextField(
            semanticsIdentifier: widget.semanticsIdentifier,
            headerLabel: widget.headerLabelText,
            hintText: _isSelected ? null : widget.hintText,
            controller: _controller,
            focusNode: _focusNode,
            readOnly: _isSelected,
            enabled: widget.enabled,
            // Mantém o comportamento do widget original (coberto por teste):
            // devolver o foco ao campo não deve selecionar o texto já digitado.
            selectAllOnFocus: false,
            suffixIcon: _isSelected
                ? Semantics(
                    identifier: widget.semanticsIdentifier == null
                        ? null
                        : '${widget.semanticsIdentifier}.clear',
                    child: IconButton(
                      onPressed: _clearSelection,
                      icon: Icon(
                        Icons.close,
                        color: Colors.grey.shade600,
                        size: 20,
                      ),
                    ),
                  )
                : null,
            selectedBorderColor: _isSelected ? _kSelectedBorderColor : null,
            onChanged: (text) {
              if (text.isEmpty) widget.onClear?.call();
              _search(text);
            },
            onFieldSubmitted: (_) => _selectHighlighted(),
            onSave: widget.onSave,
            validator: widget.fieldValidator,
          ),
        ),
      ),
    );
  }
}

/// Painel de sugestões ancorado abaixo do campo.
class _DropdownOptionsPanel extends StatelessWidget {
  final OverlayChildLayoutInfo layoutInfo;
  final List<String> labels;
  final int highlightedIndex;
  final ScrollController scrollController;
  final Object tapRegionGroup;
  final void Function(int index) onSelected;

  const _DropdownOptionsPanel({
    required this.layoutInfo,
    required this.labels,
    required this.highlightedIndex,
    required this.scrollController,
    required this.tapRegionGroup,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (layoutInfo.childPaintTransform.determinant() == 0.0) {
      return const SizedBox.shrink();
    }

    final fieldSize = layoutInfo.childSize;
    final invertTransform = layoutInfo.childPaintTransform.clone()..invert();

    final mediaQueryPadding = MediaQuery.paddingOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    final overlayRect = mediaQueryPadding.deflateRect(
      viewInsets.deflateRect(Offset.zero & layoutInfo.overlaySize),
    );
    final overlayRectInField = MatrixUtils.transformRect(
      invertTransform,
      overlayRect,
    );

    final spaceBelow = overlayRectInField.bottom - fieldSize.height;
    final contentHeight = labels.length * _kItemHeight;
    final optionsViewMaxHeight = math.min(
      math.min(spaceBelow, _kMaxOverlayHeight),
      contentHeight,
    );

    final transform = layoutInfo.childPaintTransform.clone()
      ..translateByDouble(0.0, fieldSize.height, 0, 1);

    return Transform(
      transform: transform,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints.tight(
            Size(fieldSize.width, math.max(optionsViewMaxHeight, 0.0)),
          ),
          child: TapRegion(
            groupId: tapRegionGroup,
            child: TextFieldTapRegion(
              child: Material(
                elevation: 4.0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_kOverlayRadius),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_kOverlayRadius),
                  child: ListView.builder(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    itemExtent: _kItemHeight,
                    itemCount: labels.length,
                    itemBuilder: (BuildContext context, int index) {
                      return _DropdownOptionTile(
                        label: labels[index],
                        isHighlighted: index == highlightedIndex,
                        onTap: () => onSelected(index),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownOptionTile extends StatelessWidget {
  final String label;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _DropdownOptionTile({
    required this.label,
    required this.isHighlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: isHighlighted ? Colors.grey.shade100 : null,
        padding: const EdgeInsets.all(_kItemPadding),
        child: Text(label),
      ),
    );
  }
}
