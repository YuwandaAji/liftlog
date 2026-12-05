import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/bottom_navigation_bar.dart';
import '../../history/pages/history_page.dart';
import '../../profile/pages/profile_page.dart';
import 'home_page.dart';
import '../../exercises/pages/exercise_catalog_page.dart';
import '../../workout_plans/pages/workout_plan_page.dart';
import '../../../core/navigation.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _historyRefresh = 0;
  int _profileRefresh = 0;

  @override
  void initState() {
    super.initState();
    tabRequest.addListener(_onTabRequest);
  }

  @override
  void dispose() {
    tabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  void _onTabRequest() {
    final i = tabRequest.value;
    if (i == null) return;
    tabRequest.value = null;
    setState(() {
      if (i == 2 && _index != 2) _historyRefresh++;
      if (i == 3 && _index != 3) _profileRefresh++;
      _index = i;
    });
  }

  void _openPlan() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const WorkoutPlanPage()))
        .then((_) {
      // Jadwal bisa berubah: muat ulang Profil (kalender mengikuti jadwal).
      if (mounted) setState(() => _profileRefresh++);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        onFreeWorkout: () => setState(() => _index = 1),
        onOpenProfile: () => setState(() {
          _profileRefresh++;
          _index = 3;
        }),
      ),
      ExerciseCatalogPage(
        onOpenProfile: () => setState(() {
          _profileRefresh++;
          _index = 3;
        }),
      ),
      HistoryPage(
        refreshKey: _historyRefresh,
        onOpenProfile: () => setState(() {
          _profileRefresh++;
          _index = 3;
        }),
      ),
      ProfilePage(refreshKey: _profileRefresh, onOpenPlan: _openPlan),
    ];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() {
          // IndexedStack tidak membangun ulang halaman: naikkan penanda agar data dimuat ulang.
          if (i == 2 && _index != 2) _historyRefresh++;
          if (i == 3 && _index != 3) _profileRefresh++;
          _index = i;
        }),
      ),
    );
  }
}