import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

class DuplicatesHygieneBanner extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onReview;

  const DuplicatesHygieneBanner({
    super.key,
    required this.pendingCount,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.merge_type,
              size: 20,
              color: Colors.amber.shade900,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pendingCount possíveis aparelhos duplicados pendentes',
                  style: WsTextStyles.h5.copyWith(color: Colors.amber.shade900),
                ),
                const SizedBox(height: 2),
                Text(
                  'Revise aparelhos do mesmo cliente sem sobreposição de datas para unificar históricos.',
                  style: WsTextStyles.caption.copyWith(color: Colors.black87),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            identifier: 'proto.homeDashboard.duplicatesReview',
            child: OutlinedButton.icon(
              onPressed: onReview,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.amber.shade900,
                side: BorderSide(color: Colors.amber.shade700),
                backgroundColor: Colors.white,
              ),
              icon: const Icon(Icons.cleaning_services_outlined, size: 18),
              label: const Text('Revisar'),
            ),
          ),
        ],
      ),
    );
  }
}
