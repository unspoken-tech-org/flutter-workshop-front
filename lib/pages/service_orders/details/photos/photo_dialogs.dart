import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Conteúdo do QR que o app do celular lê para abrir a OS.
String orderPhotoQrPayload(int orderId) => OsQrPayload.encode(orderId);

/// QR com o deep link da OS ([orderPhotoQrPayload]).
///
/// [size] é o lado interno do QR; o frame acrescenta [padding] e borda ao
/// redor, como no Stitch (`p-2`/`p-3` em volta do SVG).
class OrderPhotoQrCode extends StatelessWidget {
  const OrderPhotoQrCode({
    super.key,
    required this.orderId,
    this.size = 168,
    this.padding = WsSpacing.sm,
    this.radius = WsRadius.sm,
    this.elevated = false,
  });

  final int orderId;
  final double size;
  final double padding;
  final double radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final payload = orderPhotoQrPayload(orderId);
    return Semantics(
      identifier: 'orderDetails.photos.qrCode',
      label: 'QR da OS $orderId',
      value: payload,
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: WsColors.surface,
          border: Border.all(color: WsColors.border),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: WsColors.textPrimary.withValues(alpha: 0.08),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: SizedBox(
          width: size,
          height: size,
          child: QrImageView(
            data: payload,
            semanticsLabel: payload,
            padding: EdgeInsets.zero,
            backgroundColor: WsColors.surface,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: WsColors.textPrimary,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: WsColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Texto monoespaçado com o deep link (para conferência).
class OrderPhotoPayloadText extends StatelessWidget {
  const OrderPhotoPayloadText({
    super.key,
    required this.orderId,
    this.muted = true,
  });

  final int orderId;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final style = (muted ? WsTextStyles.labelMd : WsTextStyles.bodySm).copyWith(
      fontFamily: WsFonts.mono,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: muted ? WsColors.textMuted : WsColors.textPrimary,
    );
    return Text(orderPhotoQrPayload(orderId), style: style);
  }
}

/// "Tirar fotos no celular": QR da OS e o passo a passo no app.
class PhotoQrDialog extends StatelessWidget {
  const PhotoQrDialog({
    super.key,
    required this.orderId,
    required this.subtitle,
    required this.listenable,
    required this.usage,
  });

  final int orderId;
  final String subtitle;

  /// Uso atual (`n/8`), relido quando [listenable] avisa: acompanha a
  /// releitura enquanto o diálogo está aberto.
  final Listenable listenable;
  final String Function() usage;

  static Future<void> show(
    BuildContext context, {
    required int orderId,
    required String subtitle,
    required Listenable listenable,
    required String Function() usage,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => PhotoQrDialog(
        orderId: orderId,
        subtitle: subtitle,
        listenable: listenable,
        usage: usage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stepStyle = WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary);
    const bold = TextStyle(fontWeight: FontWeight.w600);
    return WsDialog(
      title: 'Tirar fotos no celular',
      subtitle: subtitle,
      size: WsDialogSize.sm,
      semanticsPrefix: 'orderDetails.photos.qrDialog',
      secondaryAction: WsDialogAction(
        label: 'Fechar',
        semanticsIdentifier: 'orderDetails.photos.qrDialog.done',
        onPressed: () => Navigator.of(context).pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.lg,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: WsSpacing.sm,
            children: [
              OrderPhotoQrCode(
                orderId: orderId,
                size: 200,
                padding: WsSpacing.md,
                radius: WsRadius.md,
                elevated: true,
              ),
              OrderPhotoPayloadText(orderId: orderId, muted: false),
            ],
          ),
          WsDialogCallout(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WsSpacing.sm,
              children: [
                _QrStep(
                  number: '1.',
                  child: Text('Abra o app no celular', style: stepStyle),
                ),
                _QrStep(
                  number: '2.',
                  child: Text.rich(
                    TextSpan(
                      style: stepStyle,
                      children: const [
                        TextSpan(text: 'Abra '),
                        TextSpan(text: 'Ordens', style: bold),
                        TextSpan(text: ' e toque em '),
                        TextSpan(text: 'Ler QR', style: bold),
                      ],
                    ),
                  ),
                ),
                _QrStep(
                  number: '3.',
                  child: Text(
                    'Aponte a câmera para este código',
                    style: stepStyle,
                  ),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: listenable,
            builder: (context, _) => Text(
              'As fotos aparecem aqui automaticamente depois de enviadas '
              '(${usage()} usadas).',
              textAlign: TextAlign.center,
              style: WsTextStyles.labelMd.copyWith(
                fontWeight: FontWeight.w400,
                color: WsColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrStep extends StatelessWidget {
  const _QrStep({required this.number, required this.child});

  final String number;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            number,
            style: WsTextStyles.labelMd.copyWith(
              fontFamily: WsFonts.mono,
              color: WsColors.primary,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// Confirmação de exclusão: devolve o nome do técnico escolhido (pré-
/// preenchido com o técnico da OS), ou `null` se cancelou.
class DeletePhotoDialog extends StatefulWidget {
  const DeletePhotoDialog({
    super.key,
    required this.photo,
    required this.technicians,
    this.initialTechnicianName,
  });

  final ServiceOrderPhoto photo;
  final List<String> technicians;
  final String? initialTechnicianName;

  static Future<String?> show(
    BuildContext context, {
    required ServiceOrderPhoto photo,
    required List<String> technicians,
    String? initialTechnicianName,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => DeletePhotoDialog(
        photo: photo,
        technicians: technicians,
        initialTechnicianName: initialTechnicianName,
      ),
    );
  }

  @override
  State<DeletePhotoDialog> createState() => _DeletePhotoDialogState();
}

class _DeletePhotoDialogState extends State<DeletePhotoDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _technician;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTechnicianName?.trim();
    _technician = initial != null && widget.technicians.contains(initial)
        ? initial
        : null;
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_technician);
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    final textStyle = WsTextStyles.bodySmall.copyWith(
      fontSize: 13,
      color: WsColors.dangerText,
    );
    return WsDialog(
      title: 'Excluir foto?',
      subtitle: '${photo.category.label} · ${photoCaption(photo)}',
      icon: Icons.delete_outline,
      tone: WsDialogTone.danger,
      size: WsDialogSize.sm,
      semanticsPrefix: 'orderDetails.photos.deleteDialog',
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.photos.deleteDialog.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Excluir',
        icon: Icons.delete_outline,
        destructive: true,
        semanticsIdentifier: 'orderDetails.photos.deleteDialog.confirm',
        onPressed: _confirm,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WsSpacing.lg,
          children: [
            WsDialogCallout(
              tone: WsDialogTone.danger,
              icon: Icons.warning_amber_rounded,
              padding: const EdgeInsets.all(WsSpacing.md),
              child: Text.rich(
                TextSpan(
                  style: textStyle,
                  children: const [
                    TextSpan(text: 'A exclusão é '),
                    TextSpan(
                      text: 'permanente',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text:
                          ': o arquivo é apagado e não pode ser recuperado. '
                          'Fica registrado quem excluiu e quando.',
                    ),
                  ],
                ),
              ),
            ),
            WsDropdownFormField<String>(
              semanticsIdentifier:
                  'orderDetails.photos.deleteDialog.technician',
              headerLabel: 'Técnico que está excluindo *',
              value: _technician,
              hintText: 'Selecione o técnico',
              items: [
                for (final name in widget.technicians)
                  WsDropdownOption<String>(value: name, label: name),
              ],
              onChanged: (name) => setState(() => _technician = name),
              validator: FormValidators.selected<String>(
                'Informe quem está excluindo',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
