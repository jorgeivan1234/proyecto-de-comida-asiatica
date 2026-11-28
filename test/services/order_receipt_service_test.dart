import 'package:ccomcercio_electronico/models/order.dart';
import 'package:ccomcercio_electronico/models/order_item.dart';
import 'package:ccomcercio_electronico/services/order_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds a printable PDF receipt for a paid order', () async {
    final order = Order(
      id: 32,
      createdAt: DateTime.utc(2026, 11, 27, 12),
      items: const [
        OrderItem(productName: 'Té Oolong Frío', quantity: 1, unitPrice: 50),
        OrderItem(
          productName: 'Té de Burbujas Taro',
          quantity: 1,
          unitPrice: 75,
        ),
      ],
      status: 'paid',
      paymentStatus: 'approved',
      paymentMethod: 'online',
      fulfillmentMethod: 'pickup',
    );

    final bytes = await OrderReceiptService.buildPdf(order);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(500));
  });
}
