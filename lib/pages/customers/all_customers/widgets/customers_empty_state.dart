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
  final bool compact;

  const CustomersEmptyState({
    super.key,
    required this.onClearSearch,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return _CustomersStateCard(
      icon: Symbols.person_search,
      title: 'Nenhum cliente encontrado.',
      message: 'Confira a busca ou cadastre um novo cliente.',
      compact: compact,
      action: Semantics(
        identifier: 'customersList.emptyClear',
        button: true,
        child: OutlinedButton(
          onPressed: onClearSearch,
          child: const Text('Limpar busca'),
        ),
      ),
    );
  }
}

/// Falha ao carregar a lista. Separada do estado vazio para não sugerir um
/// novo cadastro quando o cliente pode já existir.
class CustomersLoadErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final bool compact;

  const CustomersLoadErrorState({
    super.key,
    required this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return _CustomersStateCard(
      icon: Symbols.cloud_off,
      title: 'Não foi possível carregar os clientes.',
      message: 'Verifique a conexão e tente novamente.',
      compact: compact,
      action: Semantics(
        identifier: 'customersList.retry',
        button: true,
        child: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Symbols.refresh, size: 18),
          label: const Text('Tentar novamente'),
        ),
      ),
    );
  }
}

class _CustomersStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget action;
  final bool compact;

  const _CustomersStateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: compact
          ? const EdgeInsets.all(24)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 44 : 48,
              height: compact ? 44 : 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WsColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: WsColors.border),
              ),
              child: Icon(icon, size: 24, color: WsColors.textSecondary),
            ),
            const SizedBox(height: WsSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            const SizedBox(height: WsSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            const SizedBox(height: WsSpacing.md),
            action,
          ],
        ),
      ),
    );
  }
}
