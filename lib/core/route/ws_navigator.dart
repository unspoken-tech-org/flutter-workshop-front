import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/device/device_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/all_devices/all_devices_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/device_details_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_route_args.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:go_router/go_router.dart';

class WsNavigator {
  static void pushHome(BuildContext context) {
    context.pushReplacementNamed(HomePage.route);
  }

  static void pushCustomers(BuildContext context) {
    unawaited(context.pushNamed(AllCustomersPage.route));
  }

  static void pushAllCustomers(BuildContext context) {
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

  static Future<void> pushServiceOrdersList(
    BuildContext context, {
    ServiceOrderQuery? query,
  }) async {
    await context.pushNamed(ServiceOrdersListPage.route, extra: query);
  }

  static Future<void> pushServiceOrderDetails(
    BuildContext context,
    int orderId, {
    bool replaced = false,
  }) async {
    if (replaced) {
      context.pushReplacementNamed(
        ServiceOrderDetailsPage.route,
        pathParameters: {'id': orderId.toString()},
      );
    } else {
      await context.pushNamed(
        ServiceOrderDetailsPage.route,
        pathParameters: {'id': orderId.toString()},
      );
    }
  }

  static void pushNewServiceOrder(
    BuildContext context, {
    int? customerId,
    int? customerDeviceId,
    int? originOrderId,
    bool startAtOrderStep = false,
  }) {
    unawaited(
      context.pushNamed(
        NewServiceOrderPage.route,
        queryParameters: {
          if (customerId != null) 'customerId': customerId.toString(),
          if (customerDeviceId != null)
            'customerDeviceId': customerDeviceId.toString(),
          if (originOrderId != null) 'originOrderId': originOrderId.toString(),
          if (startAtOrderStep) 'startAtOrderStep': 'true',
        },
      ),
    );
  }

  static void pushDuplicateMerge(BuildContext context) {
    unawaited(context.pushNamed(DuplicateMergePage.route));
  }
}
