import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/user_role_provider.dart';
import '../services/firebase_auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isLoading = false;
  bool _termsAccepted = false;

  Future<void> _readAndAcceptTerms() async {
    final accepted = await context.push<bool>('/terms', extra: true);
    if (!mounted || accepted != true) return;

    setState(() => _termsAccepted = true);
  }

  Future<void> _submit() async {
    if (!_termsAccepted) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    var accountCreated = false;

    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      final user = credential.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'internal-error',
          message: 'Firebase no devolvió el usuario creado.',
        );
      }
      accountCreated = true;
      await user.updateDisplayName(_nameController.text.trim());
      await FirebaseAuthService.instance.prepareSupabaseAccess(user);
      await FirebaseAuthService.instance.ensureProfile(
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      if (!mounted) return;
      await context.read<UserRoleProvider>().refresh();
      if (!mounted) return;
      context.go('/home');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_firebaseErrorMessage(error))));
    } on PostgrestException catch (error) {
      if (!mounted) return;
      final prefix = accountCreated
          ? 'La cuenta se creó en Firebase, pero no se pudo preparar su perfil. '
                'No vuelvas a registrarte; intenta iniciar sesión después. '
          : 'No se pudo preparar el perfil. ';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$prefix${error.message}')));
    } on Exception catch (error) {
      if (!mounted) return;
      final prefix = accountCreated
          ? 'La cuenta se creó en Firebase, pero no se completó el perfil. '
                'No vuelvas a registrarte; inicia sesión para reintentar. '
          : 'No se pudo crear la cuenta. ';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$prefix$error')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _firebaseErrorMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
      'invalid-email' => 'El correo electrónico no es válido.',
      'weak-password' => 'La contraseña no cumple los requisitos.',
      'too-many-requests' =>
        'Firebase limitó temporalmente los intentos. Espera un momento.',
      'network-request-failed' => 'Revisa tu conexión a internet.',
      'supabase-role-claim-failed' =>
        '${error.message ?? 'No se pudo preparar el acceso a Supabase.'} '
            'No vuelvas a registrarte; la cuenta ya existe.',
      _ => error.message ?? 'No se pudo crear la cuenta.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF18243A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_add_alt_1, size: 48),
                        const SizedBox(height: 8),
                        const Text(
                          'Crea tu cuenta',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Falta el nombre.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Teléfono',
                            prefixIcon: Icon(Icons.phone_outlined),
                            helperText: 'Ingresa 10 dígitos.',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (value) {
                            if (value == null ||
                                !RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                              return 'Ingresa un teléfono de 10 dígitos.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Falta el correo electrónico.';
                            }
                            if (!value.trim().contains('@')) {
                              return 'Ingresa un correo válido.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: Icon(Icons.lock_outline),
                            helperText: '12+ caracteres, mayúscula, minúscula, número y símbolo.',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Falta la contraseña.';
                            }
                            if (value.length < 12) {
                              return 'Usa al menos 12 caracteres.';
                            }
                            if (!RegExp(r'[A-Z]').hasMatch(value) ||
                                !RegExp(r'[a-z]').hasMatch(value)) {
                              return 'Incluye mayúsculas y minúsculas.';
                            }
                            if (!RegExp(r'[0-9]').hasMatch(value)) {
                              return 'Incluye al menos un número.';
                            }
                            if (!RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
                              return 'Incluye al menos un símbolo.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Para crear tu cuenta, lee los términos hasta el final y acéptalos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.black54),
                        ),
                        TextButton.icon(
                          onPressed: _isLoading ? null : _readAndAcceptTerms,
                          icon: Icon(
                            _termsAccepted
                                ? Icons.check_circle
                                : Icons.description_outlined,
                          ),
                          label: Text(
                            _termsAccepted
                                ? 'Términos de uso aceptados'
                                : 'Leer y aceptar términos de uso',
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _isLoading || !_termsAccepted
                                ? null
                                : _submit,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Crear cuenta'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                        ),
                      ],
                    ),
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
