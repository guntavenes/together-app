import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/app_strings.dart';
import '../../auth/application/auth_providers.dart';
import '../../shared/application/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final p = ref.watch(profileProvider);
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Profil ve ayarlar', 'Profile & settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          p.when(
            data: (value) => Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      child: Icon(Icons.person, size: 34),
                    ),
                    const SizedBox(width: 18),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value.userName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '${s.t('Partner', 'Partner')}: ${value.partnerName}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            loading: () => const LinearProgressIndicator(),
            error: (_, _) =>
                Text(s.t('Profil yüklenemedi', 'Profile failed to load')),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(s.t('Dil', 'Language')),
                  trailing: DropdownButton<String>(
                    value: ref.watch(localeProvider).languageCode,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(localeProvider.notifier).state = Locale(v);
                      }
                    },
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(s.t('Koyu tema', 'Dark theme')),
                  value: mode == ThemeMode.dark,
                  onChanged: (v) => ref.read(themeModeProvider.notifier).state =
                      v ? ThemeMode.dark : ThemeMode.light,
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(s.t('Bildirimler', 'Notifications')),
                  trailing: const Icon(Icons.chevron_right),
                ),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(
                    s.t('Gizlilik ve güvenlik', 'Privacy & security'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: Text(s.t('Partner bağlantısı', 'Partner connection')),
              subtitle: Text(s.t('Bağlı ve güvende', 'Connected securely')),
              trailing: const Icon(Icons.check_circle_outline),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () async {
              if (ref.read(supabaseConfiguredProvider)) {
                await ref.read(authRepositoryProvider).signOut();
              }
              if (context.mounted) context.go('/welcome');
            },
            icon: const Icon(Icons.logout),
            label: Text(s.t('Çıkış yap', 'Sign out')),
          ),
          const SizedBox(height: 12),
          Text(
            ref.watch(supabaseConfiguredProvider)
                ? 'together. 1.0.0 • SUPABASE'
                : 'together. 1.0.0 • DEMO MODE',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
