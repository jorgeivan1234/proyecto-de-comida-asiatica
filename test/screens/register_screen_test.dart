import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:ccomcercio_electronico/screens/legal_screens.dart';
import 'package:ccomcercio_electronico/screens/register_screen.dart';

GoRouter _createTestRouter() {
  return GoRouter(
    initialLocation: '/register',
    routes: [
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/terms',
        builder: (context, state) =>
            TermsScreen(requireAcceptance: state.extra == true),
      ),
    ],
  );
}

Future<void> _pumpRegisterWithAcceptedTerms(WidgetTester tester) async {
  final router = _createTestRouter();
  addTearDown(router.dispose);

  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.tap(find.text('Leer y aceptar términos de uso'));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView), const Offset(0, -5000));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Aceptar términos y volver'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rejects short phone numbers and weak passwords', (tester) async {
    await _pumpRegisterWithAcceptedTerms(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Jorge');
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'jorge@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'Shortpass1');
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pump();

    expect(find.text('Ingresa un teléfono de 10 dígitos.'), findsOneWidget);
    expect(find.text('Usa al menos 12 caracteres.'), findsOneWidget);
  });

  testWidgets('limits the phone field to 10 digits', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    final phoneField = find.byType(TextFormField).at(1);
    await tester.enterText(phoneField, '123456789012');

    final editableText = tester.widget<EditableText>(
      find.descendant(of: phoneField, matching: find.byType(EditableText)),
    );
    expect(editableText.controller.text, '1234567890');
  });

  testWidgets('requires a symbol in an otherwise strong password', (
    tester,
  ) async {
    await _pumpRegisterWithAcceptedTerms(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Jorge');
    await tester.enterText(find.byType(TextFormField).at(1), '1234567890');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'jorge@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'StrongPass123');
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pump();

    expect(find.text('Incluye al menos un símbolo.'), findsOneWidget);
  });

  testWidgets('requires scrolling to and accepting the terms before signup', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = _createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    final createAccount = find.widgetWithText(FilledButton, 'Crear cuenta');
    expect(tester.widget<FilledButton>(createAccount).onPressed, isNull);

    await tester.tap(find.text('Leer y aceptar términos de uso'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byTooltip('carrito'), findsNothing);

    final disabledAccept = find.widgetWithText(
      FilledButton,
      'Desplázate hasta el final para aceptar',
    );
    expect(tester.widget<FilledButton>(disabledAccept).onPressed, isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar términos y volver'));
    await tester.pumpAndSettle();

    expect(tester.widget<FilledButton>(createAccount).onPressed, isNotNull);
  });
}
