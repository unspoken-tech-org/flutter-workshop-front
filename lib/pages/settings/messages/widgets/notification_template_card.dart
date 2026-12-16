import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_placeholder_insertion.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_template_draft.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Card de um template de mensagem: toggle, texto, variáveis, prévia e ações.
class NotificationTemplateCard extends StatefulWidget {
  const NotificationTemplateCard({
    super.key,
    required this.draft,
    required this.isMutating,
    required this.isWorking,
    required this.onBodyChanged,
    required this.onEnabledChanged,
    required this.onRestoreDefault,
    required this.onSave,
    this.switchesEnabled = true,
  });

  final NotificationTemplateDraft draft;
  final bool isMutating;
  final bool isWorking;
  final ValueChanged<String> onBodyChanged;
  final ValueChanged<bool> onEnabledChanged;
  final VoidCallback onRestoreDefault;
  final VoidCallback onSave;

  /// O envio automático só pode ser ligado/desligado com o WhatsApp conectado.
  final bool switchesEnabled;

  @override
  State<NotificationTemplateCard> createState() =>
      _NotificationTemplateCardState();
}

class _NotificationTemplateCardState extends State<NotificationTemplateCard> {
  late final NotificationTemplateController _bodyController;
  final FocusNode _bodyFocusNode = FocusNode();

  String get _key => widget.draft.key;

  String _identifier(String element) => 'settings.messages.$_key.$element';

  @override
  void initState() {
    super.initState();
    _bodyController = NotificationTemplateController(text: widget.draft.body);
  }

  @override
  void didUpdateWidget(covariant NotificationTemplateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final externalBody = widget.draft.body;
    if (externalBody == _bodyController.templateText) return;

    // "Restaurar padrão" e o trim ao salvar chegam por fora do campo; sincroniza
    // depois do frame para não notificar o formulário durante o build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _bodyController.templateText == externalBody) return;
      _bodyController.setPlainText(externalBody);
    });
  }

  @override
  void dispose() {
    _bodyController.dispose();
    _bodyFocusNode.dispose();
    super.dispose();
  }

  void _insertPlaceholder(NotificationPlaceholder placeholder) {
    final current = _bodyController.value;
    final inserted = insertNotificationPlaceholder(
      text: current.text,
      selection: current.selection,
      token: placeholder.token,
    );
    _bodyController.value = inserted;
    widget.onBodyChanged(_bodyController.templateText);
    _bodyFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final preview = renderNotificationTemplatePreview(draft.body).trim();
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 800;
    final compactPadding = width < 640;

    return WsCard(
      semanticsIdentifier: _identifier('card'),
      padding: EdgeInsets.all(mobile ? 16 : (compactPadding ? 20 : 24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.lg,
        children: [
          _TemplateHeader(
            draft: draft,
            isMutating: widget.isMutating,
            switchesEnabled: widget.switchesEnabled,
            semanticsIdentifier: _identifier('enabled'),
            onEnabledChanged: widget.onEnabledChanged,
          ),
          NotificationTemplateField(
            semanticsIdentifier: _identifier('body'),
            headerLabel: 'Mensagem',
            controller: _bodyController,
            focusNode: _bodyFocusNode,
            maxLength: NotificationTemplate.maxBodyLength,
            hintText: 'Digite a mensagem que o cliente receberá',
            onChanged: widget.onBodyChanged,
          ),
          _PlaceholdersBlock(
            draftKey: draft.key,
            semanticsPrefix: _identifier('placeholder'),
            enabled: !widget.isMutating,
            onInsert: _insertPlaceholder,
          ),
          _PreviewBlock(
            semanticsIdentifier: _identifier('preview'),
            text: preview.isEmpty
                ? 'Digite a mensagem para ver a prévia.'
                : preview,
            isEmpty: preview.isEmpty,
          ),
          _TemplateActions(
            draft: draft,
            isMutating: widget.isMutating,
            isWorking: widget.isWorking,
            restoreSemanticsIdentifier: _identifier('restore'),
            restoreDialogSemanticsPrefix: _identifier('restoreDialog'),
            saveSemanticsIdentifier: _identifier('save'),
            onRestoreDefault: widget.onRestoreDefault,
            onSave: widget.onSave,
          ),
        ],
      ),
    );
  }
}

class _TemplateHeader extends StatelessWidget {
  const _TemplateHeader({
    required this.draft,
    required this.isMutating,
    required this.switchesEnabled,
    required this.semanticsIdentifier,
    required this.onEnabledChanged,
  });

  final NotificationTemplateDraft draft;
  final bool isMutating;
  final bool switchesEnabled;
  final String semanticsIdentifier;
  final ValueChanged<bool> onEnabledChanged;

