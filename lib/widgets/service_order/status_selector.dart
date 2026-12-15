import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

/// Ícone e descrição curta de cada status (D-8), usados no seletor e nas
/// pílulas de status dos cards.
extension StatusEnumVisuals on StatusEnum {
  IconData get icon => switch (this) {
    StatusEnum.newDevice => Icons.fiber_new_outlined,
    StatusEnum.inProgress => Icons.build_outlined,
    StatusEnum.waitingApproval => Icons.hourglass_top_rounded,
    StatusEnum.approved => Icons.thumb_up_alt_outlined,
    StatusEnum.notApproved => Icons.thumb_down_alt_outlined,
    StatusEnum.ready => Icons.check_circle_outline,
    StatusEnum.delivered => Icons.handshake_outlined,
    StatusEnum.disposed => Icons.delete_outline,
    StatusEnum.unknown => Icons.help_outline,
  };

  String get description => switch (this) {
    StatusEnum.newDevice => 'Recebido, aguardando análise',
    StatusEnum.inProgress => 'Em análise ou conserto na bancada',
    StatusEnum.waitingApproval => 'Orçamento enviado ao cliente',
    StatusEnum.approved => 'Cliente aprovou o orçamento',
    StatusEnum.notApproved => 'Cliente recusou o orçamento',
    StatusEnum.ready => 'Conserto concluído, aguardando retirada',
    StatusEnum.delivered => 'Retirado pelo cliente; começa a garantia',
    StatusEnum.disposed => 'Aparelho descartado; encerra a OS',
    StatusEnum.unknown => '',
  };
}
