import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';

/// Modal de confirmação para desfazer o encerramento dentro da janela de 4h.
class UndoClosureDialog extends StatelessWidget {
  final int orderId;
  final Duration remaining;

  const UndoClosureDialog({
    super.key,
    required this.orderId,
    required this.remaining,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int orderId,
    required Duration remaining,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => UndoClosureDialog(orderId: orderId, remaining: remaining),
    );
  }

  String _formatRemaining(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes.toString().padLeft(2, '0')}min';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 560 ? width : 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFFEF3C7),
                    foregroundColor: Colors.orange.shade800,
                    child: const Icon(Icons.undo, size: 22),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          'Desfazer encerramento',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          'OS #$orderId · Janela restante: ${_formatRemaining(remaining)}',
                          style: const TextStyle(color: WsColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.orderDetails.undoClosure.close',
                    child: IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text(
                      'O QUE ACONTECE AO CONFIRMAR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: WsColors.textSecondary,
                      ),
                    ),
                    Text(
                      '• O status da OS volta para "Em andamento".',
                      style: TextStyle(
                        fontSize: 13,
                        color: WsColors.textPrimary,
                      ),
                    ),
                    Text(
                      '• A data de saída será limpa automaticamente.',
                      style: TextStyle(
                        fontSize: 13,
                        color: WsColors.textPrimary,
                      ),
                    ),
                    Text(
                      '• Os campos operacionais e contatos voltam a ficar editáveis.',
                      style: TextStyle(
                        fontSize: 13,
                        color: WsColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  Semantics(
                    identifier: 'proto.orderDetails.undoClosure.cancel',
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.orderDetails.undoClosure.confirm',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.orange.shade700,
                        minimumSize: const Size(168, 40),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.undo, size: 18),
                      label: const Text('Desfazer encerramento'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
