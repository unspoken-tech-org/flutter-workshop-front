import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

typedef SearchFn<T> = Future<List<T>> Function(String query);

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
  static const _kDebounceMs = 300;
  static const _kMaxOverlayHeight = 200.0;
  static const _kOverlayRadius = 12.0;
  static const _kItemPadding = 16.0;
  static const _kItemHeight = 52.0;
  static const _kSelectedBorderColor = Color(0xFF6EE7B7);

  final Debouncer _debouncer = Debouncer(milliseconds: _kDebounceMs);
  final ScrollController _scrollController = ScrollController();
  final OverlayPortalController _overlayController = OverlayPortalController();
  late final TextEditingController _controller;
  late final bool _ownsController;
  List<T> _suggestions = [];
  String _currentQuery = '';
  bool _isSelected = false;
  int _highlightedIndex = -1;
  bool _ignoreNextFocusLoss = false;
  DateTime? _overlayOpenedAt;
  Timer? _blurCloseTimer;
  final FocusNode _focusNode = FocusNode();

  int get _totalItems => _suggestions.length;

  @override
  void initState() {
    super.initState();
    _controller = widget._externalController ?? TextEditingController();
    _ownsController = widget._externalController == null;
    _focusNode.addListener(_onFocusChange);
    _focusNode.onKeyEvent = (node, event) => _handleKeyEvent(event);
  }

  @override
  void didUpdateWidget(SearchableDropdownFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      setState(() {
        _isSelected = false;
        _currentQuery = '';
        _suggestions = [];
        _highlightedIndex = -1;
      });
      _removeOverlay();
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
    _blurCloseTimer?.cancel();
    _scrollController.dispose();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _blurCloseTimer?.cancel();
      return;
    }
    if (_ignoreNextFocusLoss) {
      _ignoreNextFocusLoss = false;
      return;
    }
    // On Flutter Web with the semantics tree forced on (`WEB_SEMANTICS=true`,
    // used by Maestro/agents), showing an OverlayPortal triggers a semantics
    // DOM update that can cause a spurious blur on the text field ~30-60ms
    // later. The normal debug/production boot leaves semantics off, so the
    // blur does not happen there.
    final openedAt = _overlayOpenedAt;
    if (_overlayController.isShowing &&
        openedAt != null &&
        DateTime.now().difference(openedAt).inMilliseconds < 300) {
      final primary = FocusManager.instance.primaryFocus;
      if (primary == null || primary is FocusScopeNode) {
        _focusNode.requestFocus();
        return;
      }
    }
    // Defer closing so a pointer-down on an overlay option still fires onTap
    // before the overlay unmounts.
    _blurCloseTimer?.cancel();
    _blurCloseTimer = Timer(const Duration(milliseconds: 150), () {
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

      case LogicalKeyboardKey.escape:
        _removeOverlay();
        setState(() => _highlightedIndex = -1);
        return KeyEventResult.handled;

      default:
        return KeyEventResult.ignored;
    }
  }

  void _selectItem(T item) {
    _blurCloseTimer?.cancel();
    final name = widget.getName(item).capitalizeAllWords;
    _ignoreNextFocusLoss = true;
    setState(() {
      _isSelected = !widget.clearOnAccept;
      _highlightedIndex = -1;
      if (widget.clearOnAccept) {
        _currentQuery = '';
        _suggestions = [];
      }
    });
    if (widget.clearOnAccept) {
      _controller.clear();
    } else {
      _controller.text = name;
    }
    widget.onAccept(item);
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _selectHighlighted() {
    _removeOverlay();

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
      setState(() => _suggestions = []);
      _removeOverlay();
      return;
    }

    _debouncer.run(() async {
      try {
        final results = await widget.searchFn(query);
        if (!mounted || _currentQuery != query || _isSelected) return;
        setState(() => _suggestions = results);
        _updateOverlay();
      } catch (e) {
        if (!mounted || _currentQuery != query || _isSelected) return;
        setState(() => _suggestions = []);
        _removeOverlay();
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

  void _clearSelection() {
    setState(() {
      _isSelected = false;
      _currentQuery = '';
      _suggestions = [];
      _controller.clear();
    });
    _removeOverlay();
    widget.onClear?.call();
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
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_kOverlayRadius),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_kOverlayRadius),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.zero,
                  itemCount: _totalItems,
                  itemBuilder: (BuildContext context, int index) {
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

  Widget _buildOption(T option, int index) {
    final name = widget.getName(option).capitalizeAllWords;
    final isHighlighted = index == _highlightedIndex;

    return InkWell(
      onTap: () => _selectItem(option),
      child: Container(
        color: isHighlighted ? Colors.grey.shade100 : null,
        padding: const EdgeInsets.all(_kItemPadding),
        child: Text(name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _overlayController,
      overlayChildBuilder: (BuildContext context, OverlayChildLayoutInfo info) {
        return _buildDropdownContent(context, info);
      },
      child: CustomTextField(
        semanticsIdentifier: widget.semanticsIdentifier,
        headerLabel: widget.headerLabelText,
        hintText: _isSelected ? null : widget.hintText,
        controller: _controller,
        focusNode: _focusNode,
        readOnly: _isSelected,
        enabled: widget.enabled,
        // Com a semântica forçada, o overlay re-requesta foco no campo ao
        // abrir; sem isso o texto digitado era selecionado e a próxima tecla
        // o substituía.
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
    );
  }
}
