import 'package:flutter/material.dart' hide Page;
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_section_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/switch_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/money_input_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:flutter_workshop_front/widgets/shared/ws_timeline.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';

import '../visual_harness.dart';

Map<String, VisualScenario> buildCatalogScenarios() => {
  'catalog__badges': const VisualScenario(builder: _buildCatalogBadges),
  'catalog__inputs': const VisualScenario(builder: _buildCatalogInputs),
  'catalog__dialogs': const VisualScenario(builder: _buildCatalogDialogs),
  'catalog__components': const VisualScenario(builder: _buildCatalogComponents),
};

Widget _buildCatalogBadges() {
  return Scaffold(
    backgroundColor: WsColors.surfaceSubtle,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.lg,
        children: [
          const Text(
            'Catálogo de Badges e Chips',
            style: WsTextStyles.pageTitle,
          ),
          CatalogSection(
            title: 'Status de OS (WsStatusBadge)',
            children: [
              for (final status in StatusEnum.selectableValues)
                WsStatusBadge(status: status),
            ],
          ),
          CatalogSection(
            title: 'Status de OS (StatusCell)',
            children: [
              for (final status in StatusEnum.values)
                StatusCell(status: status),
            ],
          ),
          const CatalogSection(
            title: 'Selos (WsFlagBadge)',
            children: [
              WsFlagBadge.urgent(compact: true),
              WsFlagBadge.urgent(),
              WsFlagBadge.revision(compact: true),
              WsFlagBadge.revision(),
            ],
          ),
          const CatalogSection(
            title: 'Garantia (WsWarrantyBadge)',
            children: [
              WsWarrantyBadge(),
              WsWarrantyBadge(label: 'Garantia vencida', expired: true),
              WsWarrantyBadge(label: 'Sem ícone', showIcon: false),
            ],
          ),
          const CatalogSection(
            title: 'Código do Aparelho (WsDeviceCodeBadge)',
            children: [
              WsDeviceCodeBadge(code: 'AP-501'),
              WsDeviceCodeBadge(code: 'AP-1042'),
            ],
          ),
          const CatalogSection(
            title: 'Urgência e Revisão (UrgencyChip / RevisionChip)',
            children: [
              LabeledChip(
                label: 'Urgente',
                child: UrgencyChip(hasUrgency: true),
              ),
              LabeledChip(
                label: 'Normal',
                child: UrgencyChip(hasUrgency: false),
              ),
              LabeledChip(
                label: 'Em revisão',
                child: RevisionChip(revision: true),
              ),
              LabeledChip(
                label: 'Sem revisão',
                child: RevisionChip(revision: false),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildCatalogInputs() {
  return Scaffold(
    backgroundColor: WsColors.surfaceSubtle,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.lg,
        children: [
          const Text(
            'Catálogo de Inputs e Formulários',
            style: WsTextStyles.pageTitle,
          ),
          CatalogSection(
            title: 'Barra de Busca (WsSearchBarWidget)',
            children: [
              SizedBox(
                width: 480,
                child: WsSearchBarWidget(
                  labelText: 'Buscar por cliente, aparelho, OS-1001 ou AP-501',
                  onChanged: (_) {},
                  onClear: () {},
                  semanticsIdentifier: 'catalog.search',
                  badgeLabel: 'OS #1001',
                ),
              ),
            ],
          ),
          CatalogSection(
            title: 'Campos de Texto (CustomTextField)',
            children: [
              const SizedBox(
                width: 280,
                child: CustomTextField(
                  headerLabel: 'Nome completo',
                  hintText: 'Digite o nome do cliente',
                  value: 'Maria Fernanda Silva',
                ),
              ),
              const SizedBox(
                width: 280,
                child: CustomTextField(
                  headerLabel: 'Campo desabilitado',
                  value: 'Somente leitura',
                  enabled: false,
                ),
              ),
              SizedBox(
                width: 280,
                child: Form(
                  autovalidateMode: AutovalidateMode.always,
                  child: CustomTextField(
                    headerLabel: 'Campo com erro',
                    hintText: 'Obrigatório',
                    validator: (_) => 'Informe um valor válido',
                  ),
                ),
              ),
            ],
          ),
          CatalogSection(
            title: 'Seletores, Data, Moeda e Switch',
            children: [
              SizedBox(
                width: 240,
                child: WsDropdownFormField<String>(
                  headerLabel: 'Forma de pagamento',
                  value: 'PIX',
                  items: const [
                    WsDropdownOption(value: 'PIX', label: 'PIX'),
                    WsDropdownOption(value: 'CREDITO', label: 'Crédito'),
                    WsDropdownOption(value: 'DINHEIRO', label: 'Dinheiro'),
                  ],
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(
                width: 220,
                child: CustomDateFormField(
                  headerLabel: 'Data de entrada',
                  value: '24/11/2026',
                ),
              ),
              MoneyInputWidget(
                label: 'Valor do serviço',
                initialValue: 280.0,
                onChanged: (_) {},
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                spacing: WsSpacing.xs,
                children: [
                  SwitchFormField(initialValue: true),
                  Text('Urgência', style: WsTextStyles.body),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildCatalogDialogs() {
  Widget sampleDialog(WsDialogTone tone, String title, IconData icon) {
    return SizedBox(
      width: 440,
      child: WsDialog(
        semanticsPrefix: 'catalog.dialog.${tone.name}',
        title: title,
        subtitle: 'Exemplo visual do tom ${tone.name} com callout e resumo.',
        icon: icon,
        tone: tone,
        size: WsDialogSize.sm,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WsSpacing.sm,
          children: [
            WsDialogCallout(
              tone: tone,
              child: const Text(
                'Bloco de destaque (WsDialogCallout) para orientações ou alertas.',
              ),
            ),
            const WsDialogSummaryList(
              items: [
                WsDialogSummaryItem(label: 'OS', value: '#1001'),
                WsDialogSummaryItem(
                  label: 'Cliente',
                  value: 'Maria Fernanda Silva',
                ),
              ],
            ),
          ],
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier: 'catalog.dialog.${tone.name}.cancel',
          onPressed: () {},
        ),
        primaryAction: WsDialogAction(
          label: 'Confirmar',
          semanticsIdentifier: 'catalog.dialog.${tone.name}.confirm',
          onPressed: () {},
        ),
      ),
    );
  }

  return Scaffold(
    backgroundColor: WsColors.surfaceSubtle,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.lg,
        children: [
          const Text(
            'Catálogo de Diálogos (WsDialog — 4 Tons)',
            style: WsTextStyles.pageTitle,
          ),
          Wrap(
            spacing: WsSpacing.md,
            runSpacing: WsSpacing.md,
            children: [
              sampleDialog(
                WsDialogTone.primary,
                'Tom Primary',
                Icons.info_outline,
              ),
              sampleDialog(
                WsDialogTone.success,
                'Tom Success',
                Icons.check_circle_outline,
              ),
              sampleDialog(
                WsDialogTone.warning,
                'Tom Warning',
                Icons.warning_amber_rounded,
              ),
              sampleDialog(
                WsDialogTone.danger,
                'Tom Danger',
                Icons.delete_outline,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _buildCatalogComponents() {
  return Scaffold(
    backgroundColor: WsColors.surfaceSubtle,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.lg,
        children: [
          const WsPageHeader(
            title: 'Catálogo de Componentes',
            subtitle:
                'Cards, ordenação, seletor de status, timeline, WhatsApp, shimmer e feedback.',
          ),
          CatalogSection(
            title:
                'Ordenação e Ações (WsSortPills / StatusSelector / WhatsApp)',
            children: [
              WsSortPills<String>(
                options: const [
                  WsSortPillOption(
                    value: 'entry',
                    label: 'Entrada',
                    semanticsIdentifier: 'catalog.sort.entry',
                  ),
                  WsSortPillOption(
                    value: 'status',
                    label: 'Status',
                    semanticsIdentifier: 'catalog.sort.status',
                  ),
                  WsSortPillOption(
                    value: 'customer',
                    label: 'Cliente',
                    semanticsIdentifier: 'catalog.sort.customer',
                  ),
                ],
                selectedValue: 'entry',
                ascending: false,
                onSelect: (_) {},
              ),
              StatusSelector(status: StatusEnum.inProgress, onSelect: (_) {}),
              const WhatsAppActionButton(
                phone: '11999990000',
                semanticsIdentifier: 'catalog.whatsapp',
              ),
            ],
          ),
          const CatalogSection(
            title: 'Card de seção (WsSectionCard)',
            children: [
              SizedBox(
                width: 560,
                child: WsSectionCard(
                  icon: Icons.person_outline,
                  title: 'Identificação',
                  subtitle: 'Nome completo, CPF/CNPJ e sexo do cliente',
                  child: Text('Conteúdo do card de seção'),
                ),
              ),
            ],
          ),
          CatalogSection(
            title: 'Card e Timeline (WsCard / WsTimelineRow)',
            children: [
              SizedBox(
                width: 480,
                child: WsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WsTimelineRow(
                        date: DateTime(2026, 11, 24, 16, 40),
                        dotColor: WsColors.success,
                        isLast: false,
                        child: const Text(
                          'Aparelho pronto — cliente avisado por telefone.',
                        ),
                      ),
                      WsTimelineRow(
                        date: DateTime(2026, 11, 21, 10, 15),
                        dotColor: WsColors.primary,
                        isLast: true,
                        child: const Text('Orçamento aprovado via WhatsApp.'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const CatalogSection(
            title: 'Shimmer e Estado Vazio',
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.xs,
                children: [
                  ShimmerContainer(width: 220, height: 18),
                  ShimmerContainer(width: 160, height: 14),
                  ShimmerContainer(width: 280, height: 48),
                ],
              ),
              SizedBox(
                width: 260,
                child: EmptyListWidget(
                  message: 'Nenhum registro encontrado.',
                  imageWidth: 96,
                  imageHeight: 96,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
