import 'package:ccomcercio_electronico/models/product.dart';
import 'package:ccomcercio_electronico/providers/cart_provider.dart';
import 'package:ccomcercio_electronico/widgets/product_cart_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  final product = Product(
    id: 1,
    name: 'Udon de Pollo al Curry',
    description: 'Prueba',
    price: 130,
    category: 'Platillos',
    image: 'assets/icon/logo.png',
    stock: 5,
  );

  testWidgets('adding a product shows its cart flight confirmation', (
    tester,
  ) async {
    final cart = CartProvider();
    addTearDown(cart.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => addProductAndOfferNextStep(context, product),
                child: const Text('Agregar producto'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Agregar producto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));

    expect(cart.itemCount, 1);
    expect(find.text('Udon de Pollo al Curry'), findsOneWidget);
    expect(find.text('¡Enviado al carrito!'), findsOneWidget);
    expect(find.text('VER CARRITO'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
