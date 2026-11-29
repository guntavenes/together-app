import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../auth/application/auth_providers.dart';
import '../application/pairing_providers.dart';

class LivePairScreen extends ConsumerStatefulWidget {
  const LivePairScreen({super.key});
  @override
  ConsumerState<LivePairScreen> createState() => _LivePairScreenState();
}

class _LivePairScreenState extends ConsumerState<LivePairScreen> {
  final partnerCode = TextEditingController();
  final formKey = GlobalKey<FormState>();
  String? inviteCode;
  Object? loadError;
  bool loadingInvite = false;
  bool joining = false;

  bool get isLive =>
      ref.read(supabaseConfiguredProvider) &&
      Supabase.instance.client.auth.currentSession != null;

  @override
  void initState() {
    super.initState();
    Future.microtask(_continueIfPaired);
  }

  Future<void> _continueIfPaired() async {
    if (!isLive) return;
    try {
      final paired = await ref.read(pairingRepositoryProvider).hasPartner();
      if (paired && mounted) context.go('/app');
    } catch (_) {
      // The invite UI remains available if the pairing state cannot be loaded.
    }
  }

  @override
  @override
  void dispose() {
    partnerCode.dispose();
    super.dispose();
  }

  Future<void> _loadInvite() async {
    if (!isLive) {
      if (mounted) {
        setState(() {
          inviteCode = 'TGR-8K4M';
          loadingInvite = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        loadingInvite = true;
        loadError = null;
      });
    }
    try {
      final code = await ref.read(pairingRepositoryProvider).createInvite();
      if (mounted) setState(() => inviteCode = code);
    } catch (error) {
      if (mounted) setState(() => loadError = error);
    } finally {
      if (mounted) setState(() => loadingInvite = false);
    }
  }

  Future<void> _join() async {
    if (!formKey.currentState!.validate()) return;
    if (!isLive) {
      context.go('/app');
      return;
    }
    setState(() => joining = true);
    try {
      await ref.read(pairingRepositoryProvider).consumeInvite(partnerCode.text);
      if (mounted) context.go('/app');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_friendlyError(error))));
      }
    } finally {
      if (mounted) setState(() => joining = false);
    }
  }

  String _friendlyError(Object error) {
    final s = AppStrings.of(context);
    final text = error.toString();
    if (text.contains('invalid_invite')) {
      return s.t(
        'Kod geçersiz veya süresi dolmuş.',
        'The code is invalid or expired.',
      );
    }
    if (text.contains('already_paired')) {
      return s.t(
        'Bu hesap zaten bir partnerle eşleşmiş.',
        'This account is already paired.',
      );
    }
    if (text.contains('couple_full')) {
      return s.t(
        'Bu çifte başka bir kişi eklenemez.',
        'This couple already has two members.',
      );
    }
    if (text.contains('rate_limited')) {
      return s.t(
        'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.',
        'Too many attempts. Try again later.',
      );
    }
    if (text.contains('create_partner_invite')) {
      return s.t(
        'Partner migration’ı henüz çalıştırılmamış.',
        'The pairing migration has not been applied yet.',
      );
    }
    return s.t(
      'Eşleştirme tamamlanamadı. Tekrar deneyin.',
      'Pairing failed. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
          children: [
            const Row(children: [Brand(), Spacer(), _SecurePill()]),
            const SizedBox(height: 42),
            Text(
              s.t('Dünyanızı\nbirleştirin', 'Connect your\nworlds'),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.05,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              s.t(
                'Partnerine özel kodunu gönder veya onun koduyla dünyasına katıl.',
                'Send your private code or join your partner’s world with theirs.',
              ),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                height: 1.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.key_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          s.t('DAVET KODUN', 'YOUR INVITE CODE'),
                          style: Theme.of(
                            context,
                          ).textTheme.labelLarge?.copyWith(letterSpacing: 1.2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (loadingInvite)
                      const CircularProgressIndicator()
                    else if (inviteCode == null && loadError == null) ...[
                      Icon(
                        Icons.mark_email_unread_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 38,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.t(
                          'Partnerini davet etmek için tek kullanımlık bir kod oluştur.',
                          'Create a one-time code to invite your partner.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: _loadInvite,
                        icon: const Icon(Icons.add_link_rounded),
                        label: Text(
                          s.t('Davet kodu oluştur', 'Create invite code'),
                        ),
                      ),
                    ] else if (loadError != null) ...[
                      Icon(
                        Icons.cloud_off_rounded,
                        color: Theme.of(context).colorScheme.error,
                        size: 34,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _friendlyError(loadError!),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _loadInvite,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(s.t('Tekrar dene', 'Try again')),
                      ),
                    ] else ...[
                      SelectableText(
                        inviteCode!,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                            ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: inviteCode!),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  s.t('Kod kopyalandı', 'Code copied'),
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded),
                        label: Text(s.t('Kodu kopyala', 'Copy code')),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.t(
                          'Kod 24 saat geçerlidir ve tek kullanımlıktır.',
                          'The code is valid for 24 hours and can be used once.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(s.t('veya', 'or')),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 22),
            Form(
              key: formKey,
              child: TextFormField(
                controller: partnerCode,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: InputDecoration(
                  labelText: s.t('Partner kodu', 'Partner code'),
                  hintText: 'TGR-XXXXXXXX',
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
                validator: (value) {
                  final code = value?.trim().toUpperCase() ?? '';
                  return RegExp(r'^TGR-[A-F0-9]{8}$').hasMatch(code)
                      ? null
                      : s.t(
                          'TGR-XXXXXXXX biçiminde bir kod girin.',
                          'Enter a code like TGR-XXXXXXXX.',
                        );
                },
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: joining ? null : _join,
              icon: joining
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.people_alt_outlined),
              label: Text(s.t('Eşleş ve devam et', 'Pair & continue')),
            ),
            if (!isLive) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/app'),
                child: Text(
                  s.t('Demo çiftiyle devam et', 'Continue with demo couple'),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () async {
                  await ref.read(authRepositoryProvider).signOut();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.switch_account_outlined),
                label: Text(
                  s.t(
                    'Farklı hesapla giriş yap',
                    'Sign in with another account',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SecurePill extends StatelessWidget {
  const _SecurePill();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 14,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 5),
        Text(
          'PRIVATE',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    ),
  );
}
