import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Card de cliente da listagem (D-15): avatar, nome, ID, contatos e selos de
/// atividade (aparelhos, OS abertas e última visita).
class CustomerListCard extends StatelessWidget {
  final MinifiedCustomerModel customer;
  final VoidCallback onTap;

  const CustomerListCard({
    super.key,
    required this.customer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      semanticsIdentifier: 'customersList.card.${customer.customerId}',
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              _Avatar(name: customer.name),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    _NameAndId(customer: customer),
                    _ContactsWrap(customer: customer),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: WsColors.textSecondary,
                size: 20,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 54),
            child: _ActivityBadges(customer: customer),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;

  const _Avatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return CircleAvatar(
      radius: 20,
      backgroundColor: WsColors.primaryTint,
      foregroundColor: WsColors.primaryDark,
      child: Text(
        trimmed.isEmpty ? '?' : trimmed[0].toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _NameAndId extends StatelessWidget {
  final MinifiedCustomerModel customer;

  const _NameAndId({required this.customer});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          customer.name.capitalizeAllWords,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WsTextStyles.cardTitle,
        ),
        Text(
          'ID #${customer.customerId}',
          style: WsTextStyles.badge.copyWith(color: WsColors.textSecondary),
        ),
      ],
    );
  }
}

class _ContactsWrap extends StatelessWidget {
  final MinifiedCustomerModel customer;

  const _ContactsWrap({required this.customer});

  @override
  Widget build(BuildContext context) {
    final email = customer.email;
    final hasEmail = email != null && email.isNotEmpty;
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _InlineMeta(
          icon: Icons.badge_outlined,
          text: customer.cpf.isEmpty
              ? 'Sem CPF/CNPJ'
              : BrFormat.document(customer.cpf),
          muted: customer.cpf.isEmpty,
        ),
        _InlineMeta(
          icon: Icons.phone_outlined,
          text: customer.mainPhone.isEmpty
              ? 'Sem telefone'
              : BrFormat.phone(customer.mainPhone),
          muted: customer.mainPhone.isEmpty,
        ),
        _InlineMeta(
          icon: Icons.email_outlined,
          text: hasEmail ? email : 'Sem e-mail',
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
      spacing: 8,
      runSpacing: 6,
      children: [
        _ActivityPill(
          icon: Icons.handyman_outlined,
          label: _deviceCountLabel(customer.devicesCount),
          background: WsColors.surfaceSubtle,
          foreground: customer.devicesCount == 0
              ? WsColors.textSecondary
              : WsColors.textPrimary,
        ),
        if (customer.openOrdersCount > 0)
          _ActivityPill(
            icon: Icons.build_circle_outlined,
            label: _plural(customer.openOrdersCount, 'OS aberta', 'OS abertas'),
            background: WsColors.primaryTint,
            foreground: WsColors.primary,
          ),
        if (lastVisitDate != null)
          _ActivityPill(
            icon: Icons.history,
            label: 'Última visita: ${BrFormat.date(lastVisitDate)}',
            background: WsColors.surfaceSubtle,
            foreground: WsColors.textSecondary,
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
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const _ActivityPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(side: BorderSide(color: WsColors.border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 13, color: foreground),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.badge.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool muted;

  const _InlineMeta({
    required this.icon,
    required this.text,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = muted ? WsColors.textMuted : WsColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 15, color: color),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.bodySmall.copyWith(
              color: muted ? WsColors.textMuted : WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
