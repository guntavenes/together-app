import 'package:supabase_flutter/supabase_flutter.dart';

abstract class AuthRepository {
  Stream<AuthState> get authChanges;
  Session? get currentSession;
  Future<void> sendMagicLink(String email);
  Future<void> verifyEmailOtp(String email, String token);
  Future<void> signInWithPassword(String email, String password);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  Future<void> sendMagicLink(String email) => _client.auth.signInWithOtp(
    email: email.trim(),
    emailRedirectTo: 'together://login-callback',
    shouldCreateUser: true,
  );

  @override
  Future<void> verifyEmailOtp(String email, String token) => _client.auth
      .verifyOTP(email: email.trim(), token: token.trim(), type: OtpType.email);

  @override
  Future<void> signInWithPassword(String email, String password) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
