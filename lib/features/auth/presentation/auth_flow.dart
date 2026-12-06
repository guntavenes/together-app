import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/localization/app_strings.dart';
import '../application/auth_providers.dart';
import '../../shared/application/providers.dart';
import '../../../shared/widgets/common.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/memories_bosphorus.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: .12),
                    Colors.black.withValues(alpha: .28),
                    const Color(0xFF100C0E).withValues(alpha: .96),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Text(
                        'together.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Spacer(),
                      _DemoPill(),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    s.t(
                      'İkinize ait\ntek bir dünya.',
                      'One world,\njust for you two.',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.t(
                      'Anılarınızı saklayın, planlarınızı paylaşın ve birbirinizi her gün yeniden keşfedin.',
                      'Keep your memories, share your plans, and rediscover each other every day.',
                    ),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .78),
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _WelcomeFeature(
                        icon: Icons.photo_library_outlined,
                        label: s.t('Ortak anılar', 'Shared memories'),
                      ),
                      _WelcomeFeature(
                        icon: Icons.event_outlined,
                        label: s.t('Planlar', 'Plans'),
                      ),
                      _WelcomeFeature(
                        icon: Icons.forum_outlined,
                        label: s.t('Her gün bir soru', 'A daily question'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF3D1723),
                    ),
                    onPressed: () => context.go('/language'),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    iconAlignment: IconAlignment.end,
                    label: Text(s.t('Başlayalım', 'Let’s begin')),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.t(
                      'Devam ederek gizlilik koşullarını kabul edersiniz.',
                      'By continuing, you agree to our privacy terms.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeFeature extends StatelessWidget {
  const _WelcomeFeature({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .12),
      border: Border.all(color: Colors.white.withValues(alpha: .16)),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _DemoPill extends StatelessWidget {
  const _DemoPill();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .28),
      border: Border.all(color: Colors.white24),
      borderRadius: BorderRadius.circular(99),
    ),
    child: const Text(
      'DEMO',
      style: TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    ),
  );
}

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(localeProvider).languageCode;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton.filledTonal(
                  onPressed: () => context.go('/welcome'),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const Spacer(),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF9DB3), Color(0xFF8F2949)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                selected == 'tr' ? 'Dilini seç' : 'Choose your language',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                selected == 'tr'
                    ? 'Uygulama dilini daha sonra ayarlardan değiştirebilirsin.'
                    : 'You can change the app language later in settings.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 30),
              _LanguageTile(
                flag: 'TR',
                title: 'Türkçe',
                subtitle: 'Türkiye',
                selected: selected == 'tr',
                onTap: () => ref.read(localeProvider.notifier).state =
                    const Locale('tr'),
              ),
              const SizedBox(height: 12),
              _LanguageTile(
                flag: 'EN',
                title: 'English',
                subtitle: 'International',
                selected: selected == 'en',
                onTap: () => ref.read(localeProvider.notifier).state =
                    const Locale('en'),
              ),
              const Spacer(flex: 2),
              FilledButton(
                onPressed: () => context.go('/login'),
                child: Text(selected == 'tr' ? 'Devam et' : 'Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });
  final String flag, title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Card(
      color: selected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: .1)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor.withValues(alpha: .2),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  flag,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        color: Theme.of(context).colorScheme.onPrimary,
                        size: 18,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(28),
          children: [
            const Brand(),
            const SizedBox(height: 42),
            Text(
              s.t('Tekrar hoş geldin', 'Welcome back'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              s.t(
                'E-postana tek kullanımlık güvenli bağlantı göndereceğiz.',
                'We’ll send a secure one-time link to your email.',
              ),
            ),
            const SizedBox(height: 28),
            Form(
              key: form,
              child: TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: s.t('E-posta', 'Email'),
                  prefixIcon: const Icon(Icons.mail_outline),
                ),
                validator: (v) =>
                    v != null && RegExp(r'^.+@.+\..+$').hasMatch(v)
                    ? null
                    : s.t('Geçerli bir e-posta girin', 'Enter a valid email'),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        s.t(
                          'Demo doğrulaması tamamlandı',
                          'Demo verification complete',
                        ),
                      ),
                    ),
                  );
                  context.go('/pair');
                }
              },
              child: Text(s.t('Güvenli bağlantı gönder', 'Send secure link')),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                email.text = 'demo@together.app';
                form.currentState?.validate();
                context.go('/pair');
              },
              child: Text(s.t('Demo ile devam et', 'Continue with demo')),
            ),
          ],
        ),
      ),
    );
  }
}

