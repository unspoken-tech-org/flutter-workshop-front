import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/contacts_tab_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/device_history_tab_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/other_devices_tab_section.dart';

/// 3 Abas da Tela 2:
/// (1) Contatos (Timeline definitiva),
/// (2) Histórico do Aparelho (Versão B Cronológica Expandível definitiva),
/// (3) Outros Aparelhos do cliente (novo padrão visual de aparelhos físicos).
class OrderTabsSection extends StatelessWidget {
  final OrderDetailsPrototypeData data;
  final ValueChanged<ContactFormResult> onAddContact;
  final void Function(int contactId, ContactFormResult result) onEditContact;
  final ValueChanged<int> onTapOrder;

  const OrderTabsSection({
    super.key,
    required this.data,
    required this.onAddContact,
    required this.onEditContact,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final isClosed = dc.isClosed;

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Semantics(
                identifier: 'proto.orderDetails.tab.contacts',
                child: Tab(text: 'Contatos (${dc.customerContacts.length})'),
              ),
              Semantics(
                identifier: 'proto.orderDetails.tab.deviceHistory',
                child: Tab(
                  text: 'Histórico do Aparelho (${data.deviceHistory.length})',
                ),
              ),
              Semantics(
                identifier: 'proto.orderDetails.tab.otherDevices',
                child: Tab(
                  text:
                      'Outros Aparelhos (${data.otherPhysicalDevices.length})',
                ),
              ),
            ],
            labelColor: WsColors.primary,
            unselectedLabelColor: Colors.grey.shade600,
            indicatorColor: WsColors.primary,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelStyle: WsTextStyles.h4.copyWith(fontWeight: FontWeight.w600),
            unselectedLabelStyle: WsTextStyles.h4.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
          Container(
            height: 480,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withAlpha(45),
                  spreadRadius: 1,
                  blurRadius: 5,
                ),
              ],
            ),
            child: TabBarView(
              children: [
                ContactsTabSection(
                  orderId: dc.deviceId,
                  currentOrderStatus: dc.deviceStatus,
                  customerPhones: dc.customerPhones,
                  contacts: dc.customerContacts,
                  isClosed: isClosed,
                  onAddContact: onAddContact,
                  onEditContact: onEditContact,
                ),
                DeviceHistoryTabSection(
                  physicalDeviceCode: data.physicalDevice.code,
                  history: data.deviceHistory,
                  onTapOrder: onTapOrder,
                ),
                OtherDevicesTabSection(
                  devices: data.otherPhysicalDevices,
                  onTapOrder: onTapOrder,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
