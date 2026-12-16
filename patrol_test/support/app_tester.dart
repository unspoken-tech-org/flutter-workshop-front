import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/main.dart' as app;
import 'package:go_router/go_router.dart';
import 'package:patrol/patrol.dart';

/// Lets a route transition or an expanding panel finish before a tap, so the
/// tap position is not computed on a widget that is still moving.
const _transition = Duration(milliseconds: 400);

/// Declares a test that boots the real app (`main`), signed in with
/// `DEV_API_KEY`, and runs on Linux desktop and on the web.
///
/// With [setup], the test boots without `DEV_API_KEY` and waits for the
/// initial setup screen. [beforeLaunch] runs before the app starts (e.g. to
/// set the failure proxy mode); [afterTest] always runs, even on failure.
///
/// Never settles: `pumpAndSettle` does not return while a shimmer is running.
void appTest(
  String description,
  Future<void> Function(AppTester app) body, {
  bool setup = false,
  Future<void> Function()? beforeLaunch,
  Future<void> Function()? afterTest,
}) {
  patrolTest(
    description,
    config: const PatrolTesterConfig(
      settlePolicy: SettlePolicy.noSettle,
      existsTimeout: Duration(seconds: 15),
      visibleTimeout: Duration(seconds: 15),
    ),
    ($) async {
      // The app installs its own handlers; the test framework requires the
      // original ones back at the end.
      final flutterOnError = FlutterError.onError;
      final platformOnError = PlatformDispatcher.instance.onError;
      final tester = AppTester($);
      try {
        await beforeLaunch?.call();
        if (setup) {
          await tester.launchSetup();
        } else {
          await tester.launch();
        }
        await body(tester);
      } catch (error, stack) {
        // The report shows the error, not what the test printed.
        Error.throwWithStackTrace(
          TestFailure('$error\n${tester.dumpScreen()}'),
          stack,
        );
      } finally {
        FlutterError.onError = flutterOnError;
        PlatformDispatcher.instance.onError = platformOnError;
        await afterTest?.call();
      }
    },
  );
}

class AppTester {
  AppTester(this.$);

  final PatrolIntegrationTester $;

  /// Starts the app from `main` and waits for the Home. Calling it again drops
  /// everything the app holds in memory, so what shows up next came from the
  /// API.
  Future<void> launch() async {
    await $.tester.pumpWidget(const SizedBox.shrink());
    await app.main();
    await $(id('home.newOrder')).waitUntilVisible();
  }

  /// Starts the app without `DEV_API_KEY` and waits for the setup screen.
  Future<void> launchSetup() async {
    await $.tester.pumpWidget(const SizedBox.shrink());
    await app.main();
    await $(id('setup.apiKey')).waitUntilVisible();
  }

  /// The identifiers and texts on screen, for a failure report.
  String dumpScreen() {
    final lines = <String>[];
    void visit(Element element) {
      final widget = element.widget;
      if (widget is Semantics && widget.properties.identifier != null) {
        lines.add('id ${widget.properties.identifier}');
      } else if (widget is RichText) {
        final shown = widget.text.toPlainText().trim();
        if (shown.isNotEmpty) {
          lines.add('text ${shown.replaceAll('\n', r'\n')}');
        }
      }
      element.visitChildren(visit);
    }

    try {
      WidgetsBinding.instance.rootElement?.visitChildren(visit);
    } on Object catch (error) {
      lines.add('(dump stopped: $error)');
    }
    // Dialogs and the top route come last; the report cuts long messages.
    if (lines.length > 80) lines.removeRange(0, lines.length - 80);
    return '--- screen at failure ---\n${lines.join('\n')}\n---';
  }

  /// The `Semantics(identifier:)` [identifier]: a [String] matches all of it,
  /// a [RegExp] any part.
  ///
  /// Reads the widget, unlike `find.bySemanticsIdentifier`, which reads the
  /// render object and fails on an element unmounted by a route transition.
  Finder id(Pattern identifier) => find.byWidgetPredicate((widget) {
    if (widget is! Semantics) return false;
    final value = widget.properties.identifier;
    if (value == null) return false;
    return identifier is String
        ? value == identifier
        : (identifier as RegExp).hasMatch(value);
  }, description: 'identifier "$identifier"');

