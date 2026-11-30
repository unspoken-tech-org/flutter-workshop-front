import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Card de cliente da listagem (D-15): avatar, nome, ID e contatos.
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
      child: Row(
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
          style: WsTextStyles.h4,
        ),
        Text(
          'ID #${customer.customerId}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: WsColors.textSecondary,
          ),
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
          text: customer.cpf.isEmpty ? 'Sem CPF' : BrFormat.cpf(customer.cpf),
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
            style: WsTextStyles.body2.copyWith(
              color: muted ? WsColors.textMuted : WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
