import 'package:ccomcercio_electronico/screens/legal_screens.dart';
import 'package:ccomcercio_electronico/widgets/legal_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('footer opens privacy notice without app navigation', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/catalog',
      routes: [
        GoRoute(
          path: '/catalog',
          builder: (context, state) =>
              const Scaffold(bottomNavigationBar: LegalFooter()),
        ),
        GoRoute(
          path: '/privacy',
          builder: (context, state) => const PrivacyScreen(),
        ),
        GoRoute(
          path: '/terms',
          builder: (context, state) => const TermsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Aviso de privacidad'));
    await tester.pumpAndSettle();

    expect(find.text('Aviso de Privacidad'), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('footer opens terms without app navigation', (tester) async {
    final router = GoRouter(
      initialLocation: '/catalog',
      routes: [
        GoRoute(
          path: '/catalog',
          builder: (context, state) =>
              const Scaffold(bottomNavigationBar: LegalFooter()),
        ),
        GoRoute(
          path: '/terms',
          builder: (context, state) => const TermsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Términos y condiciones'));
    await tester.pumpAndSettle();

    expect(find.text('Términos y condiciones'), findsOneWidget);
  });
}
