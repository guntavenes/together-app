import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';

enum PetKind { bird, cat, rabbit }

extension PetKindView on PetKind {
  String get key => name;

  String get assetPath => 'assets/images/pets/$name.png';

  List<String> get stages => switch (this) {
    PetKind.bird => const ['🥚', '🐣', '🐥', '🐤', '🐦'],
    PetKind.cat => const ['🧶', '🐾', '🐱', '😺', '🐈'],
    PetKind.rabbit => const ['🥕', '🐾', '🐰', '🐇', '🐇'],
  };

  String label(AppStrings s) => switch (this) {
    PetKind.bird => s.t('Sevgi kuşu', 'Lovebird'),
    PetKind.cat => s.t('Minik kedi', 'Little cat'),
    PetKind.rabbit => s.t('Tatlı tavşan', 'Sweet rabbit'),
  };
}

int petStageIndex(int streak) {
  if (streak <= 1) return 0;
  if (streak <= 3) return 1;
  if (streak <= 7) return 2;
  if (streak <= 14) return 3;
  return 4;
}

class PetCompanionScreen extends StatefulWidget {
  const PetCompanionScreen({
    super.key,
    required this.initialKind,
    required this.streak,
    required this.isLocked,
  });

  final PetKind initialKind;
  final int streak;
  final bool isLocked;

  @override
  State<PetCompanionScreen> createState() => _PetCompanionScreenState();
}

class _PetCompanionScreenState extends State<PetCompanionScreen>
    with SingleTickerProviderStateMixin {
  late PetKind selected = widget.initialKind;
  late final AnimationController idleController;
  bool loved = false;
  double rotationY = 0;

  @override
  void initState() {
    super.initState();
    idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Minik Dostum', 'My Little Friend'))),
      body: SafeArea(child: widget.isLocked ? _playground(s) : _selection(s)),
    );
  }

  Widget _playground(AppStrings s) {
    final stage = petStageIndex(widget.streak);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFE1EA), Color(0xFFFFF5EA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(36),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 28,
                    child: Text(
                      loved
                          ? s.t('Seni çok seviyor! 💞', 'It loves you! 💞')
                          : s.t(
                              'Sevmek için dostuna dokun',
                              'Tap your friend to pet it',
                            ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7C2944),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 88,
                    child: AnimatedOpacity(
                      opacity: loved ? 1 : 0,
                      duration: const Duration(milliseconds: 380),
                      child: AnimatedScale(
                        scale: loved ? 1 : .4,
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .72),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x558F2949),
                                blurRadius: 28,
                                spreadRadius: 7,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            color: Color(0xFFB52F59),
                            size: 34,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _lovePet,
                    onHorizontalDragUpdate: (details) {
                      setState(() => rotationY += details.delta.dx * .018);
                    },
                    child: AnimatedBuilder(
                      animation: idleController,
                      builder: (context, child) {
                        final breath =
                            1 + math.sin(idleController.value * math.pi) * .018;
                        final stageScale = .64 + (stage * .09);
                        return Transform.translate(
                          offset: Offset(0, loved ? -18 : 0),
                          child: AnimatedScale(
                            scale: (loved ? 1.08 : 1) * breath * stageScale,
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutBack,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, .0012)
                                ..rotateY(rotationY)
                                ..rotateZ(loved ? -.045 : 0),
                              child: Image.asset(
                                selected.assetPath,
                                height: 430,
                                width: 290,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    bottom: 30,
                    left: 22,
                    right: 22,
                    child: Column(
                      children: [
                        Text(
                          selected.label(s),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.t(
                            'Birlikte büyümeye devam ediyor',
                            'Still growing together',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.t(
              '360° döndürmek için sürükle • Sevmek için dokun',
              'Drag to rotate 360° • Tap to show love',
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _selection(AppStrings s) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          s.t('Dostunu dikkatle seç 💞', 'Choose your friend with care 💞'),
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 7),
        Text(
          s.t(
            'Bu dost sizinle büyüyecek ve daha sonra değiştirilemeyecek.',
            'This friend will grow with you and cannot be changed later.',
          ),
        ),
        const SizedBox(height: 20),
        ...PetKind.values.map(
          (kind) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: kind == selected
                  ? const Color(0xFFFFE4EC)
                  : Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: () => setState(() => selected = kind),
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Image.asset(
                        kind.assetPath,
                        width: 58,
                        height: 72,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          kind.label(s),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      if (kind == selected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF8F2949),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _choosePet,
          icon: const Icon(Icons.favorite_rounded),
          label: Text(s.t('Bu dostla büyü', 'Grow with this friend')),
        ),
      ],
    );
  }

  Future<void> _choosePet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_pet', selected.key);
    await prefs.setBool('pet_choice_locked', true);
    if (mounted) Navigator.pop(context, selected);
  }

  void _lovePet() {
    setState(() => loved = true);
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => loved = false);
    });
  }
}