  /// Text on screen; never matches what was typed in a field.
  Finder text(Pattern pattern) => find.byWidgetPredicate((widget) {
    if (widget is! RichText) return false;
    final shown = widget.text.toPlainText();
    return pattern is String ? shown == pattern : shown.contains(pattern);
  }, description: 'text "$pattern"');

  /// A semantics node whose label is [pattern], as Maestro reads the screen: a
  /// card or a button holds the texts inside it in one label.
  Finder label(Pattern pattern) => find.bySemanticsLabel(pattern);

  /// Text on screen or a semantics label, as Maestro's text selector: a
  /// [String] matches all of it, a [RegExp] any part.
  Finder shown(Pattern pattern) {
    bool matches(String value) => pattern is String
        ? value == pattern
        : (pattern as RegExp).hasMatch(value);
    return find.byElementPredicate((element) {
      final widget = element.widget;
      if (widget is RichText && matches(widget.text.toPlainText())) return true;
      // The tree changes during a route transition.
      if (!element.mounted) return false;
      return _names(element).any(matches);
    }, description: 'shown "$pattern"');
  }

  /// What Maestro reads as the text of the semantics node of [element]: its
  /// label, or the tooltip of an icon button ("Mudar para modo de entrada").
  static Iterable<String> _names(Element element) {
    final node = element.renderObject?.debugSemantics;
    if (node == null) return const [];
    return [node.label, node.tooltip].where((name) => name.isNotEmpty);
  }

  Future<void> seeShown(Pattern pattern) => see(shown(pattern));

  /// Maestro's text selector: the exact text, or a regex that matches all of
  /// it (`(?i)` and `(?s)` prefixes allowed).
  Finder matching(String selector) {
    var source = selector;
    var caseSensitive = true;
    if (source.startsWith('(?i)')) {
      source = source.substring(4);
      caseSensitive = false;
    }
    if (source.startsWith('(?s)')) source = source.substring(4);
    RegExp? regex;
    try {
      regex = RegExp(
        '^(?:$source)\$',
        dotAll: true,
        caseSensitive: caseSensitive,
      );
    } on FormatException {
      regex = null;
    }
    return find.byElementPredicate((element) {
      if (!element.mounted) return false;
      bool matches(String value) =>
          value == selector || (regex?.hasMatch(value) ?? false);
      final widget = element.widget;
      if (widget is RichText && matches(widget.text.toPlainText())) return true;
      return _names(element).any(matches);
    }, description: 'Maestro text "$selector"');
  }

  Future<void> seeMatch(String selector) => see(matching(selector));

  /// A Maestro text regex: it matches the whole label, across lines.
  static RegExp whole(String pattern) =>
      RegExp('^(?:$pattern)\$', dotAll: true);

  Finder _field(String identifier) =>
      find.descendant(of: id(identifier), matching: find.byType(EditableText));

  /// Whether [finder] matches now. A route transition can leave an unmounted
  /// element in the tree for a frame, which makes finders throw: that counts
  /// as no match yet.
  bool _matches(Finder finder) {
    try {
      return finder.evaluate().isNotEmpty;
    } on TypeError {
      return false;
    } on AssertionError {
      return false;
    }
  }

