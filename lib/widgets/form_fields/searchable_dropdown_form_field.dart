import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Contrato comum dos três comboboxes do app (`SearchableDropdownFormField`,
/// `TypeBrandModelAutocompleteFormField` e `MultiSelectColorField`):
///
/// 1. Texto digitado é consulta, nunca valor. Um valor só entra por
///    `onAccept` (item escolhido ou criado), `onColorAdded` (cores) ou
///    `onCreate`. Tipo, marca e modelo exigem seleção explícita na Nova OS e
///    no cadastro de aparelho: o `fieldValidator` desses call sites recusa
///    texto digitado que não virou item selecionado ou criado.
/// 2. "Criar novo" é sempre uma opção explícita no painel, com ícone de `+` e
///    o mesmo rótulo `'<createLabel>: "<consulta>"'`; só aparece quando a
///    consulta não casa com um item existente (mesma chave de nome do
///    catálogo: caixa, acento e pontuação ignorados). O call site que já
///    conhece itens fora do resultado (ex.: já selecionados) pode escondê-la
///    com `canCreate`.
/// 3. `fieldValidator` é opcional em todos. Aqui ele valida o texto do campo
///    (como em `TypeBrandModelAutocompleteFormField`), então não serve para
///    exigir seleção quando `clearOnAccept` é `true`; nesse modo a lista do
///    consumidor é que deve ser validada.
/// 4. Limpeza: o botão `.clear` aparece quando há seleção ou texto digitado,
///    limpa os dois, fecha o painel e chama `onClear`; apagar o texto também
///    chama `onClear`. Desabilitar o campo limpa seleção, texto, sugestões e
///    painel sem chamar `onClear` (o consumidor desabilitou por conta
///    própria). Escape fecha o painel e preserva o texto.
/// 5. Teclado: ↑/↓ percorrem as opções (inclusive a de criação) com wrap,
///    Enter aceita a destacada — sem destaque, a primeira — e, sem nenhuma
///    opção e com o painel aberto, aciona `onCreate` (não cria a partir de um
///    prefixo antes da busca responder); Escape fecha o painel.
///
/// Cada opção carrega `Semantics(identifier: '<semanticsIdentifier>.<chave>')`
/// com a chave estável vinda de [SearchableDropdownFormField.getSemanticsKey]
/// (padrão: [SearchableDropdownFormField.getId]); nunca o rótulo exibido. A
/// opção de criação usa a chave fixa `create`.
///
/// Campo de texto com busca assíncrona e painel de sugestões.
///
/// Descartar o painel é `TapRegion`/`onTapOutside`, a primitiva do framework
/// para "toque fora" (a mesma de `RawAutocomplete` e dos menus do Material),
/// e a navegação por teclado é `CallbackShortcuts`. A lista usa `itemExtent`
/// fixo, então rolar centenas de itens não mede cada um.
typedef SearchFn<T> = Future<List<T>> Function(String query);

/// `true` quando [a] e [b] são o mesmo nome (caixa, acento e pontuação
/// ignorados) — a mesma regra de "já existe" da opção de criação.
bool isSameCatalogName(String a, String b) =>
    CatalogNameKey.of(a) == CatalogNameKey.of(b);

const double _kMaxOverlayHeight = 200.0;
const double _kItemHeight = 52.0;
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

  /// Chave estável por item para o `Semantics.identifier` de cada opção.
  /// Padrão: [getId]. Nunca use o rótulo exibido.
  final String Function(T item)? getSemanticsKey;

  /// Limpa o texto depois de escolher um item: para filtros cuja escolha
  /// já aparece em outro lugar (chips), o campo volta a ser só de busca.
  final bool clearOnAccept;

  /// Rótulo da opção de criação, exibido como `'<createLabel>: "<consulta>"'`.
  final String createLabel;

  /// Cria o item digitado quando a opção de criação é escolhida (toque ou
  /// Enter). `null` (padrão) desliga a opção de criação.
  final void Function(String name)? onCreate;

  /// Esconde a opção de criação para consultas que já existem fora do
  /// resultado atual (ex.: item já selecionado). Padrão: mostrar sempre que a
  /// consulta não tiver item exato no resultado.
  final bool Function(String query)? canCreate;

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
    this.getSemanticsKey,
    this.fieldValidator,
    this.onSave,
    this.clearOnAccept = false,
    this.createLabel = 'Criar novo',
    this.onCreate,
    this.canCreate,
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

  int get _totalItems => _suggestions.length + (_showCreateOption ? 1 : 0);

  String get _trimmedQuery => _currentQuery.trim();

  bool get _showCreateOption =>
      widget.onCreate != null &&
      _trimmedQuery.isNotEmpty &&
      !_queryExistsInSuggestions &&
      (widget.canCreate?.call(_trimmedQuery) ?? true);

  bool get _queryExistsInSuggestions => _suggestions.any(
    (item) => isSameCatalogName(widget.getName(item), _trimmedQuery),
  );

  String _semanticsKeyOf(T item) =>
      widget.getSemanticsKey?.call(item) ?? '${widget.getId(item)}';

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
      // `hide()` durante o build do pai dispara a assertiva do OverlayPortal.
      if (_overlayController.isShowing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _overlayController.hide();
        });
      }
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
      // Mesma regra de `TypeBrandModelAutocompleteFormField`/
      // `MultiSelectColorField`: ↑ sem destaque vai para a última opção
      // (`-1 % n` na aritmética do Dart cairia na segunda).
      _highlightedIndex = step > 0
          ? (_highlightedIndex + 1) % _totalItems
          : (_highlightedIndex <= 0 ? _totalItems - 1 : _highlightedIndex - 1);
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
    if (index == _suggestions.length) {
      _createFromQuery();
      return;
    }
    if (index < 0 || index >= _suggestions.length) return;
    _selectItem(_suggestions[index]);
  }

  void _selectHighlighted() {
    // Criar só quando a opção está visível no painel: evita criar a partir de
    // um prefixo quando Enter chega antes da busca responder.
    final canCreate = _overlayController.isShowing && _showCreateOption;
    if (_highlightedIndex == _suggestions.length && canCreate) {
      _createFromQuery();
      return;
    }
    if (_highlightedIndex >= 0 && _highlightedIndex < _suggestions.length) {
      _selectItem(_suggestions[_highlightedIndex]);
      return;
    }
    if (_suggestions.isNotEmpty) {
      _selectItem(_suggestions.first);
      return;
    }
    if (canCreate) _createFromQuery();
  }

  /// A criação segue a mesma regra pós-aceite de um item: com
  /// `clearOnAccept` o campo volta a ser busca; sem ele, mostra o nome criado
  /// como seleção.
  void _createFromQuery() {
    final onCreate = widget.onCreate;
    final name = _trimmedQuery;
    if (onCreate == null || name.isEmpty || !_showCreateOption) return;

    _dismissOverlay();
    setState(() {
      _highlightedIndex = -1;
      _currentQuery = '';
      _suggestions = const [];
      _isSelected = !widget.clearOnAccept;
    });
    if (widget.clearOnAccept) {
      _controller.clear();
    } else {
      _controller.text = name.capitalizeAllWords;
    }
    onCreate(name);
    _focusNode.unfocus();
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

  /// "Voltar" do sistema com a lista aberta fecha só a lista. O listener fica
  /// dentro do overlay, então o campo continua na mesma posição da árvore.
  Widget _closeListOnSystemBack(BuildContext context, Widget child) {
    if (Router.maybeOf(context)?.backButtonDispatcher == null) return child;
    return BackButtonListener(
      onBackButtonPressed: () {
        _dismissOverlay();
        return Future<bool>.value(true);
      },
      child: child,
    );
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
      options: [
        for (final item in _suggestions)
          _DropdownOptionEntry(
            label: widget.getName(item).capitalizeAllWords,
            semanticsIdentifier: widget.semanticsIdentifier == null
                ? null
                : '${widget.semanticsIdentifier}.${_semanticsKeyOf(item)}',
          ),
        if (_showCreateOption)
          _DropdownOptionEntry(
            label:
                '${widget.createLabel}: "${_trimmedQuery.capitalizeAllWords}"',
            semanticsIdentifier: widget.semanticsIdentifier == null
                ? null
                : '${widget.semanticsIdentifier}.create',
            isCreate: true,
          ),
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
          overlayChildBuilder: (context, info) =>
              _closeListOnSystemBack(context, _buildPanel(context, info)),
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
            suffixIcon: _isSelected || _controller.text.isNotEmpty
                ? Semantics(
                    identifier: widget.semanticsIdentifier == null
                        ? null
                        : '${widget.semanticsIdentifier}.clear',
                    child: IconButton(
                      onPressed: _clearSelection,
                      icon: const Icon(
                        Icons.close,
                        color: WsColors.textMuted,
                        size: 20,
                      ),
                    ),
                  )
                : null,
            selectedBorderColor: _isSelected ? WsColors.selectedBorder : null,
            onChanged: (text) {
              if (text.isEmpty) widget.onClear?.call();
              // Redesenha o sufixo `.clear`, que depende do texto digitado.
              setState(() {});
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

/// Uma linha do painel: rótulo visível + chave de semântica estável.
class _DropdownOptionEntry {
  final String label;
  final String? semanticsIdentifier;
  final bool isCreate;

  const _DropdownOptionEntry({
    required this.label,
    this.semanticsIdentifier,
    this.isCreate = false,
  });
}

/// Painel de sugestões ancorado abaixo do campo.
class _DropdownOptionsPanel extends StatelessWidget {
  final OverlayChildLayoutInfo layoutInfo;
  final List<_DropdownOptionEntry> options;
  final int highlightedIndex;
  final ScrollController scrollController;
  final Object tapRegionGroup;
  final void Function(int index) onSelected;

  const _DropdownOptionsPanel({
    required this.layoutInfo,
    required this.options,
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
    final contentHeight = options.length * _kItemHeight;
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
                color: WsColors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  side: const BorderSide(color: WsColors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  child: ListView.builder(
                    controller: scrollController,
                    padding: EdgeInsets.zero,
                    itemExtent: _kItemHeight,
                    itemCount: options.length,
                    itemBuilder: (BuildContext context, int index) {
                      final option = options[index];
                      return _DropdownOptionTile(
                        option: option,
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
  final _DropdownOptionEntry option;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _DropdownOptionTile({
    required this.option,
    required this.isHighlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = option.label;
    final text = option.isCreate
        ? Row(
            spacing: WsSpacing.sm,
            children: [
              const Icon(
                Icons.add_circle_outline,
                color: WsColors.primary,
                size: 18,
              ),
              Expanded(
                child: Text(
                  label,
                  style: WsTextStyles.body.copyWith(
                    color: WsColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          )
        : Text(
            label,
            style: WsTextStyles.body.copyWith(color: WsColors.textPrimary),
          );

    return Semantics(
      identifier: option.semanticsIdentifier,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: Container(
          color: isHighlighted ? WsColors.surfaceSubtle : null,
          padding: const EdgeInsets.all(WsSpacing.lg),
          child: text,
        ),
      ),
    );
  }
}
