import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../auth/application/auth_providers.dart';
import '../data/couple_repository.dart';
import '../domain/models.dart';

final repositoryProvider = Provider<CoupleRepository>((ref) {
  final configured = ref.watch(supabaseConfiguredProvider);
  if (configured && Supabase.instance.client.auth.currentSession != null) {
    return SupabaseCoupleRepository(Supabase.instance.client);
  }
  return DemoCoupleRepository();
});
final localeProvider = StateProvider<Locale>((ref) => const Locale('tr'));
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final memoriesProvider = FutureProvider<List<Memory>>(
  (ref) => ref
      .watch(repositoryProvider)
      .memories()
      .timeout(const Duration(seconds: 6)),
);
final eventsProvider = FutureProvider<List<CoupleEvent>>(
  (ref) => ref
      .watch(repositoryProvider)
      .events()
      .timeout(const Duration(seconds: 6)),
);
final profileProvider = FutureProvider<CoupleProfile>(
  (ref) => ref
      .watch(repositoryProvider)
      .profile()
      .timeout(const Duration(seconds: 12)),
);
