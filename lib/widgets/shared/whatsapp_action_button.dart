import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_brand_colors.dart';
import 'package:flutter_workshop_front/core/whatsapp/whatsapp_link.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_icon.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre uma URI externa; injetável para os testes não dependerem do plugin.
typedef WhatsAppUriLauncher = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Atalho de WhatsApp (`wa.me`) exibido ao lado de um telefone.
///
/// O ícone só aparece quando o telefone permite montar um link válido. O
/// toque abre a conversa em um app externo e dispara [onLaunched], usado pelo
/// Detalhe da OS para abrir o registro de contato já pré-preenchido.
class WhatsAppActionButton extends StatelessWidget {
  final String phone;

  /// `Semantics.identifier` estável da tela (`<page>.<element>`).
  final String semanticsIdentifier;

  /// Rótulo do telefone (apelido ou "Telefone principal") para o tooltip.
  final String? phoneLabel;

  /// Chamado depois da tentativa de abrir o link, com ou sem sucesso.
  final VoidCallback? onLaunched;

  /// Sobrescrito nos testes para capturar a URI aberta.
  final WhatsAppUriLauncher launcher;

  /// Mensagem pré-preenchida na conversa (`?text=`), quando houver.
  final String? message;

  /// Rótulo opcional: com ele o atalho vira um botão com texto, usado no
  /// fallback manual de notificações com falha.
  final String? label;

  /// Tamanho do atalho no desktop; o padrão compacto é 24×24 para alinhar com
  /// a altura da linha de telefone e com o botão de copiar.
  final Size? desktopButtonSize;

  /// Tamanho do ícone no desktop (padrão 18).
  final double? desktopIconSize;

  const WhatsAppActionButton({
    super.key,
    required this.phone,
    required this.semanticsIdentifier,
    this.phoneLabel,
    this.onLaunched,
    this.launcher = _launchExternal,
    this.message,
    this.label,
    this.desktopButtonSize,
    this.desktopIconSize,
  });

  String get _tooltip {
    final label = (phoneLabel ?? '').trim();
    if (label.isEmpty) return 'Abrir conversa no WhatsApp';
    return 'Abrir conversa no WhatsApp · $label';
  }

  Future<void> _launch(Uri uri) async {
    var opened = false;
    try {
      opened = await launcher(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      SnackBarUtil().showError('Não foi possível abrir o WhatsApp.');
    }
  }

  /// Dispara a abertura do link e, sem esperar o app externo, o registro
  /// assistido. Assim o modal já fica pronto quando o usuário volta para o
  /// aplicativo, e uma plataforma sem suporte a `url_launcher` não bloqueia o
  /// registro do contato.
  void _open() {
    final uri = WhatsAppLink.buildUri(phone, text: message);
    if (uri == null) return;
    unawaited(_launch(uri));
    onLaunched?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (WhatsAppLink.normalizePhone(phone) == null) {
      return const SizedBox.shrink();
    }

    final buttonLabel = label;
    if (buttonLabel != null) {
      return Tooltip(
        message: _tooltip,
        child: Semantics(
          identifier: semanticsIdentifier,
          button: true,
          child: OutlinedButton.icon(
            onPressed: _open,
            style: OutlinedButton.styleFrom(
              foregroundColor: WsBrandColors.whatsappTeal,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              enabledMouseCursor: SystemMouseCursors.click,
            ).touchSafe(context),
            icon: const WhatsAppIcon(size: 16),
            label: Text(buttonLabel),
          ),
        ),
      );
    }

    // Mobile recebe alvo de toque confortável (44x44); no desktop o atalho
    // continua compacto para não inflar as linhas de telefone.
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final desktopSize = desktopButtonSize;
    final customDesktopSize = !isMobile && desktopSize != null;

    return Tooltip(
      message: _tooltip,
      child: Semantics(
        identifier: semanticsIdentifier,
        button: true,
        label: _tooltip,
        child: IconButton(
          onPressed: _open,
          mouseCursor: SystemMouseCursors.click,
          icon: WhatsAppIcon(size: isMobile ? 22 : (desktopIconSize ?? 18)),
          visualDensity: customDesktopSize
              ? null
              : isMobile
              ? VisualDensity.standard
              : VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: customDesktopSize
              ? null
              : isMobile
              ? const BoxConstraints(minWidth: 44, minHeight: 44)
              : const BoxConstraints.tightFor(width: 24, height: 24),
          style: customDesktopSize
              ? IconButton.styleFrom(
                  fixedSize: desktopSize,
                  minimumSize: desktopSize,
                  maximumSize: desktopSize,
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  enabledMouseCursor: SystemMouseCursors.click,
                )
              : IconButton.styleFrom(
                  enabledMouseCursor: SystemMouseCursors.click,
                ),
        ),
      ),
    );
  }
}
