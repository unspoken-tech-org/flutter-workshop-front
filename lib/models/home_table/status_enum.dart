import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';

enum StatusEnum {
  newDevice(displayName: 'Novo', dbName: 'NOVO'),
  inProgress(displayName: 'Em andamento', dbName: 'EM_ANDAMENTO'),
  delivered(displayName: 'Entregue', dbName: 'ENTREGUE'),
  waitingApproval(displayName: 'Aguardando aprovação', dbName: 'AGUARDANDO'),
  approved(displayName: 'Aprovado', dbName: 'APROVADO'),
  notApproved(displayName: 'Não aprovado', dbName: 'NAO_APROVADO'),
  disposed(displayName: 'Descartado', dbName: 'DESCARTADO'),
  ready(displayName: 'Pronto', dbName: 'PRONTO'),
  unknown(displayName: 'Desconhecido', dbName: 'DESCONHECIDO');

  final String dbName;
  final String displayName;

  const StatusEnum({required this.dbName, required this.displayName});

  /// OS encerrada (`ENTREGUE`/`DESCARTADO`): a API passa a recusar urgência,
  /// revisão e contatos nela, então o app já os bloqueia (plano §4.3).
  bool get isClosed => this == delivered || this == disposed;

  /// Só OS `ENTREGUE` gera revisão; `DESCARTADO` é status final.
  bool get allowsRevision => this == delivered;

  static List<StatusEnum> get selectableValues =>
      values.where((s) => s != unknown).toList(growable: false);

  /// Statuses de OS ainda abertas: tudo menos `ENTREGUE`/`DESCARTADO`.
  static List<StatusEnum> get openValues =>
      values.where((s) => !s.isClosed && s != unknown).toList(growable: false);

  static StatusEnum fromDbName(String? dbName) {
    if (dbName == null) {
      debugPrint('Unknown device status: null');
      return StatusEnum.unknown;
    }
    switch (dbName.toUpperCase()) {
      case 'EM_ANDAMENTO':
        return StatusEnum.inProgress;
      case 'AGUARDANDO':
        return StatusEnum.waitingApproval;
      case 'NOVO':
        return StatusEnum.newDevice;
      case 'DESCARTADO':
        return StatusEnum.disposed;
      case 'ENTREGUE':
        return StatusEnum.delivered;
      case 'PRONTO':
        return StatusEnum.ready;
      case 'APROVADO':
        return StatusEnum.approved;
      case 'NAO_APROVADO':
        return StatusEnum.notApproved;
      default:
        debugPrint('Unknown device status: $dbName');
        return StatusEnum.unknown;
    }
  }
}

extension StatusEnumExtension on StatusEnum {
  /// Par cor de texto / fundo do status no Design System.
  ///
  /// `unknown` (status não reconhecido) usa o tom neutro de apoio.
  WsStatusColorPair get colorPair => switch (this) {
    StatusEnum.newDevice => WsStatusColors.novo,
    StatusEnum.inProgress => WsStatusColors.emAndamento,
    StatusEnum.waitingApproval => WsStatusColors.aguardando,
    StatusEnum.approved => WsStatusColors.aprovado,
    StatusEnum.notApproved => WsStatusColors.naoAprovado,
    StatusEnum.ready => WsStatusColors.pronto,
    StatusEnum.delivered => WsStatusColors.entregue,
    StatusEnum.disposed => WsStatusColors.descartado,
    StatusEnum.unknown => const WsStatusColorPair(
      foreground: WsColors.textSecondary,
      background: WsColors.surfaceContainerLow,
    ),
  };

  (Color backgroundColor, Color borderColor, Color textColor) get colors => (
    colorPair.background,
    colorPair.foreground.withValues(alpha: 0.2),
    colorPair.foreground,
  );
}
