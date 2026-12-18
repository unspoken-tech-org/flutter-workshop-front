import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:flutter_workshop_front/widgets/form_fields/similar_catalog_dialog.dart';

typedef SearchFn<T> = Future<List<T>> Function(String query);
typedef CreateFn<T> = Future<T> Function(String name);

/// Checagem feita antes de criar: seleciona o registro que já existe ou avisa
/// dos parecidos ([SimilarCatalogDialog]).
class CatalogDuplicateCheck<T> {
  final CatalogKind kind;
  final Future<CatalogSimilarity> Function(String name) findSimilar;
  final T Function(CatalogMatch match) fromMatch;
  final String dialogSemanticsPrefix;

  const CatalogDuplicateCheck({
    required this.kind,
    required this.findSimilar,
    required this.fromMatch,
    required this.dialogSemanticsPrefix,
  });
}

/// Atalho abaixo do campo que grava e seleciona um valor padrão ([name]), sem
/// checar parecidos nem mostrar mensagem de sucesso.
class CatalogQuickOption {
  final String label;
  final String name;
  final String semanticsIdentifier;

  const CatalogQuickOption({
    required this.label,
    required this.name,
    required this.semanticsIdentifier,
  });
}

/// Primeiro item de [items] cujo nome tem o mesmo `name_key` de [query]
/// (mesma regra da API: "Micro-ondas" e "microondas" são o mesmo item), ou
/// `null`. Consulta sem alfanumérico não casa com nada.
T? findByNameKey<T>(
  Iterable<T> items,
  String query,
  String Function(T item) getName,
) {
  final key = CatalogNameKey.of(query);
  if (key.isEmpty) return null;
  for (final item in items) {
    if (CatalogNameKey.of(getName(item)) == key) return item;
  }
  return null;
}

