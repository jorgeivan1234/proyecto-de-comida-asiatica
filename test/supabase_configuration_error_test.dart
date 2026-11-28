import 'package:ccomcercio_electronico/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('explains missing Supabase settings instead of showing blank',
      (tester) async {
    await tester.pumpWidget(
      const SupabaseConfigurationErrorApp(
        missingSettings: 'SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY',
      ),
    );

    expect(find.text('No se pudo iniciar la aplicación'), findsOneWidget);
    expect(
      find.textContaining('SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY'),
      findsOneWidget,
    );
  });
}
