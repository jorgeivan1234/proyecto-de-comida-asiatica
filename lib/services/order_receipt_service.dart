import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/order.dart';

class OrderReceiptService {
  static Future<void> printOrderReceipt(Order order) async {
    await Printing.layoutPdf(
      name: 'ticket-pedido-${order.id}.pdf',
      onLayout: (_) => buildPdf(order),
    );
  }

  static Future<Uint8List> buildPdf(Order order) async {
    final document = pw.Document();
    final createdAt = order.createdAt.toLocal();
    final date =
        '${createdAt.day.toString().padLeft(2, '0')}/'
        '${createdAt.month.toString().padLeft(2, '0')}/'
        '${createdAt.year} '
        '${createdAt.hour.toString().padLeft(2, '0')}:'
        '${createdAt.minute.toString().padLeft(2, '0')}';

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => pw.Center(
          child: pw.Container(
            width: 300,
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
            ),
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  'COMIDA ASIÁTICA',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Ticket de compra · Pedido #${order.id}',
                  textAlign: pw.TextAlign.center,
                ),
                pw.Text('Fecha: $date', textAlign: pw.TextAlign.center),
                pw.Divider(),
                for (final item in order.items)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 4),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '${item.quantity} × ${item.productName}',
                          ),
                        ),
                        pw.Text('\$${item.subtotal.toStringAsFixed(2)}'),
                      ],
                    ),
                  ),
                pw.Divider(),
                _totalRow('Total pagado', order.total),
                if (order.paymentMethod != null)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6),
                    child: pw.Text(
                      'Método de pago: ${_paymentMethodLabel(order.paymentMethod!)}',
                    ),
                  ),
                if (order.fulfillmentMethod != null)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(
                      'Entrega: ${_fulfillmentLabel(order.fulfillmentMethod!)}',
                    ),
                  ),
                if (order.deliveryAddress != null)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text('Dirección: ${order.deliveryAddress}'),
                  ),
                pw.SizedBox(height: 16),
                pw.Text(
                  '¡Gracias por tu compra!',
                  textAlign: pw.TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return document.save();
  }

  static pw.Widget _totalRow(String label, double total) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text(
          '\$${total.toStringAsFixed(2)} MXN',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static String _paymentMethodLabel(String method) {
    return switch (method) {
      'online' => 'En línea',
      'cash' => 'Efectivo',
      'wallet' => 'Saldo de tienda',
      _ => method,
    };
  }

  static String _fulfillmentLabel(String method) {
    return switch (method) {
      'pickup' => 'Recoger en local',
      'delivery' => 'Entrega a domicilio',
      _ => method,
    };
  }
}
