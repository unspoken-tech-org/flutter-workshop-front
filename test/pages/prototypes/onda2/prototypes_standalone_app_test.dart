import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/main_prototypes.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/design_system/design_system_variations_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:intl/date_symbol_data_local.dart';

Finder _bySemanticsIdentifier(String identifier) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.identifier == identifier,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  testWidgets(
    'Onda2PrototypesApp renders Hub and navigates to all 7 prototypes and the design system variations without errors',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const Onda2PrototypesApp());
      await tester.pumpAndSettle();

      expect(find.byType(Onda2PrototypesHubPage), findsOneWidget);

      final targets = <(String, Type)>[
        ('proto.hub.newOrder', NewServiceOrderPrototypePage),
        ('proto.hub.orderDetails', ServiceOrderDetailsPrototypePage),
        ('proto.hub.customerDevices', CustomerDevicesPrototypePage),
        ('proto.hub.homeDashboard', HomeDashboardPrototypePage),
        ('proto.hub.ordersList', ServiceOrdersListPrototypePage),
        ('proto.hub.duplicates', DuplicateMergePrototypePage),
        ('proto.hub.customersList', CustomersListPrototypePage),
        ('proto.hub.designSystem', DesignSystemVariationsPage),
      ];

      for (final (semanticsId, pageType) in targets) {
        final cardFinder = _bySemanticsIdentifier(semanticsId);
        await tester.ensureVisible(cardFinder);
        await tester.tap(cardFinder);
        await tester.pumpAndSettle();

        expect(find.byType(pageType), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Error on $pageType');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(Onda2PrototypesHubPage), findsOneWidget);
      }
    },
  );

  testWidgets(
    'HomeDashboard Em revisao card opens ServiceOrdersListPrototypePage pre-filtered for open revisions',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const Onda2PrototypesApp());
      await tester.pumpAndSettle();

      final homeCard = _bySemanticsIdentifier('proto.hub.homeDashboard');
      await tester.ensureVisible(homeCard);
      await tester.tap(homeCard);
      await tester.pumpAndSettle();

      expect(find.byType(HomeDashboardPrototypePage), findsOneWidget);

      final revisionCard = _bySemanticsIdentifier(
        'proto.homeDashboard.stats.revision',
      );
      await tester.ensureVisible(revisionCard);
      await tester.tap(revisionCard);
      await tester.pumpAndSettle();

      final listPageFinder = find.byType(ServiceOrdersListPrototypePage);
      expect(listPageFinder, findsOneWidget);
      final listPage = tester.widget<ServiceOrdersListPrototypePage>(
        listPageFinder,
      );
      expect(listPage.initialOnlyOpen, isTrue);
      expect(listPage.initialHasRevision, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CustomersListPrototypePage opens CustomerDevicesPrototypePage when tapping a customer card',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const Onda2PrototypesApp());
      await tester.pumpAndSettle();

      final customersCard = _bySemanticsIdentifier('proto.hub.customersList');
      await tester.ensureVisible(customersCard);
      await tester.tap(customersCard);
      await tester.pumpAndSettle();

      expect(find.byType(CustomersListPrototypePage), findsOneWidget);

      final firstCustomerCard = find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier?.startsWith(
                      'proto.customersList.card.',
                    ) ??
                    false),
          )
          .first;
      await tester.ensureVisible(firstCustomerCard);
      await tester.tap(firstCustomerCard);
      await tester.pumpAndSettle();

      expect(find.byType(CustomerDevicesPrototypePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
