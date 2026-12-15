import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/controllers/customer_detail_controller.dart';
import 'package:provider/provider.dart';

class EditActionButtons extends StatelessWidget {
  const EditActionButtons({
    super.key,
    required this.customerId,
    required this.onCancel,
    required this.onSave,
  });

  final int customerId;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CustomerDetailController>();
    final isEditing = controller.isEditing;
    final isSaving = controller.isSaving;

    if (isEditing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Semantics(
            identifier: 'customerDetail.cancel',
            child: ElevatedButton(
              onPressed: isSaving ? null : onCancel,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                ),
                foregroundColor: WsColors.textPrimary,
                backgroundColor: WsColors.surface,
              ),
              child: const Text('Cancelar'),
            ),
          ),
          const SizedBox(width: 16),
          Semantics(
            identifier: 'customerDetail.save',
            child: ElevatedButton(
              onPressed: isSaving ? null : onSave,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                ),
                backgroundColor: WsColors.primary,
                foregroundColor: WsColors.onPrimary,
                disabledBackgroundColor: WsColors.primary.withValues(
                  alpha: 0.5,
                ),
              ),
              child: isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : const Text('Salvar'),
            ),
          ),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Semantics(
          identifier: 'customerDetail.edit',
          child: ElevatedButton(
            onPressed: () => controller.setEditing(true),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(WsRadius.sm),
              ),
              foregroundColor: WsColors.textPrimary,
              backgroundColor: WsColors.surface,
            ),
            child: const Text('Editar'),
          ),
        ),
      ],
    );
  }
}
