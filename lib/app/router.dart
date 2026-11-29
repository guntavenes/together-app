import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/auth/presentation/auth_flow.dart';
import '../features/auth/application/auth_providers.dart';
import '../features/home/presentation/app_shell.dart';
import '../features/pairing/presentation/live_pair_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/welcome',
  redirect: (context, state) {
    final uri = state.uri;
    final configured =
        supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
    final signedIn =
        configured && Supabase.instance.client.auth.currentSession != null;
    if (uri.scheme == 'together' && uri.host == 'login-callback') {
      return signedIn ? '/pair' : '/login';
    }
    if (signedIn &&
        const {'/welcome', '/language', '/login'}.contains(uri.path)) {
      return '/pair';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
    GoRoute(path: '/language', builder: (_, _) => const LanguageScreen()),
    GoRoute(path: '/login', builder: (_, _) => const ModernLoginScreen()),
    GoRoute(path: '/pair', builder: (_, _) => const LivePairScreen()),
    GoRoute(path: '/app', builder: (_, _) => const AppShell()),
  ],
);
