import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// Ação escolhida na bottom sheet de sucesso da Nova OS.
enum NewOrderCreatedSheetAction { newOrder, openOrder }

final _sheetBarrierColor = WsColors.textPrimary.withValues(alpha: 0.4);

ButtonStyle _sheetOutlinedStyle() => OutlinedButton.styleFrom(
  minimumSize: const Size.fromHeight(44),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  foregroundColor: WsColors.textPrimary,
  backgroundColor: WsColors.surface,
  side: const BorderSide(color: WsColors.border),
  textStyle: WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500),
);

ButtonStyle _sheetPrimaryStyle({Color background = WsColors.primary}) =>
    FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: background,
      foregroundColor: WsColors.onPrimary,
      textStyle: WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500),
    );

/// Moldura comum das bottom sheets da Nova OS no mobile: alça, fundo branco,
/// borda superior, cantos arredondados e rolagem se o conteúdo não couber.
class _NewOrderSheetFrame extends StatelessWidget {
  const _NewOrderSheetFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: WsColors.borderStrong,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Flexible(child: SingleChildScrollView(child: child)),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet "Descartar o que foi preenchido?" (mobile).
Future<bool?> showNewOrderDiscardSheet(
  BuildContext context, {
  required bool leavingPage,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: WsColors.surface,
    barrierColor: _sheetBarrierColor,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
      side: BorderSide(color: WsColors.border),
    ),
    builder: (sheetContext) => _NewOrderSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Descartar o que foi preenchido?',
              style: WsTextStyles.headlineMd.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            leavingPage
                ? 'Os dados digitados serão perdidos.'
                : 'Os dados digitados neste passo serão perdidos.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.discardDialog.keep',
                  button: true,
                  child: OutlinedButton(
                    style: _sheetOutlinedStyle(),
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: const Text(
                      'Continuar editando',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.discardDialog.discard',
                  button: true,
                  child: FilledButton(
                    style: _sheetPrimaryStyle(background: WsColors.danger),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: const Text('Descartar', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Bottom sheet "Marcar como revisão fora da garantia" (mobile).
Future<bool?> showNewOrderRevisionExpiredSheet(
  BuildContext context, {
  required String originCode,
  required String warningMessage,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: WsColors.surface,
    barrierColor: _sheetBarrierColor,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
      side: BorderSide(color: WsColors.border),
    ),
    builder: (sheetContext) => _NewOrderSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: WsColors.warningTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  size: 22,
                  color: WsColors.warning,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Marcar como revisão fora da garantia',
                        style: WsTextStyles.headlineMd.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      'OS de origem $originCode',
                      style: WsTextStyles.labelMd.copyWith(
                        fontFamily: WsFonts.mono,
                        fontWeight: FontWeight.w500,
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            warningMessage,
            style: WsTextStyles.bodySm.copyWith(
              color: WsColors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A nova OS será vinculada à $originCode e a taxa de orçamento '
            'ficará zerada e bloqueada (revisão sem cobrança).',
            style: WsTextStyles.bodySm.copyWith(
              color: WsColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.revisionExpiredDialog.cancel',
                  button: true,
                  child: OutlinedButton(
                    style: _sheetOutlinedStyle(),
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: const Text('Cancelar', textAlign: TextAlign.center),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.revisionExpiredDialog.confirm',
                  button: true,
                  child: FilledButton(
                    style: _sheetPrimaryStyle(),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: const Text(
                      'Marcar mesmo assim',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Bottom sheet "OS aberta com sucesso!" (mobile).
Future<NewOrderCreatedSheetAction?> showNewOrderCreatedSheet(
  BuildContext context, {
  required String orderCode,
  required List<WsDialogSummaryItem> items,
}) {
  return showModalBottomSheet<NewOrderCreatedSheetAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: WsColors.surface,
    barrierColor: _sheetBarrierColor,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
      side: BorderSide(color: WsColors.border),
    ),
    builder: (sheetContext) => _NewOrderSheetFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: WsColors.successTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 22,
                  color: WsColors.success,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'OS aberta com sucesso!',
                        style: WsTextStyles.headlineMd.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Registro '),
                          TextSpan(
                            text: orderCode,
                            style: WsTextStyles.monoMd.copyWith(
                              fontWeight: FontWeight.w600,
                              color: WsColors.textPrimary,
                            ),
                          ),
                          const TextSpan(text: ' salvo na fila da bancada.'),
                        ],
                      ),
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: WsSpacing.lg),
          _SheetSummary(items: items),
          const SizedBox(height: WsSpacing.lg),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.dialogResetOrder',
                  button: true,
                  child: OutlinedButton(
                    style: _sheetOutlinedStyle(),
                    onPressed: () => Navigator.of(
                      sheetContext,
                    ).pop(NewOrderCreatedSheetAction.newOrder),
                    child: const Text('Nova OS', textAlign: TextAlign.center),
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  identifier: 'newOrder.dialogOpenOrder',
                  button: true,
                  child: FilledButton(
                    style: _sheetPrimaryStyle(),
                    onPressed: () => Navigator.of(
                      sheetContext,
                    ).pop(NewOrderCreatedSheetAction.openOrder),
                    child: const Text('Abrir OS', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _SheetSummary extends StatelessWidget {
  const _SheetSummary({required this.items});

  final List<WsDialogSummaryItem> items;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      identifier: 'newOrder.dialogSummary',
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: WsColors.surfaceContainerLow.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(WsRadius.md),
          border: Border.all(color: WsColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, thickness: 1, color: WsColors.border),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Text(
                      items[i].label,
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        items[i].value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: WsTextStyles.bodySm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
