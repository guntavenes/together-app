import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/media/time_capsule_service.dart';
import '../../shared/application/providers.dart';

class TimeCapsuleCard extends ConsumerStatefulWidget {
  const TimeCapsuleCard({super.key});
  @override
  ConsumerState<TimeCapsuleCard> createState() => _TimeCapsuleCardState();
}

class _TimeCapsuleCardState extends ConsumerState<TimeCapsuleCard> {
  bool generating = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2A141B),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7F2943).withValues(alpha: .18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFFFF9DB3),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9DB3).withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  s.t('9:16 VİDEO', '9:16 VIDEO'),
                  style: const TextStyle(
                    color: Color(0xFFFFB4C4),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.t('Zaman kapsülünüz', 'Your time capsule'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            s.t(
              'Gittiğiniz yerleri ve küçük notları paylaşılabilir bir hikâyeye dönüştürün.',
              'Turn your places and little notes into a shareable story.',
            ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: .68),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFD2DC),
              foregroundColor: const Color(0xFF50192A),
            ),
            onPressed: generating ? null : _choosePeriod,
            icon: generating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.movie_creation_outlined),
            label: Text(
              generating
                  ? s.t('Video hazırlanıyor…', 'Creating video…')
                  : s.t('Kapsül oluştur', 'Create capsule'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _choosePeriod() async {
    final s = AppStrings.of(context);
    final period = await showModalBottomSheet<CapsulePeriod>(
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
                s.t('Hangi dönemi anlatalım?', 'Which story should we tell?'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _PeriodTile(
                icon: Icons.calendar_view_week_rounded,
                title: s.t('Geçen hafta', 'Last week'),
                subtitle: s.t(
                  'Son 7 gündeki anılar',
                  'Memories from the last 7 days',
                ),
                period: CapsulePeriod.weekly,
              ),
              _PeriodTile(
                icon: Icons.calendar_month_rounded,
                title: s.t('Geçen ay', 'Last month'),
                subtitle: s.t(
                  'Son bir ayın hikâyesi',
                  'Your story from the last month',
                ),
                period: CapsulePeriod.monthly,
              ),
              _PeriodTile(
                icon: Icons.auto_awesome_rounded,
                title: s.t('Geçen yıl', 'Last year'),
                subtitle: s.t('Bir yıllık birlikte özeti', 'A year together'),
                period: CapsulePeriod.yearly,
              ),
            ],
          ),
        ),
      ),
    );
    if (period != null && mounted) await _generate(period);
  }

  Future<void> _generate(CapsulePeriod period) async {
    final s = AppStrings.of(context);
    setState(() => generating = true);
    try {
      final memories = await ref.read(memoriesProvider.future);
      final profile = await ref.read(profileProvider.future);
      final service = TimeCapsuleService();
      final video = await service.createVideo(
        period: period,
        memories: memories,
        coupleNames: '${profile.userName} + ${profile.partnerName}',
      );
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? const Rect.fromLTWH(0, 0, 1, 1)
          : box.localToGlobal(Offset.zero) & box.size;
      await service.shareVideo(video, origin);
    } catch (error) {
      if (!mounted) return;
      final empty = error.toString().contains('capsule_is_empty');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            empty
                ? s.t(
                    'Bu dönem için henüz anı yok. Önce haritaya bir yer ekleyin.',
                    'There are no memories for this period yet. Add a place first.',
                  )
                : s.t(
                    'Video hazırlanamadı. Tekrar dener misin?',
                    'The video could not be created. Please try again.',
                  ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }
}

class _PeriodTile extends StatelessWidget {
  const _PeriodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.period,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final CapsulePeriod period;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: CircleAvatar(child: Icon(icon)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
    onTap: () => Navigator.pop(context, period),
  );
}
