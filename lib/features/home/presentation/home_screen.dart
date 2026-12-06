import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';
import '../../capsule/presentation/time_capsule_card.dart';
import '../../future_messages/presentation/future_message_card.dart';
import 'pet_companion_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.onOpenMemories, this.onOpenCalendar});
  final VoidCallback? onOpenMemories;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final profile = ref.watch(profileProvider);
    final events = ref.watch(eventsProvider);
    final memories = ref.watch(memoriesProvider);
    final signals = ref.watch(partnerSignalsProvider);
    final streak = ref.watch(streakProvider);
    ref.listen(partnerSignalUpdatesProvider, (_, next) {
      if (next.hasValue) ref.invalidate(partnerSignalsProvider);
    });
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(eventsProvider);
          ref.invalidate(memoriesProvider);
          ref.invalidate(partnerSignalsProvider);
          ref.invalidate(streakProvider);
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              sliver: SliverList.list(
                children: [
                  _Header(
                    s: s,
                    unreadCount:
                        signals.asData?.value
                            .where((signal) => !signal.isRead)
                            .length ??
                        0,
                    onNotifications: () => _showPartnerSignals(
                      context,
                      ref,
                      s,
                      signals.asData?.value ?? const [],
                    ),
                  ),
                  const SizedBox(height: 14),
                  profile.when(
                    data: (p) => Text(
                      s.t(
                        'Hoş geldin ${p.userName} ✨ Bugün hikâyenize küçük bir şey ekleyin.',
                        'Welcome ${p.userName} ✨ Add a little something to your story today.',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 14),
                  streak.when(
                    data: (status) => _StreakCard(status: status, s: s),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 18),
                  profile.when(
                    data: (p) => _RelationshipHero(profile: p, s: s),
                    loading: () => const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => _InlineError(
                      label: s.t(
                        'Profil yüklenemedi',
                        'Could not load profile',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _LoveSignalCard(),
                  const SizedBox(height: 18),
                  const TimeCapsuleCard(),
                  const SizedBox(height: 18),
                  const FutureMessageCard(),
                  const SizedBox(height: 28),
                  _Title(
                    text: s.t('Birlikte', 'Together'),
                    action: s.t('Tümünü gör', 'See all'),
                    onTap: onOpenMemories,
                  ),
                  const SizedBox(height: 12),
                  memories.when(
                    data: (items) {
                      final favorite = items
                          .where((m) => m.voteCount > 0)
                          .fold<Memory?>(
                            null,
                            (best, item) =>
                                best == null || item.voteCount > best.voteCount
                                ? item
                                : best,
                          );
                      return _MemoryImageButton(
                        s: s,
                        onTap: onOpenMemories,
                        count: items.length,
                        favorite: favorite,
                      );
                    },
                    loading: () =>
                        _MemoryImageButton(s: s, onTap: onOpenMemories),
                    error: (_, _) =>
                        _MemoryImageButton(s: s, onTap: onOpenMemories),
                  ),
                  const SizedBox(height: 28),
                  _Title(
                    text: s.t('Sıradaki plan', 'Next plan'),
                    action: s.t('Takvim', 'Calendar'),
                    onTap: onOpenCalendar,
                  ),
                  const SizedBox(height: 12),
                  events.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return _EmptyPlanCard(s: s, onTap: onOpenCalendar);
                      }
                      final sorted = [...items]
                        ..sort((a, b) => a.date.compareTo(b.date));
                      return _EventCard(
                        event: sorted.first,
                        s: s,
                        onTap: onOpenCalendar,
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => _InlineError(
                      label: s.t(
                        'Etkinlikler yüklenemedi',
                        'Events could not load',
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _Title(text: s.t('Bugünün sorusu', 'Today’s question')),
                  const SizedBox(height: 12),
                  _QuestionCard(s: s),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.s,
    required this.unreadCount,
    required this.onNotifications,
  });
  final AppStrings s;
  final int unreadCount;
  final VoidCallback onNotifications;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Brand()),
      Semantics(
        label: s.t('Bildirimler', 'Notifications'),
        button: true,
        child: Badge(
          isLabelVisible: unreadCount > 0,
          label: Text('$unreadCount'),
          child: IconButton.filledTonal(
            onPressed: onNotifications,
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Semantics(
        label: s.t('Profil', 'Profile'),
        button: true,
        child: const CircleAvatar(
          radius: 23,
          backgroundColor: Color(0xFF7F2943),
          child: Icon(Icons.person_outline_rounded, color: Colors.white),
        ),
      ),
    ],
  );
}

class _StreakCard extends StatefulWidget {
  const _StreakCard({required this.status, required this.s});
  final StreakStatus status;
  final AppStrings s;

  @override
  State<_StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<_StreakCard> {
  PetKind kind = PetKind.bird;
  bool petChoiceLocked = false;

  @override
  void initState() {
    super.initState();
    _loadPet();
  }

  Future<void> _loadPet() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('selected_pet');
    if (!mounted) return;
    setState(() {
      petChoiceLocked = prefs.getBool('pet_choice_locked') ?? saved != null;
      if (saved != null) {
        kind = PetKind.values.firstWhere(
          (value) => value.key == saved,
          orElse: () => PetKind.bird,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pet = _petStage(widget.status.currentStreak, widget.s, kind);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openPet,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEEE7),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFF7D2C4)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD4C2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: .72, end: 1),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Text(
                    pet.emoji,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      pet.message,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 42,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: pet.progress),
                    duration: const Duration(milliseconds: 850),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => LinearProgressIndicator(
                      value: value,
                      minHeight: 7,
                      backgroundColor: Colors.white,
                      color: const Color(0xFF8F2949),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF8F2949)),
            ],
          ),
        ),
      ),
    );
  }

  ({String emoji, String title, String message, double progress}) _petStage(
    int streak,
    AppStrings s,
    PetKind kind,
  ) {
    final emoji = kind.stages[petStageIndex(streak)];
    final name = kind.label(s);
    if (streak <= 1) {
      return (
        emoji: emoji,
        title: s.t('$name geliyor', '$name is coming'),
        message: s.t(
          'Her ziyaret onu biraz büyütür.',
          'Every visit helps it grow.',
        ),
        progress: .18,
      );
    }
    if (streak <= 3) {
      return (
        emoji: emoji,
        title: s.t('$name uyandı', '$name woke up'),
        message: s.t(
          'Bugün onu sevginizle beslediniz.',
          'You fed it with love today.',
        ),
        progress: .42,
      );
    }
    if (streak <= 7) {
      return (
        emoji: emoji,
        title: s.t('$name büyüyor', '$name is growing'),
        message: s.t(
          'Yarın nasıl değişeceğine bakın.',
          'Come back to see how it changes.',
        ),
        progress: .68,
      );
    }
    if (streak <= 14) {
      return (
        emoji: emoji,
        title: s.t('$name güçleniyor', '$name is getting stronger'),
        message: s.t(
          'Bağınızla her gün güçleniyor.',
          'Your bond makes it stronger.',
        ),
        progress: .86,
      );
    }
    return (
      emoji: emoji,
      title: s.t('$name büyüdü', '$name has grown'),
      message: s.t('Birlikte büyümeye devam edin.', 'Keep growing together.'),
      progress: 1,
    );
  }

  Future<void> _openPet() async {
    final selected = await Navigator.of(context).push<PetKind>(
      MaterialPageRoute(
        builder: (_) => PetCompanionScreen(
          initialKind: kind,
          streak: widget.status.currentStreak,
          isLocked: petChoiceLocked,
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        kind = selected;
        petChoiceLocked = true;
      });
    }
  }
}

class _LoveSignalCard extends ConsumerStatefulWidget {
  const _LoveSignalCard();

  @override
  ConsumerState<_LoveSignalCard> createState() => _LoveSignalCardState();
}

class _LoveSignalCardState extends ConsumerState<_LoveSignalCard> {
  String? sending;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primaryContainer,
            Theme.of(context).colorScheme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('Ona küçük bir şey gönder', 'Send a little something'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            s.t(
              'Tek dokunuşla partnerinin gününe dokun.',
              'Brighten your partner’s day with one tap.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SignalButton(
                  icon: Icons.favorite_rounded,
                  label: s.t('Kalp', 'Heart'),
                  loading: sending == 'heart',
                  onTap: () => _send('heart'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SignalButton(
                  icon: Icons.auto_awesome_rounded,
                  label: s.t('Düşünüyorum', 'Thinking'),
                  loading: sending == 'thinking',
                  onTap: () => _send('thinking'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SignalButton(
                  icon: Icons.sentiment_satisfied_alt_rounded,
                  label: s.t('Özledim', 'Miss you'),
                  loading: sending == 'missing',
                  onTap: () => _send('missing'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _send(String kind) async {
    if (sending != null) return;
    final s = AppStrings.of(context);
    _showReaction(kind);
    setState(() => sending = kind);
    try {
      await ref.read(repositoryProvider).sendPartnerSignal(kind);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t('Partnerine gönderildi 💌', 'Sent to your partner 💌'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final tooFast = error.toString().contains('signal_too_fast');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tooFast
                ? s.t(
                    'Biraz bekleyip tekrar gönder.',
                    'Wait a moment and try again.',
                  )
                : s.t(
                    'Gönderilemedi. Tekrar dener misin?',
                    'Could not send it. Please try again.',
                  ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => sending = null);
    }
  }

  void _showReaction(String kind) {
    final emoji = switch (kind) {
      'thinking' => '✨',
      'missing' => '🥹',
      _ => '❤️',
    };
    late final OverlayEntry entry;
    entry = OverlayEntry(builder: (_) => _ReactionBurst(emoji: emoji));
    Overlay.of(context).insert(entry);
    Future<void>.delayed(const Duration(milliseconds: 1900), entry.remove);
  }
}

class _ReactionBurst extends StatelessWidget {
  const _ReactionBurst({required this.emoji});
  final String emoji;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1750),
        curve: Curves.easeOutBack,
        builder: (context, value, child) {
          final fade = (1 - ((value - .76) / .24)).clamp(0.0, 1.0);
          return Opacity(
            opacity: fade,
            child: Center(
              child: Transform.scale(
                scale: .25 + (value * 2.15),
                child: Container(
                  width: 82,
                  height: 82,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFE4EC).withValues(alpha: .90),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x558F2949),
                        blurRadius: 36,
                        spreadRadius: 9,
                      ),
                    ],
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 42)),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _SignalButton extends StatelessWidget {
  const _SignalButton({
    required this.icon,
    required this.label,
    required this.loading,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 13),
        child: Column(
          children: [
            loading
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showPartnerSignals(
  BuildContext context,
  WidgetRef ref,
  AppStrings s,
  List<PartnerSignal> signals,
) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('Sana gelenler', 'Sent to you'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            if (signals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    s.t(
                      'Henüz yeni bir bildirim yok.',
                      'No new notifications yet.',
                    ),
                  ),
                ),
              )
            else
              ...signals
                  .take(10)
                  .map(
                    (signal) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        child: Icon(_signalIcon(signal.kind)),
                      ),
                      title: Text(
                        '${signal.senderName} ${_signalText(s, signal.kind)}',
                      ),
                      subtitle: Text(
                        DateFormat.MMMd(
                          s.tr ? 'tr' : 'en',
                        ).add_Hm().format(signal.createdAt),
                      ),
                      trailing: signal.isRead
                          ? null
                          : const Icon(Icons.circle, size: 9),
                    ),
                  ),
          ],
        ),
      ),
    ),
  );
  await ref.read(repositoryProvider).markPartnerSignalsRead();
  ref.invalidate(partnerSignalsProvider);
}

IconData _signalIcon(String kind) {
  if (kind == 'thinking') return Icons.auto_awesome_rounded;
  if (kind == 'missing') return Icons.sentiment_satisfied_alt_rounded;
  return Icons.favorite_rounded;
}

String _signalText(AppStrings s, String kind) {
  if (kind == 'thinking') {
    return s.t('seni düşünüyor ✨', 'is thinking of you ✨');
  }
  if (kind == 'missing') return s.t('seni özledi 🥹', 'misses you 🥹');
  return s.t('sana kalp gönderdi ❤️', 'sent you a heart ❤️');
}

class _RelationshipHero extends StatelessWidget {
  const _RelationshipHero({required this.profile, required this.s});
  final CoupleProfile profile;
  final AppStrings s;
  @override
  Widget build(BuildContext context) {
    final days = DateTime.now().difference(profile.since).inDays;
    return Container(
      height: 224,
      padding: const EdgeInsets.all(26),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF9DB3), Color(0xFFD76985), Color(0xFF84334D)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD76985).withValues(alpha: .22),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -45,
            top: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .08),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -82,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .12),
                  width: 28,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${profile.userName}  +  ${profile.partnerName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      s.t('BİZ', 'US'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$days',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 58,
                      height: .9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Text(
                      s.t('gün\nbirlikte', 'days\ntogether'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .82),
                        fontSize: 14,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white70,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    DateFormat.yMMMMd(s.tr ? 'tr' : 'en').format(profile.since),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .82),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.text, this.action, this.onTap});
  final String text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.4,
          ),
        ),
      ),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
    ],
  );
}

