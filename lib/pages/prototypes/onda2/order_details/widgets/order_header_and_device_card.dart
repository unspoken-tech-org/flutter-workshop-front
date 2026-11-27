import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/widgets/device_status_chip.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

/// Cabeçalho da OS (#1423) com separação visual clara entre OS e Aparelho Físico.
class OrderHeaderAndDeviceCard extends StatelessWidget {
  final OrderDetailsPrototypeData data;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final ValueChanged<StatusEnum> onSelectStatus;
  final VoidCallback onEditPhysicalDevice;
  final ValueChanged<int> onTapOriginOrder;
  final VoidCallback onTapCustomer;

  const OrderHeaderAndDeviceCard({
    super.key,
    required this.data,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onSelectStatus,
    required this.onEditPhysicalDevice,
    required this.onTapOriginOrder,
    required this.onTapCustomer,
  });

  String _getMainPhone(List<CustomerPhones> phones) {
    final mainPhone =
        phones.firstWhereOrNull((p) => p.isMain) ?? phones.firstOrNull;
    if (mainPhone == null || mainPhone.number.isEmpty) return 'Não informado';
    return BrFormat.phone(mainPhone.number);
  }

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final physical = data.physicalDevice;
    final isClosed = dc.isClosed;
    final isDisposed = dc.deviceStatus == StatusEnum.disposed;
    final originOrderId = data.originOrderId;
    final warrantyExpiresAt = data.warrantyExpiresAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        // Linha principal da OS: Título, link de origem, ações Fase 4 e chips de status.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 12,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'OS #${dc.deviceId}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                  ),
                ),
                if (dc.revision)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      'REVISÃO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.red.shade700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                if (originOrderId != null)
                  Semantics(
                    identifier: 'proto.orderDetails.originOrderLink',
                    button: true,
                    child: InkWell(
                      onTap: () => onTapOriginOrder(originOrderId),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFC7D2FE)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            const Icon(
                              Icons.link,
                              size: 14,
                              color: WsColors.primary,
                            ),
                            Text(
                              'Origem: OS #$originOrderId',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: WsColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                // Espaço reservado para Fase 4 (desabilitados / preview).
                const _Phase4ActionButton(
                  semanticsIdentifier: 'proto.orderDetails.printOrder',
                  icon: Icons.print_outlined,
                  label: 'Imprimir OS',
                ),
                _Phase4ActionButton(
                  semanticsIdentifier: 'proto.orderDetails.printLabel',
                  icon: Icons.qr_code_2_outlined,
                  label: 'Etiqueta ${physical.code}',
                ),
                const _Phase4ActionButton(
                  semanticsIdentifier: 'proto.orderDetails.whatsapp',
                  icon: Icons.chat_outlined,
                  label: 'WhatsApp',
                ),
                const SizedBox(width: 4),
                Semantics(
                  identifier: 'proto.orderDetails.urgency',
                  child: UrgencyChip(
                    hasUrgency: dc.hasUrgency,
                    disabledTooltip: isClosed
                        ? 'OS encerrada: urgência não pode ser alterada'
                        : null,
                    onTap: isClosed ? null : onToggleUrgency,
                  ),
                ),
                if (!isClosed)
                  Semantics(
                    identifier: 'proto.orderDetails.revision',
                    child: RevisionChip(
                      revision: dc.revision,
                      onTap: onTapRevision,
                    ),
                  ),
                if (isClosed)
                  Tooltip(
                    message: 'OS encerrada: status não pode ser alterado',
                    child: Semantics(
                      identifier: 'proto.orderDetails.statusLocked',
                      child: StatusCell(status: dc.deviceStatus),
                    ),
                  )
                else
                  DeviceStatusChip(
                    status: dc.deviceStatus,
                    onSelect: onSelectStatus,
                  ),
              ],
            ),
          ],
        ),

        // Metadados do cliente, acessórios e garantia da OS.
        Wrap(
          spacing: 24,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              identifier: 'proto.orderDetails.customerLink',
              button: true,
              child: InkWell(
                onTap: onTapCustomer,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: WsColors.primary,
                      ),
                      Text(
                        'Cliente: ${dc.customerName.capitalizeAllWords}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: WsColors.primary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const Icon(Icons.phone_outlined, size: 18),
                SelectableText('Telefone: ${_getMainPhone(dc.customerPhones)}'),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: Color(0xFF4B5563),
                ),
                Text(
                  'Acessórios: ${data.accessories.isEmpty ? 'Nenhum' : data.accessories}',
                  style: const TextStyle(color: Color(0xFF374151)),
                ),
              ],
            ),
            _WarrantyBadge(
              isDisposed: isDisposed,
              warrantyDays: data.warrantyDays,
              warrantyExpiresAt: warrantyExpiresAt,
              isWithinWarranty: data.isWithinWarranty,
            ),
          ],
        ),

        // Card dedicado do Aparelho Físico (entidade separada da OS).
        _PhysicalDeviceCard(
          physicalDevice: physical,
          onEdit: onEditPhysicalDevice,
        ),
      ],
    );
  }
}

