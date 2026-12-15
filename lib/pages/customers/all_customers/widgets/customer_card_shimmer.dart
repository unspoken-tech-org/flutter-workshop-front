import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';

/// Esqueleto do card de cliente (D-15 / Stitch "Clientes") para o estado de
/// carregamento inicial.
class CustomerCardShimmer extends StatelessWidget {
  const CustomerCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const WsCard(
      padding: EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          ShimmerContainer(width: 44, height: 44, borderRadius: WsRadius.pill),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ShimmerContainer(width: 160, height: 15),
                    ShimmerContainer(
                      width: 56,
                      height: 18,
                      borderRadius: WsRadius.xs,
                    ),
                  ],
                ),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    ShimmerContainer(width: 112, height: 13),
                    ShimmerContainer(width: 96, height: 13),
                    ShimmerContainer(width: 132, height: 13),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ShimmerContainer(
                      width: 78,
                      height: 20,
                      borderRadius: WsRadius.pill,
                    ),
                    ShimmerContainer(
                      width: 86,
                      height: 20,
                      borderRadius: WsRadius.pill,
                    ),
                    ShimmerContainer(
                      width: 142,
                      height: 20,
                      borderRadius: WsRadius.pill,
                    ),
                  ],
                ),
              ],
            ),
          ),
          ShimmerContainer(width: 20, height: 20, borderRadius: WsRadius.xs),
        ],
      ),
    );
  }
}
