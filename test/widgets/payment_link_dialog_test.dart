import 'package:ccomcercio_electronico/widgets/payment_link_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('customer can defer opening the payment link', (tester) async {
    bool? opened;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async {
                opened = await showPaymentLinkDialog(
                  context,
                  Uri.parse('https://www.mercadopago.com.mx/checkout'),
                );
              },
              child: const Text('Continuar'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir Mercado Pago'), findsOneWidget);

    await tester.tap(find.text('Pagar después'));
    await tester.pumpAndSettle();

    expect(opened, isFalse);
    expect(find.text('Tu pedido está listo'), findsNothing);
  });
}
