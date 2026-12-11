import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:go_router/go_router.dart';

class WsNavigator {
  static Future<void> pushHome(BuildContext context) async {
    await GoRouter.of(context).pushReplacementNamed(HomePage.route);
  }

  static Future<void> pushCustomers(BuildContext context) async {
    await context.pushNamed(AllCustomersPage.route);
  }

  static Future<void> pushAllCustomers(BuildContext context) async {
    await context.pushNamed(AllCustomersPage.route);
  }

  static Future<void> pushCustomerDetail(
    BuildContext context,
    int customerId, {
    bool replaced = false,
  }) async {
    if (replaced) {
      await GoRouter.of(context).pushReplacementNamed(
        CustomerDetailPage.route,
        pathParameters: {'id': customerId.toString()},
      );
      return;
    }
    await context.pushNamed(
      CustomerDetailPage.route,
      pathParameters: {'id': customerId.toString()},
    );
  }

  static Future<void> pushCustomerRegister(BuildContext context) async {
    await context.pushNamed(CustomerRegisterPage.route);
  }

  static Future<void> pushServiceOrdersList(
    BuildContext context, {
    ServiceOrderQuery? query,
  }) async {
    await context.pushNamed(ServiceOrdersListPage.route, extra: query);
  }

  /// [initialSection] abre o detalhe numa seção (`?section=`), ex.: Fotos
  /// depois de ler o QR da OS.
  static Future<void> pushServiceOrderDetails(
    BuildContext context,
    int orderId, {
    bool replaced = false,
    OrderDetailsSection? initialSection,
  }) async {
    final pathParameters = {'id': orderId.toString()};
    final queryParameters = {
      if (initialSection != null)
        OrderDetailsSection.queryParameter: initialSection.queryValue,
    };
    if (replaced) {
      await GoRouter.of(context).pushReplacementNamed(
        ServiceOrderDetailsPage.route,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
      );
      return;
    }
    await context.pushNamed(
      ServiceOrderDetailsPage.route,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
    );
  }

  /// Leitor do QR da OS (celular). Devolve como o leitor foi fechado; uma
  /// leitura válida troca o leitor pelo detalhe e não devolve nada.
  static Future<QrScannerResult?> pushQrScanner(BuildContext context) {
    return context.pushNamed<QrScannerResult>(QrScannerPage.route);
  }

  static Future<void> pushNewServiceOrder(
    BuildContext context, {
    int? customerId,
    int? customerDeviceId,
    int? originOrderId,
    bool startAtOrderStep = false,
  }) async {
    await context.pushNamed(
      NewServiceOrderPage.route,
      queryParameters: {
        if (customerId != null) 'customerId': customerId.toString(),
        if (customerDeviceId != null)
          'customerDeviceId': customerDeviceId.toString(),
        if (originOrderId != null) 'originOrderId': originOrderId.toString(),
        if (startAtOrderStep) 'startAtOrderStep': 'true',
      },
    );
  }

  static Future<void> pushDuplicateMerge(BuildContext context) async {
    await context.pushNamed(DuplicateMergePage.route);
  }
}
