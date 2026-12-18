import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Monta [field] numa rota empilhada sobre uma raiz, com GoRouter real. Assim o
/// "voltar" do sistema tem para onde sair, e o teste prova que ele fecha só a
/// lista do campo: a rota do campo continua visível.
Future<void> pumpFieldOnRoute(
  WidgetTester tester,
  Widget field, {
  double height = 100,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/campo'),
            child: const Text('raiz'),
          ),
        ),
      ),
      GoRoute(
        path: '/campo',
        builder: (_, _) => Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(width: 300, height: height, child: field),
          ),
        ),
      ),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.tap(find.text('raiz'));
  await tester.pumpAndSettle();
}
