import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.onOpenMemories, this.onOpenCalendar});
  final VoidCallback? onOpenMemories;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final profile = ref.watch(profileProvider);
    final events = ref.watch(eventsProvider);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(eventsProvider);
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
                  _Header(s: s),
                  const SizedBox(height: 22),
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
                  const SizedBox(height: 28),
                  _Title(
                    text: s.t('Birlikte', 'Together'),
                    action: s.t('Tümünü gör', 'See all'),
                    onTap: onOpenMemories,
                  ),
                  const SizedBox(height: 12),
                  _MemoryImageButton(s: s, onTap: onOpenMemories),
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
  const _Header({required this.s});
  final AppStrings s;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Brand()),
      Semantics(
        label: s.t('Bildirimler', 'Notifications'),
        button: true,
        child: IconButton.filledTonal(
          onPressed: () {},
          icon: const Icon(Icons.notifications_none_rounded),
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
  const _MemoryImageButton({required this.s, this.onTap});
  final AppStrings s;
  final VoidCallback? onTap;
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
                          s.t('Anılarımız', 'Our memories'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          s.t('2 özel an', '2 special moments'),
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