/// Contrato comum dos três comboboxes do app (`SearchableDropdownFormField`,
/// `TypeBrandModelAutocompleteFormField` e `MultiSelectColorField`):
///
/// 1. Texto digitado é consulta, nunca valor. Um valor só entra por
///    `onAccept` (item escolhido ou criado), `onColorAdded` (cores) ou
///    `onCreate`. Os call sites da Nova OS e do cadastro de aparelho exigem
///    item selecionado: o `fieldValidator` recusa texto digitado que não
///    virou seleção.
/// 2. "Criar novo" é sempre uma opção explícita no painel, com ícone de `+` e
///    o mesmo rótulo `'<createLabel>: "<consulta>"'`; só aparece quando a
///    consulta não casa com um item existente (mesma chave de nome do
///    catálogo: caixa, acento e pontuação ignorados).
/// 3. `fieldValidator` é opcional em todos. Aqui ele valida o texto do campo;
///    como o widget nunca converte texto em seleção, o call site usa esse
///    validator para exigir uma opção escolhida ou criada.
/// 4. Limpeza: o botão `.clear` aparece quando há seleção ou texto digitado,
///    limpa os dois, fecha o painel e chama `onClear`; apagar o texto também
///    chama `onClear`. Desabilitar o campo limpa seleção, texto, sugestões e
///    painel sem chamar `onClear` (o consumidor desabilitou por conta
///    própria). Escape fecha o painel e preserva o texto.
/// 5. Teclado: ↑/↓ percorrem as opções (inclusive a de criação) com wrap,
///    Enter aceita a destacada — sem destaque, a primeira — e, sem nenhuma
///    opção e com o painel aberto, cria o texto digitado (não cria a partir
///    de um prefixo antes da busca responder); Escape fecha o painel.
///
/// Só uma criação por vez: enquanto a checagem de parecidos ou a criação
/// roda, novos pedidos de criação são ignorados. Editar ou limpar o texto,
/// escolher um item, desabilitar o campo ou mudar [parentKey] descarta o
/// resultado pendente.
///
/// Cada opção carrega `Semantics(identifier: '<semanticsIdentifier>.<chave>')`
/// com a chave estável vinda de [getSemanticsKey] (padrão: [getId]); nunca o
/// rótulo exibido. A opção de criação usa a chave fixa `create`.
class TypeBrandModelAutocompleteFormField<T extends ITypeBrandModelColor>
    extends StatefulWidget {
  final TextEditingController? _externalController;
  final String? headerLabelText;
  final String? hintText;
  final bool enabled;
  final SearchFn<T> searchFn;
  final CreateFn<T> createFn;
  final String Function(T item) getName;
  final int Function(T item) getId;
  final void Function(T item) onAccept;
  final VoidCallback? onClear;
  final String? Function(String? value)? fieldValidator;
  final void Function(String? name)? onSave;
  final String createLabel;
  final String createSuccessMessage;

  /// Sem ela, "Criar novo" cria direto.
  final CatalogDuplicateCheck<T>? duplicateCheck;
  final CatalogQuickOption? quickOption;

  /// Segunda linha da opção no painel; `null` mostra só o nome.
  final String? Function(T item)? getDetail;

  /// Seleção da qual este campo depende (ex.: ids do tipo e da marca),
  /// comparada por valor.
  final Object? parentKey;

  /// Item selecionado (modo controlado). Quando muda para um valor não nulo,
  /// o campo exibe [getName] e entra em modo de seleção (somente leitura,
  /// borda de selecionado e botão de limpar); quando volta para `null`, o
  /// campo reabre para edição sem apagar o texto — quem limpa o controller é
  /// o call site, como nos demais eventos de limpeza.
  final T? selectedItem;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  /// Chave estável por item para o `Semantics.identifier` de cada opção.
  /// Padrão: [getId]. Nunca use o rótulo exibido.
  final String Function(T item)? getSemanticsKey;

  /// Texto auxiliar exibido enquanto o campo tem consulta sem seleção.
  final String? queryHelperText;

  /// Dica de tipo lido na etiqueta (WORKS-166): mostrada quando o campo está
  /// vazio; `null`/vazio não mostra helper.
  final String? labelTypeHint;

  /// Dispara a busca ao focar/tocar com consulta não vazia e sem seleção.
  /// `WORKS-166` pode desligar para texto preenchido pelo scan.
  final bool searchOnFocus;

  const TypeBrandModelAutocompleteFormField({
    super.key,
    this.selectedItem,
    this.semanticsIdentifier,
    TextEditingController? controller,
    this.headerLabelText,
    this.hintText,
    this.enabled = true,
    required this.searchFn,
    required this.createFn,
    required this.getName,
    required this.getId,
    required this.onAccept,
    this.onClear,
    this.getSemanticsKey,
    this.fieldValidator,
    this.onSave,
    this.createLabel = 'Criar novo',
    this.createSuccessMessage = 'Item criado com sucesso',
    this.duplicateCheck,
    this.quickOption,
    this.getDetail,
    this.parentKey,
    this.queryHelperText,
    this.labelTypeHint,
    this.searchOnFocus = true,
  }) : _externalController = controller;

  @override
  State<TypeBrandModelAutocompleteFormField<T>> createState() =>
      _TypeBrandModelAutocompleteFormFieldState<T>();
}

