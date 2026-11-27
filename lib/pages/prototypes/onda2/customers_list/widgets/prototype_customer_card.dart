import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/models/customers_list_mock_data.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class PrototypeCustomerCard extends StatelessWidget {
  final MockCustomerListItem customer;
  final VoidCallback onTap;
  final bool compact;

  const PrototypeCustomerCard({
    super.key,
    required this.customer,
    required this.onTap,
    this.compact = false,
  });

  bool get _hasEmail => customer.email?.isNotEmpty ?? false;

  @override
  Widget build(BuildContext context) {
    final initial = customer.name.trim().isNotEmpty
        ? customer.name.trim()[0].toUpperCase()
        : '?';

    return Semantics(
      identifier: 'proto.customersList.card.${customer.customerId}',
      container: true,
      child: HoverableCard(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 12 : 14,
        ),
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: compact ? 18 : 20,
              backgroundColor: WsColors.primaryTint,
              foregroundColor: WsColors.primaryDark,
              child: Text(
                initial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: compact ? 4 : 6,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        customer.name.capitalizeAllWords,
                        style: WsTextStyles.h3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'ID #${customer.customerId}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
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
                        text: _hasEmail ? customer.email! : 'Sem e-mail',
                        muted: !_hasEmail,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: Colors.grey.shade600, size: 20),
          ],
        ),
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(
          icon,
          size: 15,
          color: muted ? Colors.grey.shade400 : Colors.grey.shade600,
        ),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.body2.copyWith(
              color: muted ? Colors.grey.shade400 : Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
