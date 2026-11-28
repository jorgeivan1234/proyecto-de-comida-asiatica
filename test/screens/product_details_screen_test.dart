import 'package:ccomcercio_electronico/models/product.dart';
import 'package:ccomcercio_electronico/screens/product_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  final product = Product(
    id: 1,
    name: 'Ramen de prueba',
    description: 'Descripción de prueba',
    price: 99,
    category: 'Almuerzos',
    image: 'assets/icon/logo.png',
    stock: 5,
  );

  testWidgets('product details content is laid out within the viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(762, 870);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: ProductDetailsScreen(product: product)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ramen de prueba'), findsOneWidget);
    expect(find.text('Descripción de prueba'), findsOneWidget);
    expect(find.text('5 disponibles'), findsOneWidget);
    expect(find.text('Volver a productos'), findsOneWidget);

    final cardRect = tester.getRect(find.byType(Card).first);
    expect(cardRect.width, 722);
    expect(cardRect.height, greaterThan(0));
    expect(cardRect.left, 20);
  });

  testWidgets('back button returns to the previous route', (tester) async {
    final router = GoRouter(
      initialLocation: '/products',
      routes: [
        GoRoute(
          path: '/products',
          builder: (context, state) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.push('/details', extra: product),
                child: const Text('Abrir detalle'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/details',
          builder: (context, state) =>
              ProductDetailsScreen(product: state.extra! as Product),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Abrir detalle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver a productos'));
    await tester.pumpAndSettle();

    expect(find.text('Abrir detalle'), findsOneWidget);
  });
}
