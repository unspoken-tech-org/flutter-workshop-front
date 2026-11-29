import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/models/customers_list_mock_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

String _semanticsId(MockCustomerListItem c) =>
    'proto.customersList.card.${c.customerId}';

bool _hasEmail(MockCustomerListItem c) => c.email?.isNotEmpty ?? false;

/// Card de cliente da listagem (D-15, variação V2 "Com atividade"): avatar,
/// nome, ID e contatos, com selos de aparelhos, OS abertas e última OS.
class PrototypeCustomerCard extends StatelessWidget {
  final MockCustomerListItem customer;
  final VoidCallback onTap;

  const PrototypeCustomerCard({
    super.key,
    required this.customer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activity = CustomersListMockData.activityFor(customer.customerId);
    return WsCard(
      semanticsIdentifier: _semanticsId(customer),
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
            child: _ActivityChips(activity: activity),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- partes

String _plural(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';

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
  final MockCustomerListItem customer;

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
  final MockCustomerListItem customer;

  const _ContactsWrap({required this.customer});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _InlineMeta(
          icon: Icons.badge_outlined,
          text: BrFormat.cpf(customer.cpf),
        ),
        _InlineMeta(
          icon: Icons.phone_outlined,
          text: BrFormat.phone(customer.mainPhone),
        ),
        _InlineMeta(
          icon: Icons.email_outlined,
          text: _hasEmail(customer) ? customer.email! : 'Sem e-mail',
          muted: !_hasEmail(customer),
        ),
      ],
    );
  }
}

class _ActivityChips extends StatelessWidget {
  final MockCustomerActivity activity;

  const _ActivityChips({required this.activity});

  @override
  Widget build(BuildContext context) {
    if (activity.isNew) {
      return const _Pill(
        icon: Icons.fiber_new_outlined,
        label: 'Sem aparelhos',
        background: WsColors.surfaceSubtle,
        foreground: WsColors.textSecondary,
      );
    }
    final lastOrder = activity.lastOrderDate;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _Pill(
          icon: Icons.handyman_outlined,
          label: _plural(activity.devicesCount, 'aparelho', 'aparelhos'),
          background: WsColors.surfaceSubtle,
          foreground: WsColors.textPrimary,
        ),
        if (activity.openOrdersCount > 0)
          _Pill(
            icon: Icons.build_circle_outlined,
            label: _plural(activity.openOrdersCount, 'OS aberta', 'OS abertas'),
            background: WsColors.primaryTint,
            foreground: WsColors.primary,
          ),
        if (lastOrder != null)
          _Pill(
            icon: Icons.history,
            label: 'Última OS ${BrFormat.date(lastOrder)}',
            background: WsColors.surfaceSubtle,
            foreground: WsColors.textSecondary,
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const _Pill({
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
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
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
            style: WsTextStyles.body2.copyWith(
              color: muted ? WsColors.textMuted : WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
