import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/auth_repository.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment('SUPABASE_ANON_KEY');

final supabaseConfiguredProvider = Provider<bool>(
  (ref) => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty,
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!ref.watch(supabaseConfiguredProvider)) {
    throw StateError('Supabase is not configured for this build.');
  }
  return SupabaseAuthRepository(Supabase.instance.client);
});
