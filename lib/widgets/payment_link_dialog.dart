import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool> showPaymentLinkDialog(
  BuildContext context,
  Uri checkoutUrl,
) async {
  final opened = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFFFFF8E7),
      title: const Text('Tu pedido está listo'),
      content: const Text(
        'Abre Mercado Pago para completar el pago. Si prefieres hacerlo '
        'después, podrás continuar desde Mis pedidos.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Pagar después'),
        ),
        FilledButton.icon(
          onPressed: () async {
            try {
              final didOpen = await launchUrl(
                checkoutUrl,
                mode: LaunchMode.externalApplication,
              );
              if (!dialogContext.mounted) return;
              if (didOpen) {
                Navigator.pop(dialogContext, true);
              } else {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'No se pudo abrir Mercado Pago. Inténtalo otra vez.',
                    ),
                  ),
                );
              }
            } on Exception catch (error) {
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text('No se pudo abrir Mercado Pago: $error'),
                ),
              );
            }
          },
          icon: const Icon(Icons.open_in_new),
          label: const Text('Abrir Mercado Pago'),
        ),
      ],
    ),
  );

  return opened ?? false;
}
