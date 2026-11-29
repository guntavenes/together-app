import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';
import '../../calendar/presentation/calendar_screen.dart';
import '../../memories/presentation/memories_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../questions/presentation/question_screen.dart';
import 'home_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var index = 0;
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pages = [
      HomeScreen(
        onOpenMemories: () => setState(() => index = 1),
        onOpenCalendar: () => setState(() => index = 2),
      ),
      const MemoriesScreen(),
      const CalendarScreen(),
      const QuestionScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        animationDuration: const Duration(milliseconds: 450),
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: s.t('Biz', 'Us'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.photo_library_outlined),
            selectedIcon: const Icon(Icons.photo_library),
            label: s.t('Anılar', 'Memories'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: s.t('Takvim', 'Calendar'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.forum_outlined),
            selectedIcon: const Icon(Icons.forum),
            label: s.t('Soru', 'Question'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: s.t('Profil', 'Profile'),
          ),
        ],
      ),
    );
  }
}
