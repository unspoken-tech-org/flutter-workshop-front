import 'package:flutter_workshop_front/utils/snackbar_util.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Contrato comum dos três comboboxes do app (`SearchableDropdownFormField`,
/// `TypeBrandModelAutocompleteFormField` e `MultiSelectColorField`):
///
/// 1. Texto digitado é consulta, nunca valor. Cores entram só por
///    `onColorAdded` (item escolhido ou criado); a seleção é a lista de chips
///    e o valor do `FormField`, removido chip a chip.
/// 2. "Criar novo" é sempre uma opção explícita no painel, com ícone de `+` e
///    o mesmo rótulo `'<createLabel>: "<consulta>"'`; só aparece quando a
///    consulta não casa com um item existente (caixa e espaços ignorados).
///    A criação aqui é local: `onCreateColor` devolve o `ColorModel` com id
///    provisório.
/// 3. `fieldValidator` é opcional e recebe a seleção (não o texto), porque o
///    valor do `FormField` é a lista de cores.
/// 4. Limpeza: o botão `.clear` aparece quando há texto digitado, limpa a
///    consulta e fecha o painel; as cores selecionadas saem pelo `x` de cada
///    chip. Escape fecha o painel e preserva o texto. Ao atingir
///    `maxSelections` o campo desabilita a digitação: texto, sugestões e
///    painel são limpos, como nos outros dois widgets.
/// 5. Teclado: ↑/↓ percorrem as opções (inclusive a de criação) com wrap,
///    Enter aceita a destacada — sem destaque, a primeira — e, sem nenhuma
///    opção e com o painel aberto, cria o texto digitado (não cria a partir
///    de um prefixo antes da busca responder); Escape fecha o painel.
///
/// Cada opção carrega `Semantics(identifier: '<semanticsIdentifier>.<chave>')`
/// com a chave estável vinda de [MultiSelectColorField.getSemanticsKey]
/// (padrão: `idColor`); nunca o rótulo exibido. A opção de criação usa a
/// chave fixa `create`.
class MultiSelectColorField extends StatefulWidget {
  final String? headerLabelText;
  final String? hintText;
  final List<ColorModel> suggestions;
  final int maxSelections;
  final List<ColorModel> selectedColors;
  final Future<ColorModel> Function(String name) onCreateColor;
  final void Function(ColorModel color) onColorAdded;
  final void Function(ColorModel color) onColorRemoved;
  final String? Function(List<ColorModel> selectedColors)? fieldValidator;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  /// Chave estável por cor para o `Semantics.identifier` de cada opção.
  /// Padrão: `idColor` (cores criadas localmente recebem id provisório).
  final String Function(ColorModel color)? getSemanticsKey;

  /// Rótulo da opção de criação, exibido como `'<createLabel>: "<consulta>"'`.
  final String createLabel;

  const MultiSelectColorField({
    super.key,
    this.semanticsIdentifier,
    this.headerLabelText,
    this.hintText,
    required this.suggestions,
    this.maxSelections = 4,
    required this.selectedColors,
    required this.onCreateColor,
    required this.onColorAdded,
    required this.onColorRemoved,
    this.fieldValidator,
    this.getSemanticsKey,
    this.createLabel = 'Criar nova cor',
  });

  @override
  State<MultiSelectColorField> createState() => _MultiSelectColorFieldState();
}

class _MultiSelectColorFieldState extends State<MultiSelectColorField> {
  static const _kDebounceMs = 300;
  static const _kMaxOverlayHeight = 200.0;
  static const _kItemHeight = 52.0;

  final Debouncer _debouncer = Debouncer(milliseconds: _kDebounceMs);
  final ScrollController _scrollController = ScrollController();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final GlobalKey<FormFieldState<List<ColorModel>>> _fieldKey =
      GlobalKey<FormFieldState<List<ColorModel>>>();

  List<ColorModel> _suggestions = [];
  String _currentQuery = '';
  int _highlightedIndex = -1;
  bool _ignoreNextFocusLoss = false;
  DateTime? _overlayOpenedAt;
  Timer? _focusLossTimer;

  bool get _isAtLimit => widget.selectedColors.length >= widget.maxSelections;