  @override
  Widget build(BuildContext context) {
    final updatedAt = draft.template.updatedAt;
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              draft.title,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            if (notificationTemplateStatus(draft.key) case final status?)
              Semantics(
                identifier: 'settings.messages.${draft.key}.statusBadge',
                child: WsStatusBadge(
                  status: status,
                  fontSize: 12,
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 10,
                  ),
                ),
              ),
          ],
        ),
        if (draft.description.isNotEmpty)
          Text(
            draft.description,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
        if (updatedAt != null)
          Text(
            'Atualizado em ${BrFormat.date(updatedAt)}',
            style: WsTextStyles.labelMd.copyWith(
              fontFamily: WsFonts.mono,
              color: WsColors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );

    final enabledLabel = Text(
      draft.enabled ? 'Envio automático ativo' : 'Envio automático desativado',
      style: WsTextStyles.bodySm.copyWith(
        color: draft.enabled ? WsColors.textPrimary : WsColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
    final switchWidget = Semantics(
      identifier: semanticsIdentifier,
      child: Tooltip(
        message: switchesEnabled
            ? 'Ativar ou desativar o envio automático'
            : 'Conecte o WhatsApp para ativar o envio automático',
        child: Switch(
          value: draft.enabled,
          // Desligar continua permitido com o WhatsApp desconectado.
          onChanged: isMutating || (!switchesEnabled && !draft.enabled)
              ? null
              : onEnabledChanged,
        ),
      ),
    );
    final toggle = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Flexible(child: enabledLabel),
        switchWidget,
      ],
    );
    final mobile = MediaQuery.sizeOf(context).width < 800;

    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          texts,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: WsColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              border: Border.all(color: WsColors.border),
            ),
            child: Row(
              children: [
                Expanded(child: enabledLabel),
                const SizedBox(width: 10),
                switchWidget,
              ],
            ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (MediaQuery.sizeOf(context).width < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.md,
            children: [texts, toggle],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.lg,
          children: [
            Expanded(child: texts),
            toggle,
          ],
        );
      },
    );
  }
}

class _PlaceholdersBlock extends StatelessWidget {
  const _PlaceholdersBlock({
    required this.draftKey,
    required this.semanticsPrefix,
    required this.enabled,
    required this.onInsert,
  });

  final String draftKey;
  final String semanticsPrefix;
  final bool enabled;
  final ValueChanged<NotificationPlaceholder> onInsert;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.sm,
      children: [
        Text(
          'Inserir variável',
          style: WsTextStyles.labelMd.copyWith(color: WsColors.textMuted),
        ),
        Wrap(
          spacing: WsSpacing.sm,
          runSpacing: WsSpacing.sm,
          children: [
            for (final placeholder in NotificationPlaceholder.values)
              _PlaceholderPill(
                key: ValueKey('$draftKey.${placeholder.key}'),
                semanticsIdentifier: '$semanticsPrefix.${placeholder.key}',
                placeholder: placeholder,
                enabled: enabled,
                onTap: () => onInsert(placeholder),
              ),
          ],
        ),
      ],
    );
  }
}

class _PlaceholderPill extends StatelessWidget {
  const _PlaceholderPill({
    super.key,
    required this.semanticsIdentifier,
    required this.placeholder,
    required this.enabled,
    required this.onTap,
  });

  final String semanticsIdentifier;
  final NotificationPlaceholder placeholder;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = notificationPlaceholderColors(placeholder);
    final mobile = MediaQuery.sizeOf(context).width < 800;
    final pill = WsTouchTarget(
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(color: foreground.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onTap: enabled ? onTap : null,
          hoverColor: foreground.withValues(alpha: 0.08),
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: mobile ? 12 : 10,
              vertical: mobile ? 12 : 4,
            ),
            child: Text(
              placeholder.key,
              style: WsTextStyles.labelMd.copyWith(
                fontFamily: WsFonts.mono,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      enabled: enabled,
      child: Tooltip(
        message: 'Inserir ${placeholder.label}',
        child: enabled ? pill : Opacity(opacity: 0.5, child: pill),
      ),
    );
  }
}

class _PreviewBlock extends StatelessWidget {
  const _PreviewBlock({
    required this.semanticsIdentifier,
    required this.text,
    required this.isEmpty,
  });