class _TypeBrandModelAutocompleteFormFieldState<T extends ITypeBrandModelColor>
    extends State<TypeBrandModelAutocompleteFormField<T>> {
  static const _kDebounceMs = 300;
  static const _kSimilarTimeout = Duration(seconds: 3);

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
  Timer? _focusLossTimer;
  final FocusNode _focusNode = FocusNode();
  final Map<int, GlobalKey> _optionKeys = {};

  /// Checagem/criação em andamento; trocar ou anular descarta o resultado.
  Object? _operation;

  bool get _isBusy => _operation != null;

  bool get _showCreateOption =>
      CatalogNameKey.of(_trimmedQuery).isNotEmpty && !_queryExistsInSuggestions;

  String get _trimmedQuery => _currentQuery.trim();

  int get _totalItems => _suggestions.length + (_showCreateOption ? 1 : 0);

  bool get _queryExistsInSuggestions =>
      findByNameKey(_suggestions, _currentQuery, widget.getName) != null;

  String _semanticsKeyOf(T item) =>
      widget.getSemanticsKey?.call(item) ?? '${widget.getId(item)}';

  @override
  void initState() {
    super.initState();
    _controller = widget._externalController ?? TextEditingController();
    _ownsController = widget._externalController == null;
    _applySelectedItem(widget.selectedItem);
    _currentQuery = _isSelected ? '' : _controller.text;
    _controller.addListener(_onControllerChanged);
    _focusNode.addListener(_onFocusChange);
    _focusNode.onKeyEvent = (node, event) => _handleKeyEvent(event);
  }

  void _onControllerChanged() {
    if (!mounted || _isSelected) return;
    final text = _controller.text;
    if (text == _currentQuery) return;
    setState(() {
      _currentQuery = text;
      if (text.trim().isEmpty) {
        _suggestions = [];
        _highlightedIndex = -1;
      }
    });
    if (text.trim().isEmpty) _removeOverlay();
  }

  /// Espelha no campo o item controlado pelo pai. Só age quando o item muda:
  /// rebuilds com a mesma instância não reescrevem o texto do usuário.
  void _applySelectedItem(T? item) {
    if (item == null) {
      _isSelected = false;
      return;
    }
    _isSelected = true;
    // Sem reescrever texto igual: notificar durante o build quebra o Form.
    final name = widget.getName(item).capitalizeAllWords;
    if (_controller.text != name) _controller.text = name;
  }

  @override
  void didUpdateWidget(TypeBrandModelAutocompleteFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.selectedItem, widget.selectedItem)) {
      _applySelectedItem(widget.selectedItem);
      _operation = null;
    }
    if (oldWidget.parentKey != widget.parentKey) _operation = null;
    if (oldWidget.enabled && !widget.enabled) {
      _operation = null;
      setState(() {
        _isSelected = false;
        _currentQuery = '';
        _suggestions = [];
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
      _controller.removeListener(_onControllerChanged);
      if (_ownsController) _controller.dispose();
      _controller = widget._externalController ?? TextEditingController();
      _ownsController = widget._externalController == null;
      _currentQuery = _isSelected ? '' : _controller.text;
      _controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusLossTimer?.cancel();
    _scrollController.dispose();
    _controller.removeListener(_onControllerChanged);
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      _focusLossTimer?.cancel();
      _maybeSearchOnFocusOrTap();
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

  /// Busca ao focar/tocar: só com consulta não vazia, sem item selecionado e
  /// respeitando [TypeBrandModelAutocompleteFormField.searchOnFocus].
  /// Com o painel já aberto para a mesma consulta, o toque apenas o mantém.
  void _maybeSearchOnFocusOrTap() {
    if (!mounted ||
        !widget.enabled ||
        !widget.searchOnFocus ||
        _isSelected ||
        _isBusy) {
      return;
    }
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final sameQuery = _currentQuery == text;
    if (!sameQuery) {
      setState(() {
        _currentQuery = text;
        _highlightedIndex = -1;
        _suggestions = [];
      });
    }
    if (_overlayController.isShowing && sameQuery) return;
    _search(text);
  }

  void _handleFieldTap() => _maybeSearchOnFocusOrTap();

  String? get _helperText {
    if (_isSelected) return null;
    if (_trimmedQuery.isNotEmpty) {
      return widget.queryHelperText ??
          'Texto digitado é consulta. Selecione uma opção ou crie novo.';
    }
    final labelType = widget.labelTypeHint?.trim() ?? '';
    if (labelType.isNotEmpty) {
      return 'Lido na etiqueta: "$labelType" — não está no catálogo.';
    }
    return null;
  }

  /// Revela a opção destacada pela posição real dela: as opções têm alturas
  /// diferentes (uma ou duas linhas, nomes longos, escala de fonte). Depois do
  /// frame porque a própria seta pode ter acabado de abrir o painel.
  void _scrollToHighlighted() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final option = _optionKeys[_highlightedIndex]?.currentContext
          ?.findRenderObject();
      if (option == null) return;
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(
          _scrollController.position.ensureVisible(
            option,
            alignmentPolicy: policy,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    // Escape fecha o painel mesmo quando não há opções (mesma regra de
    // `SearchableDropdownFormField`/`MultiSelectColorField`).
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
        // O Enter ainda pressionado ao fechar o aviso de parecidos escolheria
        // a primeira sugestão.
        if (event is! KeyRepeatEvent) _selectHighlighted();
        return KeyEventResult.handled;

      default:
        return KeyEventResult.ignored;
    }
  }

  void _selectItem(T item) {
    _focusLossTimer?.cancel();
    final name = widget.getName(item).capitalizeAllWords;
    // Vindo do diálogo ou do atalho o campo não tem foco a perder.
    _ignoreNextFocusLoss = _focusNode.hasFocus;
    setState(() {
      _operation = null;
      _isSelected = true;
      _highlightedIndex = -1;
      _currentQuery = '';
      _suggestions = [];
    });
    _controller.text = name;
    widget.onAccept(item);
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _selectHighlighted() {
    if (_isBusy) return;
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
        unawaited(_createItem(_trimmedQuery));
      }
      return;
    }

    if (_highlightedIndex >= _suggestions.length) {
      if (canCreate) {
        unawaited(_createItem(_trimmedQuery));
      }
      return;
    }

    _selectItem(_suggestions[_highlightedIndex]);
  }

  void _search(String query) {
    _operation = null;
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
        // Não reabre o painel por cima da checagem ou da criação pendente.
        if (!_isBusy) _updateOverlay();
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

  void _clearSelection() {
    setState(() {
      _operation = null;
      _isSelected = false;
      _currentQuery = '';
      _suggestions = [];
      _controller.clear();
    });
    _removeOverlay();
    widget.onClear?.call();
  }

  Object _startOperation() {
    final operation = Object();
    setState(() => _operation = operation);
    return operation;
  }

  bool _isCurrent(Object operation) =>
      mounted && identical(_operation, operation);

  Future<void> _createItem(String name) async {
    if (_isBusy) return;
    // O nome já existe (mesma name_key): seleciona o existente em vez de
    // criar um duplicado.
    final existing = findByNameKey(_suggestions, name, widget.getName);
    if (existing != null) {
      _selectItem(existing);
      return;
    }

    final operation = _startOperation();
    final check = widget.duplicateCheck;
    if (check != null) {
      final similarity = await _findSimilar(check, name);
      if (!mounted || !_isCurrent(operation)) return;

      if (similarity.existing case final existing?) {
        _selectItem(check.fromMatch(existing));
        return;
      }
      if (similarity.similar.isNotEmpty) {
        _removeOverlay();
        // O foco vai para o diálogo: não é o blur espúrio da web.
        _overlayOpenedAt = null;
        final choice = await SimilarCatalogDialog.show(
          context,
          kind: check.kind,
          typedName: name,
          options: similarity.similar,
          semanticsPrefix: check.dialogSemanticsPrefix,
        );
        if (!_isCurrent(operation)) return;
        switch (choice) {
          case null:
            setState(() => _operation = null);
            _focusNode.requestFocus();
            _updateOverlay();
            return;
          case UseSimilarCatalogItem(:final match):
            _selectItem(check.fromMatch(match));
            return;
          case CreateCatalogItemAnyway():
            break;
        }
      }
    }
    await _create(name, operation, successMessage: widget.createSuccessMessage);
  }

  /// A checagem só ajuda: falha ou demora viram "nada parecido", e a criação
  /// segue sem mensagem de erro.
  Future<CatalogSimilarity> _findSimilar(
    CatalogDuplicateCheck<T> check,
    String name,
  ) async {
    try {
      return await check.findSimilar(name).timeout(_kSimilarTimeout);
    } catch (_) {
      return const CatalogSimilarity();
    }
  }

  Future<void> _createQuickOption(String name) async {
    if (_isBusy) return;
    await _create(name, _startOperation());
  }

  Future<void> _create(
    String name,
    Object operation, {
    String? successMessage,
  }) async {
    try {
      final created = await widget.createFn(name);
      if (!_isCurrent(operation)) return;
      _selectItem(created);
      if (successMessage != null) SnackBarUtil().showSuccess(successMessage);
    } catch (e) {
      if (!_isCurrent(operation)) return;
      setState(() => _operation = null);
      SnackBarUtil().showError('Erro ao criar: $e');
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
    final maxHeight = comboboxPanelMaxHeight(context, layoutInfo);

    final originY = fieldSize.height;

    final transform = layoutInfo.childPaintTransform.clone()
      ..translateByDouble(0.0, originY, 0, 1);

    return Transform(
      transform: transform,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: fieldSize.width,
            maxWidth: fieldSize.width,
            maxHeight: maxHeight,
          ),
          child: TextFieldTapRegion(
            child: Listener(
              onPointerDown: (_) => _ignoreNextFocusLoss = true,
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
                  // Uma página de sugestões: montar todas deixa o painel com a
                  // altura do conteúdo e qualquer opção pronta para rolagem.
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var index = 0; index < _totalItems; index++)
                          KeyedSubtree(
                            key: _optionKeys.putIfAbsent(index, GlobalKey.new),
                            child: index < _suggestions.length
                                ? _buildOption(_suggestions[index], index)
                                : _buildCreateOption(),
                          ),
                      ],
                    ),
                  ),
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
    final detail = widget.getDetail?.call(option);
    final isHighlighted = index == _highlightedIndex;

    return Semantics(
      identifier: widget.semanticsIdentifier == null
          ? null
          : '${widget.semanticsIdentifier}.${_semanticsKeyOf(option)}',
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: () => _selectItem(option),
        child: Container(
          color: isHighlighted ? WsColors.surfaceSubtle : null,
          padding: const EdgeInsets.all(WsSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: WsTextStyles.body.copyWith(color: WsColors.textPrimary),
              ),
              if (detail != null)
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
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
          unawaited(_createItem(_trimmedQuery));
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
    final quickOption = widget.quickOption;
    final field = OverlayPortal.overlayChildLayoutBuilder(
      controller: _overlayController,
      overlayChildBuilder: (BuildContext context, OverlayChildLayoutInfo info) {
        return _closeListOnSystemBack(
          context,
          _buildDropdownContent(context, info),
        );
      },
      child: CustomTextField(
        semanticsIdentifier: widget.semanticsIdentifier,
        headerLabel: widget.headerLabelText,
        hintText: _isSelected ? null : widget.hintText,
        helperText: _helperText,
        helperMaxLines: 2,
        controller: _controller,
        focusNode: _focusNode,
        readOnly: _isSelected,
        enabled: widget.enabled,
        // Com a semântica forçada, o overlay re-requesta foco no campo ao
        // abrir; sem isso o texto digitado era selecionado e a próxima tecla
        // o substituía.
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
          // Redesenha o sufixo `.clear` e o helper, que dependem do texto.
          setState(() {});
          _search(text);
        },
        onTap: _handleFieldTap,
        onFieldSubmitted: (_) => _selectHighlighted(),
        onSave: widget.onSave,
        validator: widget.fieldValidator,
      ),
    );
    if (quickOption == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.xs,
      children: [
        field,
        Semantics(
          identifier: quickOption.semanticsIdentifier,
          child: TextButton.icon(
            onPressed: widget.enabled && !_isSelected && !_isBusy
                ? () => unawaited(_createQuickOption(quickOption.name))
                : null,
            icon: const Icon(Icons.label_off_outlined, size: 18),
            label: Text(quickOption.label),
          ),
        ),
      ],
    );
  }
}
