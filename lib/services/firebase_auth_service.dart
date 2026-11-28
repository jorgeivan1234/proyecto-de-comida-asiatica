import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class FirebaseAuthService {
  FirebaseAuthService._();

  static final FirebaseAuthService instance = FirebaseAuthService._();

  Future<void> prepareSupabaseAccess(User user) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'set-firebase-auth-role',
      );
      if (response.status < 200 || response.status >= 300) {
        throw FirebaseAuthException(
          code: 'supabase-role-claim-failed',
          message:
              'La función set-firebase-auth-role respondió '
              'HTTP ${response.status}.',
        );
      }
    } on FunctionException catch (error) {
      final details = error.details?.toString();
      final detailMessage =
          details == null || details.isEmpty ? '' : ' Detalle: $details';
      throw FirebaseAuthException(
        code: 'supabase-role-claim-failed',
        message: error.status == 0
            ? 'No se recibió respuesta de Supabase. Revisa la conexión y '
                'SUPABASE_URL.$detailMessage'
            : 'La función set-firebase-auth-role respondió '
                'HTTP ${error.status}.$detailMessage',
      );
    }

    final token = await user.getIdTokenResult(true);
    if (token.claims?['role'] != 'authenticated') {
      throw FirebaseAuthException(
        code: 'supabase-role-claim-failed',
        message: 'Firebase no actualizó el permiso de acceso esperado.',
      );
    }
  }

  Future<void> ensureProfile({
    String? fullName,
    String? phone,
  }) async {
    await Supabase.instance.client.rpc(
      'ensure_firebase_user_profile',
      params: {
        'p_full_name': fullName,
        'p_phone': phone,
      },
    );
  }
}
