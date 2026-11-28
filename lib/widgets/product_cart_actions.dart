import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/cart_provider.dart';

Future<void> addProductAndOfferNextStep(
  BuildContext context,
  Product product,
) async {
  if (!_addProduct(context, product)) return;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF6F4E37),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        content: _CartAddedSnackContent(product: product),
        action: SnackBarAction(
          label: 'VER CARRITO',
          textColor: const Color(0xFFFFF8E7),
          onPressed: () {
            if (context.mounted) context.push('/cart');
          },
        ),
      ),
    );
}

void buyProductNow(BuildContext context, Product product) {
  if (!_addProduct(context, product)) return;
  context.push('/checkout');
}

bool _addProduct(BuildContext context, Product product) {
  final added = context.read<CartProvider>().addProduct(product);
  if (!added) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('No hay más existencias de ${product.name}')),
      );
  }
  return added;
}

class _CartAddedSnackContent extends StatelessWidget {
  const _CartAddedSnackContent({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ProductCartFlight(product: product),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Text('¡Enviado al carrito!'),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductCartFlight extends StatelessWidget {
  const _ProductCartFlight({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 48,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeInOutCubic,
        builder: (context, progress, image) {
          final alignment = Alignment.lerp(
            const Alignment(-0.55, 0),
            const Alignment(0.42, 0),
            progress,
          )!;
          final opacity = progress < 0.8 ? 1.0 : (1 - progress) / 0.2;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.shopping_cart_outlined,
                  color: Color(0xFFFFF8E7),
                  size: 28,
                ),
              ),
              Align(
                alignment: alignment,
                child: Transform.translate(
                  offset: Offset(0, -math.sin(progress * math.pi) * 8),
                  child: Opacity(opacity: opacity, child: image),
                ),
              ),
              if (progress >= 0.8)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle,
                    color: Color(0xFFB7E4AE),
                    size: 17,
                  ),
                ),
            ],
          );
        },
        child: ClipOval(
          child: Image.asset(
            product.image,
            width: 30,
            height: 30,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const ColoredBox(
              color: Color(0xFFFFF8E7),
              child: Icon(
                Icons.ramen_dining,
                color: Color(0xFF6F4E37),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
