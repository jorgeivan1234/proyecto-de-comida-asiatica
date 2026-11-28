import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LegalFooter extends StatelessWidget {
  const LegalFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: const Color(0xFF6F4E37),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          const Text(
            'Asiatic - Bite',
            style: TextStyle(color: Color(0xFFFFF8E7)),
          ),
          TextButton(
            onPressed: () => context.push('/privacy'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFF3E5AB),
            ),
            child: const Text('Aviso de privacidad'),
          ),
          TextButton(
            onPressed: () => context.push('/terms'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFF3E5AB),
            ),
            child: const Text('Términos y condiciones'),
          ),
        ],
      ),
    );
  }
}
