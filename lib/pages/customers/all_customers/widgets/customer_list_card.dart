import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Card de cliente da listagem (D-15 / Stitch "Clientes"): avatar com as duas
/// iniciais (primarySoft), nome + chip "ID #N", contatos com ícone e prefixo
/// de documento, selos de atividade sem ícone e chevron.
class CustomerListCard extends StatelessWidget {
  final MinifiedCustomerModel customer;
  final VoidCallback onTap;

  const CustomerListCard({
    super.key,
    required this.customer,
    required this.onTap,
  });

  bool get _hasEmail => customer.email?.isNotEmpty ?? false;

  bool get _isCnpj =>
      BrFormat.normalizeDocument(customer.cpf).length == CnpjValidator.length;

  String get _documentPrefix => _isCnpj ? 'CNPJ' : 'CPF';

  IconData get _documentIcon => _isCnpj ? Symbols.domain : Symbols.badge;

  @override
  Widget build(BuildContext context) {
    return WsCard(
      semanticsIdentifier: 'customersList.card.${customer.customerId}',
      padding: const EdgeInsets.all(20),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: WsSpacing.lg,
        children: [
          _Avatar(name: customer.name),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WsSpacing.sm,
              children: [
                _NameAndId(customer: customer),
                _ContactsWrap(
                  customer: customer,
                  documentPrefix: _documentPrefix,
                  documentIcon: _documentIcon,
                  hasEmail: _hasEmail,
                ),
                _ActivityBadges(customer: customer),
              ],
            ),
          ),
          const Icon(
            Symbols.chevron_right,
            size: 20,
            color: WsColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;

  const _Avatar({required this.name});

  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final word = words.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        shape: BoxShape.circle,
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Text(
        initials(name),
        style: WsTextStyles.titleSm.copyWith(color: WsColors.primary),
      ),
    );
  }
}

class _NameAndId extends StatelessWidget {
  final MinifiedCustomerModel customer;

  const _NameAndId({required this.customer});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          customer.name.capitalizeAllWords,
          style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: WsColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(WsRadius.xs),
            border: Border.all(color: WsColors.border),
          ),
          child: Text(
            'ID #${customer.customerId}',
            style: WsTextStyles.labelMd.copyWith(
              fontFamily: WsFonts.mono,
              color: WsColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactsWrap extends StatelessWidget {
  final MinifiedCustomerModel customer;
  final String documentPrefix;
  final IconData documentIcon;
  final bool hasEmail;

  const _ContactsWrap({
    required this.customer,
    required this.documentPrefix,
    required this.documentIcon,
    required this.hasEmail,
  });

  @override
  Widget build(BuildContext context) {
    final email = customer.email;
    return Wrap(
      spacing: WsSpacing.lg,
      runSpacing: 6,
      children: [
        if (customer.cpf.trim().isNotEmpty)
          _InlineMeta(
            icon: documentIcon,
            text: '$documentPrefix ${BrFormat.document(customer.cpf)}',
            monospace: true,
          ),
        if (customer.mainPhone.trim().isNotEmpty)
          _InlineMeta(
            icon: Symbols.call,
            text: BrFormat.phone(customer.mainPhone),
            monospace: true,
          ),
        _InlineMeta(
          icon: Symbols.mail,
          text: hasEmail ? email! : 'Sem e-mail',
          muted: !hasEmail,
        ),
      ],
    );
  }
}

class _ActivityBadges extends StatelessWidget {
  final MinifiedCustomerModel customer;

  const _ActivityBadges({required this.customer});

  @override
  Widget build(BuildContext context) {
    final lastVisitDate = customer.lastVisitDate;
    return Wrap(
      spacing: WsSpacing.sm,
      runSpacing: 6,
      children: [
        _ActivityPill(label: _deviceCountLabel(customer.devicesCount)),
        if (customer.openOrdersCount > 0)
          _ActivityPill(
            label: _plural(customer.openOrdersCount, 'OS aberta', 'OS abertas'),
            highlighted: true,
          ),
        if (lastVisitDate != null)
          _ActivityPill(
            label: 'Última visita: ${BrFormat.date(lastVisitDate)}',
          ),
      ],
    );
  }

  static String _deviceCountLabel(int count) =>
      count == 0 ? 'Sem aparelhos' : _plural(count, 'aparelho', 'aparelhos');

  static String _plural(int count, String singular, String plural) =>
      '$count ${count == 1 ? singular : plural}';
}

class _ActivityPill extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _ActivityPill({required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? WsColors.primary : WsColors.textSecondary;
    final background = highlighted
        ? WsColors.primaryTint
        : WsColors.surfaceContainerLow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(
          side: highlighted
              ? BorderSide.none
              : const BorderSide(color: WsColors.border),
        ),
      ),
      child: Text(
        label,
        style: WsTextStyles.labelMd.copyWith(
          color: foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool monospace;
  final bool muted;

  const _InlineMeta({
    required this.icon,
    required this.text,
    this.monospace = false,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = WsTextStyles.bodySm.copyWith(
      color: muted ? WsColors.textMuted : WsColors.textSecondary,
      fontFamily: monospace ? WsFonts.mono : null,
      fontFeatures: monospace ? const [FontFeature.tabularFigures()] : null,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 16, color: WsColors.textMuted),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle,
          ),
        ),
      ],
    );
  }
}
