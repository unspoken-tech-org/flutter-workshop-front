import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_placeholder_insertion.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';

/// Modal de confirmação da transição para `PRONTO` quando o template
/// `SERVICE_ORDER_READY` está habilitado.
///
/// Oferece o envio automático da mensagem (marcado por padrão), o telefone que
/// a recebe e a prévia já renderizada com os dados da OS. A edição vale só
/// para este envio (`customMessage`), sem alterar o template global.
/// Com [blockedReasons] o envio fica desmarcado e desabilitado (template
/// desabilitado ou WhatsApp desconectado), com o aviso correspondente.
/// Devolve `null` quando o usuário cancela.
class ReadyNotificationDialog extends StatefulWidget {
  final int orderId;
  final String renderedMessage;
  final String? templateBody;
  final NotificationTemplateVariables? variables;
  final List<CustomerPhones> customerPhones;
  final List<String> blockedReasons;

  /// `true` quando a tela de detalhes está em modo de edição (alterações
  /// ainda não salvas): a prévia usa os dados persistidos da OS — os mesmos
  /// que a API usa no envio — então avisamos perto da prévia.
  final bool hasUnsavedChanges;

  const ReadyNotificationDialog({
    super.key,
    required this.orderId,
    required this.renderedMessage,
    this.templateBody,
    this.variables,
    required this.customerPhones,
    this.blockedReasons = const [],
    this.hasUnsavedChanges = false,
  });

  static const String semanticsPrefix = 'orderDetails.readyNotification';

  static Future<StatusChangeNotification?> show(
    BuildContext context, {
    required int orderId,
    required String renderedMessage,
    String? templateBody,
    NotificationTemplateVariables? variables,
    required List<CustomerPhones> customerPhones,
    List<String> blockedReasons = const [],
    bool hasUnsavedChanges = false,
  }) {
    return showDialog<StatusChangeNotification>(
      context: context,
      builder: (_) => ReadyNotificationDialog(
        orderId: orderId,
        renderedMessage: renderedMessage,
        templateBody: templateBody,
        variables: variables,
        customerPhones: customerPhones,
        blockedReasons: blockedReasons,
        hasUnsavedChanges: hasUnsavedChanges,
      ),
    );
  }

  @override
  State<ReadyNotificationDialog> createState() =>
      _ReadyNotificationDialogState();
}

class _ReadyNotificationDialogState extends State<ReadyNotificationDialog> {
  static const _prefix = ReadyNotificationDialog.semanticsPrefix;

  late final NotificationTemplateController _messageController =
      NotificationTemplateController(
        text: widget.templateBody ?? widget.renderedMessage,
      );
  final FocusNode _messageFocusNode = FocusNode();
  late bool _notify = _canNotify;
  bool _editing = false;
  int? _phoneId;

