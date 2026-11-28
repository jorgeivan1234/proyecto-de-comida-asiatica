import 'package:ccomcercio_electronico/config/router/app_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart';
import 'providers/cart_provider.dart';
import 'providers/user_role_provider.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseUrl.isEmpty || publishableKey.isEmpty) {
    final missingSettings = [
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (publishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ].join(' y ');
    runApp(SupabaseConfigurationErrorApp(missingSettings: missingSettings));
    return;
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: publishableKey,
    accessToken: () async =>
        await FirebaseAuth.instance.currentUser?.getIdToken(),
  );

  runApp(const MainApp());
}

class SupabaseConfigurationErrorApp extends StatelessWidget {
  const SupabaseConfigurationErrorApp({
    required this.missingSettings,
    super.key,
  });

  final String missingSettings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF8F2E8),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.settings_outlined,
                        color: Color(0xFF795548),
                        size: 40,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No se pudo iniciar la aplicación',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF3E2723),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Falta configurar $missingSettings. '
                        'Vuelve a compilar y publicar la versión web '
                        'con la configuración de Supabase.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF5D4037),
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => UserRoleProvider()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Comida asiatica',
        routerConfig: appRouter,
      ),
    );
  }
}