class _Phase4ActionButton extends StatelessWidget {
  final String semanticsIdentifier;
  final IconData icon;
  final String label;

  const _Phase4ActionButton({
    required this.semanticsIdentifier,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$label · Disponível na Fase 4',
      child: Semantics(
        identifier: semanticsIdentifier,
        child: OutlinedButton.icon(
          onPressed: null,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            visualDensity: VisualDensity.compact,
            foregroundColor: Colors.grey.shade500,
            side: BorderSide(color: Colors.grey.shade300),
          ),
          icon: Icon(icon, size: 16),
          label: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }
}

class _WarrantyBadge extends StatelessWidget {
  final bool isDisposed;
  final int? warrantyDays;
  final DateTime? warrantyExpiresAt;
  final bool isWithinWarranty;

  const _WarrantyBadge({
    required this.isDisposed,
    required this.warrantyDays,
    required this.warrantyExpiresAt,
    required this.isWithinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    final days = warrantyDays;
    if (isDisposed || days == null || days <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: Colors.grey.shade600,
            ),
            Text(
              'Sem garantia',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      );
    }

    final String text = warrantyExpiresAt == null
        ? 'Garantia: $days dias após entrega'
        : isWithinWarranty
        ? 'Garantia: $days dias · válida até ${BrFormat.date(warrantyExpiresAt!)}'
        : 'Garantia expirada em ${BrFormat.date(warrantyExpiresAt!)}';

    final Color bg = warrantyExpiresAt == null
        ? const Color(0xFFF3F4F6)
        : isWithinWarranty
        ? Colors.green.shade50
        : Colors.orange.shade50;
    final Color border = warrantyExpiresAt == null
        ? const Color(0xFFD1D5DB)
        : isWithinWarranty
        ? Colors.green.shade200
        : Colors.orange.shade200;
    final Color fg = warrantyExpiresAt == null
        ? const Color(0xFF374151)
        : isWithinWarranty
        ? Colors.green.shade800
        : Colors.orange.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(Icons.verified_user_outlined, size: 14, color: fg),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhysicalDeviceCard extends StatelessWidget {
  final PhysicalDeviceModel physicalDevice;
  final VoidCallback onEdit;

  const _PhysicalDeviceCard({
    required this.physicalDevice,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.devices_other_outlined,
              color: WsColors.primary,
              size: 22,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: WsColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        physicalDevice.code,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    Text(
                      physicalDevice.fullName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: WsColors.textPrimary,
                      ),
                    ),
                    for (final color in physicalDevice.colors)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFD1D5DB)),
                        ),
                        child: Text(
                          color,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    _PhysicalMetaItem(
                      icon: Icons.label_outline,
                      label: 'Identificação',
                      value: physicalDevice.label,
                    ),
                    _PhysicalMetaItem(
                      icon: Icons.tag,
                      label: 'Série',
                      value: physicalDevice.serialNumber,
                    ),
                  ],
                ),
                if (physicalDevice.physicalNotes.isNotEmpty)
                  Text(
                    'Obs. físicas: ${physicalDevice.physicalNotes}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
              ],
            ),
          ),
          Semantics(
            identifier: 'proto.orderDetails.editPhysicalDevice',
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Editar aparelho'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhysicalMetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PhysicalMetaItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        Flexible(
          child: Text(
            value.isEmpty ? 'Não informado' : value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1F2937),
            ),
          ),
        ),
      ],
    );
  }
}