class _MemoryImageButton extends StatelessWidget {
  const _MemoryImageButton({
    required this.s,
    this.onTap,
    this.count,
    this.favorite,
  });
  final AppStrings s;
  final VoidCallback? onTap;
  final int? count;
  final Memory? favorite;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: s.t('Anıları aç', 'Open memories'),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          height: 156,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            image: const DecorationImage(
              image: AssetImage('assets/images/memories_bosphorus.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xE6120D10),
                  Color(0x33120D10),
                  Color(0x00120D10),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .17),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          favorite?.title ?? s.t('Anılarımız', 'Our memories'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          favorite != null
                              ? s.t(
                                  'Favori anınız • ${favorite!.voteCount} oy',
                                  'Your favorite • ${favorite!.voteCount} votes',
                                )
                              : s.t(
                                  '${count ?? 0} özel an',
                                  '${count ?? 0} special moments',
                                ),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    backgroundColor: Colors.white,
                    foregroundColor: Color(0xFF5E1B31),
                    child: Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.s, this.onTap});
  final CoupleEvent event;
  final AppStrings s;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final days = event.date.difference(DateTime.now()).inDays + 1;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.calendar_today_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat.MMMMd(s.tr ? 'tr' : 'en').format(event.date),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$days ${s.t('gün', 'days')}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  const _EmptyPlanCard({required this.s, this.onTap});
  final AppStrings s;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.event_available_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('Henüz plan yok', 'No plans yet'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t(
                      'İlk ortak planınızı ekleyin.',
                      'Add your first shared plan.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    ),
  );
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.s});
  final AppStrings s;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const Spacer(),
              Text(
                '01 / 01',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.t(
              'Birlikte gerçekleştirmek istediğin küçük bir hayal ne?',
              'What small dream would you love for us to make real?',
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.t(
                    'Cevabın partnerin cevaplayana kadar gizli',
                    'Hidden until your partner answers',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
        ],
      ),
    ),
  );
}