class ModernLoginScreen extends ConsumerStatefulWidget {
  const ModernLoginScreen({super.key});
  @override
  ConsumerState<ModernLoginScreen> createState() => _ModernLoginScreenState();
}

class _ModernLoginScreenState extends ConsumerState<ModernLoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final otp = TextEditingController();
  final password = TextEditingController();
  StreamSubscription<AuthState>? _authSubscription;
  bool loading = false;
  bool linkSent = false;
  bool passwordMode = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(supabaseConfiguredProvider)) {
      final repository = ref.read(authRepositoryProvider);
      if (repository.currentSession != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/pair');
        });
      }
      _authSubscription = repository.authChanges.listen((state) {
        if (state.event == AuthChangeEvent.signedIn && mounted) {
          context.go('/pair');
        }
      }, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    email.dispose();
    otp.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    final s = AppStrings.of(context);
    if (otp.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t('6 haneli kodu girin.', 'Enter the 6-digit code.')),
        ),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyEmailOtp(email.text, otp.text);
      if (mounted) context.go('/pair');
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _continue({bool demo = false}) async {
    if (demo) {
      context.go('/pair');
      return;
    }
    if (!form.currentState!.validate()) return;
    final s = AppStrings.of(context);
    if (!ref.read(supabaseConfiguredProvider)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t(
              'Bu derlemede Supabase bağlantısı yok. Demo ile devam edebilirsin.',
              'Supabase is not configured in this build. You can continue with the demo.',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => loading = true);
    try {
      if (passwordMode) {
        await ref
            .read(authRepositoryProvider)
            .signInWithPassword(email.text, password.text);
        if (mounted) context.go('/pair');
      } else {
        await ref.read(authRepositoryProvider).sendMagicLink(email.text);
        if (mounted) setState(() => linkSent = true);
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.t(
                'Bağlantı gönderilemedi. İnternetini kontrol edip tekrar dene.',
                'Could not send the link. Check your connection and try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => context.go('/language'),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const Spacer(),
                const Brand(),
              ],
            ),
            const SizedBox(height: 54),
            Container(
              width: 66,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.mark_email_unread_outlined,
                color: Theme.of(context).colorScheme.primary,
                size: 31,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              s.t('Tekrar hoş geldin', 'Welcome back'),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.t(
                passwordMode
                    ? 'Supabase’te oluşturduğun test hesabıyla güvenli şekilde giriş yap.'
                    : 'Şifre hatırlamana gerek yok. E-postana güvenli, tek kullanımlık bir giriş bağlantısı göndereceğiz.',
                passwordMode
                    ? 'Sign in securely with the test account you created in Supabase.'
                    : 'No password to remember. We’ll email you a secure, one-time sign-in link.',
              ),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                height: 1.45,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            Form(
              key: form,
              child: Column(
                children: [
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: passwordMode
                        ? TextInputAction.next
                        : TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      labelText: s.t('E-posta adresin', 'Your email'),
                      hintText: 'ornek@email.com',
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (v) =>
                        v != null && RegExp(r'^.+@.+\..+$').hasMatch(v.trim())
                        ? null
                        : s.t(
                            'Geçerli bir e-posta girin',
                            'Enter a valid email',
                          ),
                    onFieldSubmitted: (_) {
                      if (!passwordMode) _continue();
                    },
                  ),
                  if (passwordMode) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: s.t('Parola', 'Password'),
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                      ),
                      validator: (value) => value != null && value.length >= 6
                          ? null
                          : s.t(
                              'Parola en az 6 karakter olmalı',
                              'Password must be at least 6 characters',
                            ),
                      onFieldSubmitted: (_) => _continue(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: loading ? null : () => _continue(),
              icon: loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      passwordMode
                          ? Icons.login_rounded
                          : linkSent
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                    ),
              iconAlignment: IconAlignment.end,
              label: Text(
                passwordMode
                    ? s.t('Parola ile giriş yap', 'Sign in with password')
                    : linkSent
                    ? s.t('E-postanı kontrol et', 'Check your email')
                    : s.t('Güvenli bağlantı gönder', 'Send secure link'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: loading
                  ? null
                  : () => setState(() {
                      passwordMode = !passwordMode;
                      linkSent = false;
                    }),
              icon: Icon(
                passwordMode
                    ? Icons.mark_email_unread_outlined
                    : Icons.password_rounded,
              ),
              label: Text(
                passwordMode
                    ? s.t(
                        'E-posta bağlantısıyla giriş yap',
                        'Sign in with email link',
                      )
                    : s.t(
                        'Test hesabıyla parola kullan',
                        'Use password for a test account',
                      ),
              ),
            ),
            if (linkSent && !passwordMode) ...[
              const SizedBox(height: 12),
              Text(
                s.t(
                  'Giriş bağlantısını ${email.text} adresine gönderdik. Bu ekranı açık bırakabilirsin.',
                  'We sent a sign-in link to ${email.text}. You can leave this screen open.',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: InputDecoration(
                  counterText: '',
                  labelText: s.t(
                    '6 haneli doğrulama kodu',
                    '6-digit verification code',
                  ),
                  prefixIcon: const Icon(Icons.pin_outlined),
                ),
                onSubmitted: (_) => _verifyOtp(),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: loading ? null : _verifyOtp,
                child: Text(s.t('Kodu doğrula', 'Verify code')),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Divider(
                    color: Theme.of(
                      context,
                    ).dividerColor.withValues(alpha: .25),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    s.t('veya', 'or'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: Divider(
                    color: Theme.of(
                      context,
                    ).dividerColor.withValues(alpha: .25),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () => _continue(demo: true),
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(
                s.t('Demo çiftini keşfet', 'Explore the demo couple'),
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    size: 21,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.t(
                        'Bağlantı 10 dakika geçerlidir. E-postan hiçbir zaman partnerinle paylaşılmaz.',
                        'The link is valid for 10 minutes. Your email is never shared with your partner.',
                      ),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PairScreen extends StatefulWidget {
  const PairScreen({super.key});
  @override
  State<PairScreen> createState() => _PairScreenState();
}

class _PairScreenState extends State<PairScreen> {
  final code = TextEditingController();
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: const Brand()),
      body: ListView(
        padding: const EdgeInsets.all(28),
        children: [
          Text(
            s.t('Dünyanızı birleştirin', 'Connect your worlds'),
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            s.t(
              'Partnerine davet kodunu gönder veya onun kodunu kullan.',
              'Send your invite code or use your partner’s.',
            ),
          ),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(s.t('DAVET KODUN', 'YOUR INVITE CODE')),
                  const SizedBox(height: 12),
                  Text(
                    'TGR-8K4M',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      letterSpacing: 4,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.t('Kod kopyalandı', 'Code copied')),
                      ),
                    ),
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: code,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: s.t('Partner kodu', 'Partner code'),
              prefixIcon: const Icon(Icons.link),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => context.go('/app'),
            child: Text(s.t('Eşleş ve devam et', 'Pair & continue')),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.go('/app'),
            child: Text(
              s.t('Demo çiftiyle devam et', 'Continue with demo couple'),
            ),
          ),
        ],
      ),
    );
  }
}
