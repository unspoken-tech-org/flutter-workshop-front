import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/device/device_query.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/all_devices/all_devices_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/device_details_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_route_args.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/cards_catalog_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/navigation_shell/navigation_shell_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:go_router/go_router.dart';

class WsNavigator {
  static void pushHome(BuildContext context) {
    context.pushReplacementNamed(HomePage.route);
  }

  static void pushCustomers(BuildContext context) {
    unawaited(context.pushNamed(AllCustomersPage.route));
  }

  static void pushCustomerDetail(
    BuildContext context,
    int customerId, {
    bool replaced = false,
  }) {
    if (replaced) {
      context.pushReplacementNamed(
        CustomerDetailPage.route,
        pathParameters: {'id': customerId.toString()},
      );
    } else {
      unawaited(
        context.pushNamed(
          CustomerDetailPage.route,
          pathParameters: {'id': customerId.toString()},
        ),
      );
    }
  }

  static void pushCustomerRegister(BuildContext context) {
    unawaited(context.pushNamed(CustomerRegisterPage.route));
  }

  static Future<void> pushDeviceDetails(
    BuildContext context,
    int deviceId, {
    bool replaced = false,
  }) async {
    if (replaced) {
      context.pushReplacementNamed(
        DeviceDetailsPage.route,
        pathParameters: {'id': deviceId.toString()},
      );
    } else {
      await context.pushNamed(
        DeviceDetailsPage.route,
        pathParameters: {'id': deviceId.toString()},
      );
    }
  }

  static Future<void> pushAllDevices(
    BuildContext context, {
    bool replaced = false,
    DeviceQuery? query,
  }) async {
    if (replaced) {
      context.pushReplacementNamed(AllDevicesPage.route, extra: query);
    } else {
      await context.pushNamed(AllDevicesPage.route, extra: query);
    }
  }

  static void pushDeviceRegister(
    BuildContext context, {
    int? customerId,
    String? customerName,
  }) {
    unawaited(
      context.pushNamed(
        DeviceRegisterPage.route,
        queryParameters: {
          if (customerId != null) 'customerId': customerId.toString(),
        },
        extra: DeviceRegisterExtra(customerName: customerName),
      ),
    );
  }

  static void pushOnda2PrototypesHub(BuildContext context) {
    unawaited(context.pushNamed(Onda2PrototypesHubPage.route));
  }

  static void pushOnda2NewOrder(BuildContext context) {
    unawaited(context.pushNamed(NewServiceOrderPrototypePage.route));
  }

  static void pushOnda2OrderDetails(BuildContext context) {
    unawaited(context.pushNamed(ServiceOrderDetailsPrototypePage.route));
  }

  static void pushOnda2CustomerDevices(BuildContext context) {
    unawaited(context.pushNamed(CustomerDevicesPrototypePage.route));
  }

  static void pushOnda2Duplicates(BuildContext context) {
    unawaited(context.pushNamed(DuplicateMergePrototypePage.route));
  }

  static void pushOnda2HomeDashboard(BuildContext context) {
    unawaited(context.pushNamed(HomeDashboardPrototypePage.route));
  }

  static void pushOnda2OrdersList(
    BuildContext context, {
    bool onlyOpen = false,
    bool hasRevision = false,
    bool hasUrgency = false,
    StatusEnum? status,
  }) {
    final queryParameters = <String, String>{
      if (onlyOpen) 'onlyOpen': 'true',
      if (hasRevision) 'hasRevision': 'true',
      if (hasUrgency) 'hasUrgency': 'true',
      if (status != null) 'status': status.dbName,
    };
    unawaited(
      context.pushNamed(
        ServiceOrdersListPrototypePage.route,
        queryParameters: queryParameters,
      ),
    );
  }

  static void pushOnda2CustomersList(BuildContext context) {
    unawaited(context.pushNamed(CustomersListPrototypePage.route));
  }

  static void pushOnda2CardsCatalog(BuildContext context) {
    unawaited(context.pushNamed(CardsCatalogPrototypePage.route));
  }

  static void pushOnda2NavigationShell(BuildContext context) {
    unawaited(context.pushNamed(NavigationShellPrototypePage.route));
  }
}
