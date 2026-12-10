import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

/// Decisão tomada no [SimilarCatalogDialog]; fechar sem decidir é `null`.
sealed class SimilarCatalogChoice {
  const SimilarCatalogChoice();
}

class UseSimilarCatalogItem extends SimilarCatalogChoice {
  final CatalogMatch match;

  const UseSimilarCatalogItem(this.match);
}

class CreateCatalogItemAnyway extends SimilarCatalogChoice {
  const CreateCatalogItemAnyway();
}

/// Aviso de que já existe um tipo, marca ou modelo parecido com [typedName].
///
/// Identificadores: `<semanticsPrefix>`, `<semanticsPrefix>.option.<id>`,
/// `<semanticsPrefix>.createAnyway` e `<semanticsPrefix>.close`.
class SimilarCatalogDialog extends StatelessWidget {
  final CatalogKind kind;
  final String typedName;
  final List<CatalogMatch> options;
  final String semanticsPrefix;

  const SimilarCatalogDialog({
    super.key,
    required this.kind,
    required this.typedName,
    required this.options,
    required this.semanticsPrefix,
  });

  static Future<SimilarCatalogChoice?> show(
    BuildContext context, {
    required CatalogKind kind,
    required String typedName,
    required List<CatalogMatch> options,
    required String semanticsPrefix,
  }) {
    return showDialog<SimilarCatalogChoice>(
      context: context,
      builder: (_) => SimilarCatalogDialog(
        kind: kind,
        typedName: typedName,
        options: options,
        semanticsPrefix: semanticsPrefix,
      ),
    );
  }

  String get _title => switch (kind) {
    CatalogKind.type => 'Já existe um tipo parecido',
    CatalogKind.brand => 'Já existe uma marca parecida',
    CatalogKind.model => 'Já existe um modelo parecido',
  };

  String get _question => switch ((kind, options.length)) {
    (CatalogKind.brand, 1) => 'É esta?',
    (CatalogKind.brand, _) => 'É uma destas?',
    (_, 1) => 'É este?',
    _ => 'É um destes?',
  };

  /// Na web as setas rolam a página em vez de mover o foco, então o diálogo
  /// as trata. A repetição do Enter é descartada: a tecla ainda pressionada
  /// no campo escolheria a primeira opção assim que o aviso abrisse.
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyRepeatEvent &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter)) {
      return KeyEventResult.handled;
    }
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowDown) {
      FocusManager.instance.primaryFocus?.nextFocus();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      FocusManager.instance.primaryFocus?.previousFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _choose(BuildContext context, SimilarCatalogChoice choice) {
    // Um segundo toque antes do próximo frame fecharia também a página.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop(choice);
  }

  @override
  Widget build(BuildContext context) {
    final name = typedName.capitalizeAllWords;

    return Semantics(
      identifier: semanticsPrefix,
      container: true,
      explicitChildNodes: true,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleKeyEvent,
        child: WsDialog(
          title: _title,
          subtitle: 'Você digitou “$name”. $_question',
          icon: Icons.content_copy,
          tone: WsDialogTone.warning,
          size: WsDialogSize.sm,
          semanticsPrefix: semanticsPrefix,
          secondaryAction: WsDialogAction(
            label: 'Criar "$name" mesmo assim',
            semanticsIdentifier: '$semanticsPrefix.createAnyway',
            onPressed: () => _choose(context, const CreateCatalogItemAnyway()),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.sm,
            children: [
              for (final (index, option) in options.indexed)
                SimilarCatalogOptionCard(
                  kind: kind,
                  match: option,
                  autofocus: index == 0,
                  semanticsIdentifier: '$semanticsPrefix.option.${option.id}',
                  onUse: () => _choose(context, UseSimilarCatalogItem(option)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Registro existente oferecido no [SimilarCatalogDialog].
class SimilarCatalogOptionCard extends StatefulWidget {
  final CatalogKind kind;
  final CatalogMatch match;
  final VoidCallback onUse;
  final String semanticsIdentifier;
  final bool autofocus;

  const SimilarCatalogOptionCard({
    super.key,
    required this.kind,
    required this.match,
    required this.onUse,
    required this.semanticsIdentifier,
    this.autofocus = false,
  });

  @override
  State<SimilarCatalogOptionCard> createState() =>
      _SimilarCatalogOptionCardState();
}

class _SimilarCatalogOptionCardState extends State<SimilarCatalogOptionCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final count = widget.match.deviceCount;

    return MergeSemantics(
      child: Semantics(
        identifier: widget.semanticsIdentifier,
        button: true,
        child: FocusableActionDetector(
          autofocus: widget.autofocus,
          onFocusChange: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onUse(),
            ),
            // Enter na web.
            ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
              onInvoke: (_) => widget.onUse(),
            ),
          },
          child: HoverableCard(
            onTap: widget.onUse,
            elevation: 0,
            elevationOnHover: 2,
            color: _focused ? WsColors.primaryTint : WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.md),
            borderSide: BorderSide(
              color: _focused ? WsColors.primary : WsColors.border,
              width: _focused ? 1.5 : 1,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: WsSpacing.lg,
              vertical: WsSpacing.md,
            ),
            child: Row(
              spacing: WsSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.match.name.capitalizeAllWords,
                        style: WsTextStyles.body.copyWith(
                          color: WsColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        count == 1 ? '1 aparelho' : '$count aparelhos',
                        style: WsTextStyles.caption.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  widget.kind == CatalogKind.brand ? 'Usar esta' : 'Usar este',
                  style: WsTextStyles.button.copyWith(color: WsColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
