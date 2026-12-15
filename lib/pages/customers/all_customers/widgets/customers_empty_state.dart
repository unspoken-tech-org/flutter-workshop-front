import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Estado "nenhum cliente encontrado" (Stitch "Clientes" — busca sem
/// resultado): card central com `person_search`, textos e "Limpar busca".
class CustomersEmptyState extends StatelessWidget {
  final VoidCallback onClearSearch;

  const CustomersEmptyState({super.key, required this.onClearSearch});

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WsColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: WsColors.border),
              ),
              child: const Icon(
                Symbols.person_search,
                size: 24,
                color: WsColors.textSecondary,
              ),
            ),
            const SizedBox(height: WsSpacing.md),
            Text(
              'Nenhum cliente encontrado.',
              textAlign: TextAlign.center,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            const SizedBox(height: WsSpacing.xs),
            Text(
              'Confira a busca ou cadastre um novo cliente.',
              textAlign: TextAlign.center,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            const SizedBox(height: WsSpacing.md),
            Semantics(
              identifier: 'customersList.emptyClear',
              button: true,
              child: OutlinedButton(
                onPressed: onClearSearch,
                child: const Text('Limpar busca'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