  /// `true` quando o template e o WhatsApp permitem o envio automático.
  bool get _canNotify => widget.blockedReasons.isEmpty;

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocusNode.dispose();
    super.dispose();
  }

  void _insertPlaceholder(NotificationPlaceholder placeholder) {
    final current = _messageController.value;
    _messageController.value = insertNotificationPlaceholder(
      text: current.text,
      selection: current.selection,
      token: placeholder.token,
    );
    _messageFocusNode.requestFocus();
  }

  static const maxMessageLength = 4096;

  String? _lengthError;

  /// Renderiza [raw] com os dados reais da OS, reutilizando a mesma regra do
  /// envio ([NotificationTemplateVariables.applyTo]).
  String _renderDraft(String raw) {
    final variables = widget.variables;
    return variables != null ? variables.applyTo(raw) : raw;
  }

  void _confirm() {
    final raw = _messageController.templateText.trim();
    final resolved = _renderDraft(raw).trim();
    if (_canNotify &&
        _notify &&
        _editing &&
        resolved.length > maxMessageLength) {
      setState(
        () => _lengthError =
            'A mensagem final tem ${resolved.length} caracteres; o limite é '
            '$maxMessageLength.',
      );
      return;
    }
    final isCustom =
        _editing && resolved.isNotEmpty && resolved != widget.renderedMessage;
    Navigator.of(context).pop(
      StatusChangeNotification(
        notifyCustomer: _canNotify && _notify,
        notifyPhoneId: _canNotify && _notify
            ? (_phoneId ?? defaultNotifyPhoneId(widget.customerPhones))
            : null,
        customMessage: isCustom ? resolved : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WsDialog(
      title: 'Marcar OS como Pronto',
      subtitle: orderCodeLabel(widget.orderId),
      icon: Icons.task_alt,
      tone: WsDialogTone.success,
      size: WsDialogSize.lg,
      semanticsPrefix: _prefix,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: WsSpacing.md,
        children: [
          NotifyCustomerControls(
            semanticsPrefix: _prefix,
            title: 'Avisar o cliente por WhatsApp',
            subtitle: 'Mensagem automática de OS pronta para retirada.',
            notify: _notify,
            onNotifyChanged: (value) =>
                setState(() => _notify = _canNotify && value),
            phones: widget.customerPhones,
            selectedPhoneId: _phoneId,
            onPhoneChanged: (value) => setState(() => _phoneId = value),
            blockedReasons: widget.blockedReasons,
          ),
          if (_notify) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: WsSpacing.sm,
              runSpacing: WsSpacing.xs,
              children: [
                Text(
                  _editing
                      ? 'Prévia da mensagem (atualiza ao editar)'
                      : 'Prévia da mensagem',
                  style: WsTextStyles.fieldLabel.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
                if (!_editing)
                  Semantics(
                    identifier: '$_prefix.editMessage',
                    child: TextButton.icon(
                      onPressed: () => setState(() => _editing = true),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Editar só para este envio'),
                    ),
                  ),
              ],
            ),
            if (widget.hasUnsavedChanges && _notify)
              Semantics(
                identifier: '$_prefix.staleDataHint',
                child: Text(
                  'A mensagem usa os dados salvos da OS',
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ),
            if (_editing) ...[
              NotificationTemplateField(
                semanticsIdentifier: '$_prefix.messageInput',
                controller: _messageController,
                focusNode: _messageFocusNode,
                maxLength: maxMessageLength,
                hintText: 'Mensagem enviada ao cliente',
              ),
              if (_lengthError != null)
                Semantics(
                  identifier: '$_prefix.messageTooLong',
                  child: Text(
                    _lengthError!,
                    style: WsTextStyles.caption.copyWith(
                      color: WsColors.dangerText,
                    ),
                  ),
                ),
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: WsSpacing.sm,
                children: [
                  for (final placeholder in NotificationPlaceholder.values)
                    Semantics(
                      identifier: '$_prefix.placeholder.${placeholder.key}',
                      button: true,
                      child: ActionChip(
                        key: ValueKey('$_prefix.${placeholder.key}'),
                        label: Text(placeholder.key),
                        backgroundColor: notificationPlaceholderColors(
                          placeholder,
                        ).$1,
                        labelStyle: TextStyle(
                          color: notificationPlaceholderColors(placeholder).$2,
                          fontWeight: FontWeight.w600,
                        ),
                        tooltip: 'Inserir ${placeholder.label}',
                        onPressed: () => _insertPlaceholder(placeholder),
                      ),
                    ),
                ],
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _messageController,
                builder: (context, _, _) {
                  final resolved = _renderDraft(
                    _messageController.templateText,
                  );
                  return _ReadyMessagePreview(
                    semanticsIdentifier: '$_prefix.preview',
                    text: resolved,
                  );
                },
              ),
            ] else
              _ReadyMessagePreview(
                semanticsIdentifier: '$_prefix.preview',
                text: widget.renderedMessage,
              ),
          ],
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: '$_prefix.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: _notify ? 'Marcar como Pronto e avisar' : 'Marcar como Pronto',
        icon: Icons.check,
        semanticsIdentifier: '$_prefix.confirm',
        onPressed: _confirm,
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}

/// Prévia da mensagem com os placeholders já substituídos pelos dados da OS.
///
/// Usada tanto no modo leitura quanto no modo edição (neste, dentro de um
/// [ValueListenableBuilder] do controller, então atualiza a cada alteração do
/// texto ou inserção de variável). O [text] vazio mostra uma dica em itálico.
class _ReadyMessagePreview extends StatelessWidget {
  const _ReadyMessagePreview({
    required this.semanticsIdentifier,
    required this.text,
  });

  final String semanticsIdentifier;
  final String text;

  @override
  Widget build(BuildContext context) {
    final display = text.trim().isEmpty
        ? 'Digite a mensagem para ver a prévia.'
        : text;
    final isEmpty = text.trim().isEmpty;
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      child: WsDialogCallout(
        tone: WsDialogTone.success,
        icon: Icons.visibility_outlined,
        child: Text(
          display,
          style: WsTextStyles.body.copyWith(
            color: isEmpty ? WsColors.textMuted : WsColors.textPrimary,
            fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
          ),
        ),
      ),
    );
  }
}
