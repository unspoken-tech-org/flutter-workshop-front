import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class DataStatisticCardWidget extends StatelessWidget {
  final String title;
  final int value;
  final IconData iconData;
  final Color iconColor;
  final Color backgroundIconColor;
  final int change;
  final VoidCallback onPressed;

  /// `Semantics.identifier` (`home.stats.<status>`).
  final String semanticsIdentifier;

  const DataStatisticCardWidget({
    super.key,
    required this.title,
    required this.value,
    required this.iconData,
    required this.iconColor,
    required this.backgroundIconColor,
    required this.change,
    required this.onPressed,
    required this.semanticsIdentifier,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 260,
          maxWidth: 260,
          minHeight: 150,
        ),
        child: HoverableCard(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.fieldLabel.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: backgroundIconColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(iconData, size: 24, color: iconColor),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.trending_up,
                      size: 13,
                      color: WsColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '+$change este mês',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.caption.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
