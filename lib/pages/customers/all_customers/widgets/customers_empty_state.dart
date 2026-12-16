import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_state_card.dart';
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
    return WsStateCard(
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
    return WsStateCard(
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
