import 'package:supabase_flutter/supabase_flutter.dart';
class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signUp(
      email: email,
      password: password,
    );
  }
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
  User? get currentUser => _supabase.auth.currentUser;
}