  String get _trimmedQuery => _currentQuery.trim();

  bool get _showCreateOption =>
      _trimmedQuery.isNotEmpty && !_queryExistsInSuggestions;

  bool get _queryExistsInSuggestions {
    final normalizedQuery = _trimmedQuery.toLowerCase();
    return widget.suggestions.any((item) {
      return item.color.trim().toLowerCase() == normalizedQuery;
    });
  }

  int get _totalItems => _suggestions.length + (_showCreateOption ? 1 : 0);

  String _semanticsKeyOf(ColorModel color) =>
      widget.getSemanticsKey?.call(color) ?? '${color.idColor}';

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    _focusNode.onKeyEvent = (node, event) => _handleKeyEvent(event);
  }

  @override
  void didUpdateWidget(MultiSelectColorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Mesma regra dos outros dois comboboxes: desabilitar limpa a consulta,
    // as sugestões e o painel.
    final wasAtLimit =
        oldWidget.selectedColors.length >= oldWidget.maxSelections;
    if (!wasAtLimit && _isAtLimit) {
      _debouncer.cancel();
      _currentQuery = '';
      _suggestions = [];
      _highlightedIndex = -1;
      _controller.clear();
      if (_overlayController.isShowing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _overlayController.hide();
        });
      }
    }
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusLossTimer?.cancel();
    _scrollController.dispose();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _focusLossTimer?.cancel();
      return;
    }
    if (_ignoreNextFocusLoss) {
      _ignoreNextFocusLoss = false;
      return;
    }
    final openedAt = _overlayOpenedAt;
    final isSpuriousWebBlur =
        openedAt != null &&
        DateTime.now().difference(openedAt) <
            const Duration(milliseconds: 300) &&
        (FocusManager.instance.primaryFocus == null ||
            FocusManager.instance.primaryFocus is FocusScopeNode);
    if (isSpuriousWebBlur) {
      _focusNode.requestFocus();
      return;
    }
    _focusLossTimer?.cancel();
    _focusLossTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || _focusNode.hasFocus) return;
      _removeOverlay();
      setState(() => _highlightedIndex = -1);
    });
  }

  void _scrollToHighlighted() {
    if (!_scrollController.hasClients) return;

    final targetOffset = _highlightedIndex * _kItemHeight;
    final viewportHeight = _scrollController.position.viewportDimension;
    final currentOffset = _scrollController.offset;

    if (targetOffset + _kItemHeight > currentOffset + viewportHeight) {
      unawaited(
        _scrollController.animateTo(
          targetOffset + _kItemHeight - viewportHeight,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        ),
      );
    } else if (targetOffset < currentOffset) {
      unawaited(
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    // Escape fecha o painel mesmo quando não há opções (mesma regra de
    // `SearchableDropdownFormField`/`TypeBrandModelAutocompleteFormField`).
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (!_overlayController.isShowing && _highlightedIndex == -1) {
        return KeyEventResult.ignored;
      }
      _removeOverlay();
      setState(() => _highlightedIndex = -1);
      return KeyEventResult.handled;
    }

    if (_totalItems == 0) return KeyEventResult.ignored;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        setState(() {
          _highlightedIndex = (_highlightedIndex + 1) % _totalItems;
        });
        _updateOverlay();
        _scrollToHighlighted();
        return KeyEventResult.handled;

      case LogicalKeyboardKey.arrowUp:
        setState(() {
          _highlightedIndex = _highlightedIndex <= 0
              ? _totalItems - 1
              : _highlightedIndex - 1;
        });
        _updateOverlay();
        _scrollToHighlighted();
        return KeyEventResult.handled;

      case LogicalKeyboardKey.enter:
        _selectHighlighted();
        return KeyEventResult.handled;

      default:
        return KeyEventResult.ignored;
    }
  }

  void _selectItem(ColorModel item) {
    if (_isAtLimit) return;

    final alreadyExists = widget.selectedColors.any(
      (c) => c.color.toLowerCase() == item.color.toLowerCase(),
    );
    if (alreadyExists) {
      _controller.clear();
      _removeOverlay();
      SnackBarUtil().showWarning('Cor já adicionada');
      return;
    }

    _ignoreNextFocusLoss = true;
    setState(() => _highlightedIndex = -1);
    _controller.clear();
    widget.onColorAdded(item);
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _selectHighlighted() {
    // Criar só quando a opção está visível no painel: evita criar a partir de
    // um prefixo quando Enter chega antes da busca responder.
    final canCreate = _overlayController.isShowing && _showCreateOption;
    _removeOverlay();

    if (_highlightedIndex < 0) {
      if (_suggestions.isNotEmpty) {
        _selectItem(_suggestions.first);
        return;
      }
      if (canCreate) {
        unawaited(_createColor(_trimmedQuery));
      }
      return;
    }

    if (_highlightedIndex >= _suggestions.length) {
      if (canCreate) {
        unawaited(_createColor(_trimmedQuery));
      }
      return;
    }

    _selectItem(_suggestions[_highlightedIndex]);
  }

  void _search(String query) {
    _currentQuery = query;
    _highlightedIndex = -1;
    if (query.isEmpty) {
      setState(() => _suggestions = []);
      _removeOverlay();
      return;
    }

    _debouncer.run(() async {
      final normalizedQuery = query.toLowerCase();
      final filtered = widget.suggestions.where((item) {
        return item.color.toLowerCase().contains(normalizedQuery);
      }).toList();

      if (mounted) {
        setState(() => _suggestions = filtered);
        _updateOverlay();
      }
    });
  }

  void _updateOverlay() {
    if (!_overlayController.isShowing) {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _overlayOpenedAt = DateTime.now();
      _overlayController.show();
    } else {
      setState(() {});
    }
  }

  void _removeOverlay() {
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
  }

  /// "Voltar" do sistema com a lista aberta fecha só a lista. O listener fica
  /// dentro do overlay, então o campo continua na mesma posição da árvore.
  Widget _closeListOnSystemBack(BuildContext context, Widget child) {
    if (Router.maybeOf(context)?.backButtonDispatcher == null) return child;
    return BackButtonListener(
      onBackButtonPressed: () {
        _removeOverlay();
        return Future<bool>.value(true);
      },
      child: child,
    );
  }

  Future<void> _createColor(String name) async {
    if (_isAtLimit) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final alreadyExists = widget.selectedColors.any(
      (c) => c.color.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (alreadyExists) {
      _controller.clear();
      SnackBarUtil().showWarning('Cor já adicionada');
      return;
    }

    try {
      final created = await widget.onCreateColor(trimmed);
      if (mounted) {
        _selectItem(created);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtil().showError('Erro ao criar cor: $e');
      }
    }
  }

  Widget _buildDropdownContent(
    BuildContext context,
    OverlayChildLayoutInfo layoutInfo,
  ) {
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
    final contentHeight = _totalItems * _kItemHeight;
    final optionsViewMaxHeight = math.min(
      math.min(spaceBelow, _kMaxOverlayHeight),
      contentHeight,
    );

    final optionsViewSize = Size(
      fieldSize.width,
      math.max(optionsViewMaxHeight, 0.0),
    );

    final originY = fieldSize.height;

    final transform = layoutInfo.childPaintTransform.clone()
      ..translateByDouble(0.0, originY, 0, 1);

    return Transform(
      transform: transform,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints.tight(optionsViewSize),
          child: TextFieldTapRegion(
            child: Material(
              elevation: 4.0,
              color: WsColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(WsRadius.md),
                side: const BorderSide(color: WsColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(WsRadius.md),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.zero,
                  itemCount: _totalItems,
                  itemBuilder: (BuildContext context, int index) {
                    if (_showCreateOption && index == _suggestions.length) {
                      return _buildCreateOption();
                    }
                    return _buildOption(_suggestions[index], index);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(ColorModel option, int index) {
    final name = option.color.capitalizeAllWords;
    final isHighlighted = index == _highlightedIndex;
    final isAlreadySelected = widget.selectedColors.any(
      (c) => c.color.toLowerCase() == option.color.toLowerCase(),
    );

    return Semantics(
      identifier: widget.semanticsIdentifier == null
          ? null
          : '${widget.semanticsIdentifier}.${_semanticsKeyOf(option)}',
      child: InkWell(
        mouseCursor: isAlreadySelected
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        onTap: isAlreadySelected ? null : () => _selectItem(option),
        child: Container(
          color: isHighlighted ? WsColors.surfaceSubtle : null,
          padding: const EdgeInsets.all(WsSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: WsTextStyles.body.copyWith(
                    color: isAlreadySelected
                        ? WsColors.textMuted
                        : WsColors.textPrimary,
                  ),
                ),
              ),
              if (isAlreadySelected)
                const Icon(Icons.check, size: 16, color: WsColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCreateOption() {
    final isHighlighted = _highlightedIndex == _suggestions.length;

    return Semantics(
      identifier: widget.semanticsIdentifier == null
          ? null
          : '${widget.semanticsIdentifier}.create',
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: () {
          if (_trimmedQuery.isEmpty) return;
          setState(() => _highlightedIndex = -1);
          unawaited(_createColor(_trimmedQuery));
        },
        child: Container(
          color: isHighlighted ? WsColors.surfaceSubtle : null,
          padding: const EdgeInsets.all(WsSpacing.lg),
          child: Row(
            spacing: WsSpacing.sm,
            children: [
              const Icon(
                Icons.add_circle_outline,
                color: WsColors.primary,
                size: 18,
              ),
              Expanded(
                child: Text(
                  '${widget.createLabel}: "${_trimmedQuery.capitalizeAllWords}"',
                  style: WsTextStyles.body.copyWith(
                    color: WsColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormField<List<ColorModel>>(
      key: _fieldKey,
      initialValue: widget.selectedColors,
      validator: (_) => widget.fieldValidator?.call(widget.selectedColors),
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverlayPortal.overlayChildLayoutBuilder(
              controller: _overlayController,
              overlayChildBuilder:
                  (BuildContext context, OverlayChildLayoutInfo info) {
                    return _closeListOnSystemBack(
                      context,
                      _buildDropdownContent(context, info),
                    );
                  },
              child: CustomTextField(
                semanticsIdentifier: widget.semanticsIdentifier,
                headerLabel: widget.headerLabelText,
                hintText: _isAtLimit
                    ? 'Máximo de ${widget.maxSelections} cores atingido'
                    : widget.hintText,
                controller: _controller,
                focusNode: _focusNode,
                enabled: !_isAtLimit,
                // O overlay re-requesta foco no campo quando abre; sem isso, o
                // texto digitado era selecionado e a próxima tecla o substituía.
                selectAllOnFocus: false,
                suffixIcon: _controller.text.isNotEmpty
                    ? Semantics(
                        identifier: widget.semanticsIdentifier == null
                            ? null
                            : '${widget.semanticsIdentifier}.clear',
                        child: IconButton(
                          onPressed: () {
                            _controller.clear();
                            _removeOverlay();
                            setState(() => _suggestions = []);
                          },
                          icon: const Icon(
                            Icons.close,
                            color: WsColors.textMuted,
                            size: 20,
                          ),
                        ),
                      )
                    : null,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[a-zA-ZáàâãéèêíïóôõúüçÁÀÂÃÉÈÊÍÏÓÔÕÚÜÇ ]'),
                  ),
                ],
                onChanged: (text) {
                  _search(text);
                  setState(() {});
                },
                onFieldSubmitted: (_) => _selectHighlighted(),
              ),
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 12),
                child: Text(
                  state.errorText!,
                  style: WsFieldDecoration.errorStyle,
                ),
              ),
            if (widget.selectedColors.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8.0,
                runSpacing: 4.0,
                children: widget.selectedColors
                    .map(
                      (color) => Chip(
                        backgroundColor: WsColors.surface,
                        deleteIconColor: WsColors.textMuted,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(WsRadius.md),
                          side: const BorderSide(color: WsColors.border),
                        ),
                        label: Text(
                          color.color.capitalizeFirst,
                          style: WsTextStyles.body.copyWith(
                            color: WsColors.textPrimary,
                          ),
                        ),
                        onDeleted: () {
                          widget.onColorRemoved(color);
                          setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        );
      },
    );
  }
}