  final String semanticsIdentifier;
  final String text;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        border: Border.all(color: WsColors.border),
        borderRadius: BorderRadius.circular(mobile ? WsRadius.md : WsRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            spacing: 6,
            children: [
              const Icon(Symbols.forum, size: 16, color: WsColors.textMuted),
              Flexible(
                child: Text(
                  'PRÉVIA COM DADOS DE EXEMPLO',
                  style: WsTextStyles.labelMd.copyWith(
                    color: WsColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            identifier: semanticsIdentifier,
            container: true,
            child: Text(
              text,
              style: WsTextStyles.bodySm.copyWith(
                color: isEmpty ? WsColors.textMuted : WsColors.textPrimary,
                fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateActions extends StatelessWidget {
  const _TemplateActions({
    required this.draft,
    required this.isMutating,
    required this.isWorking,
    required this.restoreSemanticsIdentifier,
    required this.restoreDialogSemanticsPrefix,
    required this.saveSemanticsIdentifier,
    required this.onRestoreDefault,
    required this.onSave,
  });

  final NotificationTemplateDraft draft;
  final bool isMutating;
  final bool isWorking;
  final String restoreSemanticsIdentifier;
  final String restoreDialogSemanticsPrefix;
  final String saveSemanticsIdentifier;
  final VoidCallback onRestoreDefault;
  final VoidCallback onSave;

  /// Restaurar descarta o texto atual: confirma antes de disparar a ação.
  Future<void> _confirmRestore(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WsDialog(
        title: 'Substituir pela mensagem padrão?',
        subtitle: 'O texto atual será perdido.',
        icon: Symbols.restart_alt,
        tone: WsDialogTone.warning,
        semanticsPrefix: restoreDialogSemanticsPrefix,
        body: Text(
          'A mensagem voltará ao texto padrão. Salve depois de restaurar para '
          'aplicar a alteração.',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier: '$restoreDialogSemanticsPrefix.cancel',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Restaurar padrão',
          icon: Symbols.restart_alt,
          semanticsIdentifier: '$restoreDialogSemanticsPrefix.confirm',
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        onClose: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (confirmed == true) onRestoreDefault();
  }

  Widget _mobileActionButton({
    required Widget icon,
    required String label,
    required VoidCallback? onPressed,
    required bool filled,
  }) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        icon,
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1),
          ),
        ),
      ],
    );
    final style = filled
        ? FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            textStyle: WsTextStyles.bodySm.copyWith(
              fontWeight: FontWeight.w600,
            ),
          )
        : OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            foregroundColor: WsColors.textPrimary,
            backgroundColor: WsColors.surface,
            textStyle: WsTextStyles.bodySm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          );
    return filled
        ? FilledButton(onPressed: onPressed, style: style, child: child)
        : OutlinedButton(onPressed: onPressed, style: style, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final canRestore = !isMutating && !draft.isDefaultBody;
    final mobile = MediaQuery.sizeOf(context).width < 800;

    final restore = Semantics(
      identifier: restoreSemanticsIdentifier,
      button: true,
      child: mobile
          ? _mobileActionButton(
              filled: false,
              onPressed: canRestore ? () => _confirmRestore(context) : null,
              icon: Icon(
                Symbols.restart_alt,
                size: 16,
                color: canRestore ? WsColors.textSecondary : WsColors.textMuted,
              ),
              label: 'Restaurar padrão',
            )
          : OutlinedButton.icon(
              onPressed: canRestore ? () => _confirmRestore(context) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: WsColors.textPrimary,
                backgroundColor: WsColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                iconSize: 16,
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: Icon(
                Symbols.restart_alt,
                size: 16,
                color: canRestore ? WsColors.textSecondary : WsColors.textMuted,
              ),
              label: const Text('Restaurar padrão'),
            ),
    );

    final save = Semantics(
      identifier: saveSemanticsIdentifier,
      button: true,
      child: mobile
          ? _mobileActionButton(
              filled: true,
              onPressed: isMutating || !draft.isBodyDirty ? null : onSave,
              icon: isWorking
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : const Icon(Symbols.save, size: 16),
              label: isWorking ? 'Salvando...' : 'Salvar',
            )
          : FilledButton.icon(
              onPressed: isMutating || !draft.isBodyDirty ? null : onSave,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                iconSize: 16,
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: isWorking
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : const Icon(Symbols.save, size: 16),
              label: Text(isWorking ? 'Salvando...' : 'Salvar'),
            ),
    );

    return Container(
      padding: const EdgeInsets.only(top: WsSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: mobile
          ? Row(
              spacing: 10,
              children: [
                Expanded(child: restore),
                Expanded(child: save),
              ],
            )
          : Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: WsSpacing.sm,
              children: [restore, save],
            ),
    );
  }
}

/// Status da OS que dispara cada template, exibido no cabeçalho do card.
StatusEnum? notificationTemplateStatus(String key) => switch (key) {
  'SERVICE_ORDER_CREATED' => StatusEnum.newDevice,
  'SERVICE_ORDER_READY' => StatusEnum.ready,
  _ => null,
};
