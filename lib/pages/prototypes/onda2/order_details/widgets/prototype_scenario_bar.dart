import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';

/// Barra discreta no topo para alternar os 4 cenários reais da Tela 2.
class PrototypeScenarioBar extends StatelessWidget {
  final OrderScenario currentScenario;
  final ValueChanged<OrderScenario> onSelect;

  const PrototypeScenarioBar({
    super.key,
    required this.currentScenario,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Icon(
                Icons.science_outlined,
                size: 18,
                color: WsColors.primary,
              ),
              Text(
                'Protótipo Onda 2 · Cenário:',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: WsColors.primaryDark,
                ),
              ),
              Text(
                currentScenario.shortDescription,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: WsColors.textSecondary),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final scenario in OrderScenario.values)
                Semantics(
                  identifier: 'proto.orderDetails.scenario.${scenario.name}',
                  child: ChoiceChip(
                    label: Text(scenario.label),
                    selected: scenario == currentScenario,
                    selectedColor: WsColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scenario == currentScenario
                          ? Colors.white
                          : WsColors.textPrimary,
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: scenario == currentScenario
                          ? WsColors.primary
                          : WsColors.border,
                    ),
                    onSelected: (_) => onSelect(scenario),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