  Future<void> _waitFor(Finder finder, String what) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!_matches(finder)) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('$what after 15s: $finder');
      }
      await $.pump(const Duration(milliseconds: 100));
    }
  }

  /// Whether a widget of [finder] lies on screen, as Maestro reads "visible".
  /// Hit-testable would be stricter: a padded card hit at its empty center
  /// does not count.
  bool _onScreen(Finder finder) {
    if (!_matches(finder)) return false;
    final screen =
        Offset.zero &
        $.tester.view.physicalSize / $.tester.view.devicePixelRatio;
    return finder.evaluate().any((element) {
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize || !box.attached) return false;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      return rect.overlaps(screen);
    });
  }

  /// Waits for [finder], scrolling it into view first.
  Future<void> see(Finder finder) async {
    await _waitFor(finder, 'Not found');
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!_onScreen(finder)) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('Not on screen after 15s: $finder');
      }
      await _reveal(finder);
      await $.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> seeText(Pattern pattern) => see(text(pattern));

  Future<void> seeLabel(Pattern pattern) => see(label(pattern));

  /// Waits until every one of [identifiers] is on screen, in this order from
  /// top to bottom. Others may lie between them.
  Future<void> seeInOrder(List<String> identifiers) async {
    bool inOrder() {
      var previous = double.negativeInfinity;
      for (final identifier in identifiers) {
        final finder = id(identifier);
        if (!_onScreen(finder)) return false;
        final top = $.tester.getTopLeft(finder.first).dy;
        if (top <= previous) return false;
        previous = top;
      }
      return true;
    }

    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!inOrder()) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('Not in this order after 15s: $identifiers');
      }
      await $.pump(const Duration(milliseconds: 100));
    }
  }

  /// Fails when [finder] matches now, without waiting: for what must not have
  /// been loaded yet.
  void absent(Finder finder) => expect(finder, findsNothing);

  /// Scrolls the list that holds [inside] until [target] is built and shown;
  /// the list may load more items on the way. A positive [deltaY] scrolls up.
  Future<void> scrollTo(
    Finder target, {
    required Finder inside,
    double deltaY = -400,
  }) async {
    await $(inside).waitUntilExists();
    final list = find
        .ancestor(of: inside.first, matching: find.byType(Scrollable))
        .first;
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (target.evaluate().isEmpty) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('Not found after scrolling for 30s: $target');
      }
      await $.tester.drag(list, Offset(0, deltaY));
      await $.pump(const Duration(milliseconds: 300));
    }
    await _reveal(target);
    await see(target);
  }

  /// Waits until nothing matches [finder].
  Future<void> gone(Finder finder) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (_matches(finder)) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('Still on screen after 15s: $finder');
      }
      await $.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await _waitFor(finder, 'Not found');
    await $.pump(_transition);
    await _reveal(finder);
    // A list that reloads (an autocomplete) can drop the target meanwhile.
    await _waitFor(finder, 'Not found');
    final hit = finder.hitTestable();
    if (_matches(hit)) {
      await $.tester.tap(hit.first);
      await $.pump(_transition);
    } else if (_semanticTap(finder)) {
      await $.pump(_transition);
    } else {
      await $(finder).tap();
    }
  }

  /// Scrolls the vertical lists around [finder] until it is on screen. Leaves
  /// horizontal ones alone: `ensureVisible` would also slide a `TabBarView` to
  /// align the widget, showing the next tab.
  Future<void> _reveal(Finder finder) async {
    if (!_matches(finder)) return;
    final element = finder.evaluate().first;
    final target = element.renderObject;
    if (target == null) return;
    final screen =
        Offset.zero &
        $.tester.view.physicalSize / $.tester.view.devicePixelRatio;
    if (target is RenderBox && target.hasSize && target.attached) {
      final rect = target.localToGlobal(Offset.zero) & target.size;
      if (screen.contains(rect.center)) return;
    } else if (_onScreen(finder)) {
      return;
    }
    final positions = <ScrollPosition>[];
    element.visitAncestorElements((ancestor) {
      if (ancestor is StatefulElement && ancestor.state is ScrollableState) {
        final position = (ancestor.state as ScrollableState).position;
        if (position.axis == Axis.vertical) positions.add(position);
      }
      return true;
    });
    for (final position in positions) {
      await position.ensureVisible(target, alignment: 0.5);
    }
    await $.pump(_transition);
  }

  /// Taps [finder] the way Maestro does on the web: through the tap action of
  /// its semantics node (or of the nearest ancestor that has one), for when a
  /// tap at its center would miss it (a dropdown option whose box overflows
  /// its row). Skips a match a dialog hides from semantics. Returns false when
  /// no node takes a tap.
  bool _semanticTap(Finder finder) {
    for (final element in finder.evaluate()) {
      var node = element.renderObject?.debugSemantics;
      for (var depth = 0; node != null && depth < 4; depth++) {
        final owner = node.owner;
        if (owner == null) break;
        if (node.getSemanticsData().hasAction(SemanticsAction.tap)) {
          owner.performAction(node.id, SemanticsAction.tap);
          return true;
        }
        node = node.parent;
      }
    }
    return false;
  }

  Future<void> tapId(String identifier) => tap(id(identifier));

  /// Replaces the content of the field [identifier].
  Future<void> type(String identifier, String value) async {
    final field = _field(identifier);
    await $(field).waitUntilExists();
    await _reveal(field);
    await $.pump(_transition);
    await $(field).enterText(value);
  }

  /// Adds [suffix] to the end of the field [identifier], as Maestro's
  /// `inputText` after a tap on it.
  Future<void> append(String identifier, String suffix) async {
    final field = _field(identifier);
    await $(field).waitUntilExists();
    await _reveal(field);
    await $.pump(_transition);
    final current = $.tester.widget<EditableText>(field.first).controller.text;
    await $(field).enterText('$current$suffix');
  }

  /// Types [query] in an autocomplete field and picks [option].
  Future<void> pick(String identifier, String query, {String? option}) async {
    await type(identifier, query);
    await tap(text(option ?? query));
  }

  /// Waits until the field [identifier] holds exactly [value].
  Future<void> seeValue(String identifier, String value) => see(
    find.descendant(
      of: id(identifier),
      matching: find.byWidgetPredicate(
        (widget) => widget is EditableText && widget.controller.text == value,
        description: 'field with "$value"',
      ),
    ),
  );

  /// Opens a route of the running app, as a deep link does.
  Future<void> go(String location) async {
    GoRouter.of($.tester.element(find.byType(Scaffold).first)).go(location);
    await $.pump(_transition);
  }

  /// Opens the details of an order, open or closed.
  Future<void> openOrder(String orderId) async {
    await go('/service-orders/$orderId');
    await see(id(RegExp(r'^orderDetails\.status(Locked)?$')));
  }

  Future<void> openCustomers() async {
    await tapId('drawer.customers');
    await see(id('customersList.searchField'));
  }

  Future<void> openNewOrder() async {
    await tapId('home.newOrder');
    await seeText('Nova Ordem de Serviço');
  }

  /// Opens the details of a customer by its route, as a deep link does.
  Future<void> openCustomerById(String customerId) async {
    await go('/customer/$customerId');
    await seeText('Aparelhos do Cliente');
  }

  /// Opens the details of a customer from the customer list.
  Future<void> openCustomer(String name, String customerId) async {
    await openCustomers();
    await type('customersList.searchField', name);
    await tapId('customersList.card.$customerId');
    await seeText('Aparelhos do Cliente');
  }

  /// Fills the secondary phones of a customer form, as (name, number) pairs.
  Future<void> addSecondaryPhones(List<(String, String)> phones) async {
    for (final (index, (name, number)) in phones.indexed) {
      await tapId('secondaryPhone.add');
      await type('secondaryPhone.$index.name', name);
      await type('secondaryPhone.$index.number', number);
    }
  }

  /// Opens the only customer the list finds for [name].
  Future<void> openOnlyCustomer(String name) async {
    await openCustomers();
    await type('customersList.searchField', name);
    await seeShown('1 cliente encontrado');
    await tap(id(RegExp(r'^customersList\.card\.')));
    await seeShown('Ficha do Cliente');
  }

  /// Types [date] (dd/mm/yyyy) in the open date picker, in input mode.
  Future<void> typeDate(String date) async {
    await tap(shown('Mudar para modo de entrada'));
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(EditableText),
    );
    await _waitFor(field, 'No date field');
    await $(field).enterText(date);
  }

  /// Picks the day [label] (a Maestro regex) in the open date picker, moving
  /// on a month when it is not shown.
  Future<void> pickDay(String label) async {
    final day = matching(label);
    await settle();
    if (!_matches(day)) await tap(shown('Próximo mês'));
    await tap(day);
  }

  /// The card of a customer in step 1 of a new order, by its phone
  /// (`11988880001`): Maestro reads the digits, the screen shows them formatted.
  Finder customerCard(String phone) {
    final local = phone.substring(2);
    final split = local.length - 4;
    return shown(
      RegExp('$phone|${local.substring(0, split)}-?${local.substring(split)}'),
    );
  }

  /// Opens a new order and searches step 1 for [query].
  Future<void> searchNewOrder(String query) async {
    await openNewOrder();
    await type('newOrder.customerSearch', query);
  }

  /// Lets a search answer before checking that something is not there.
  Future<void> settle() => $.pump(const Duration(milliseconds: 1500));

  Future<void> openOrders() async {
    await tapId('drawer.orders');
    await seeText('Ordens de serviço');
  }

  Future<void> openFilters() async {
    await tapId('ordersList.advancedButton');
    await seeText('Filtros Avançados');
  }

  /// Closes the filters, which cover the list, and checks the total.
  Future<void> closeFilters(String expected) async {
    await tapId('ordersList.sideSheet.close');
    await seeText('OS encontradas: $expected');
  }
}
