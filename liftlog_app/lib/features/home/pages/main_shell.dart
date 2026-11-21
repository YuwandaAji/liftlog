import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/bottom_navigation_bar.dart';
import '../../auth/auth_provider.dart';
import '../../history/pages/history_page.dart';
import 'home_page.dart';
import '../../exercises/pages/exercise_catalog_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _historyRefresh = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        onFreeWorkout: () => setState(() => _index = 1),
        onOpenProfile: () => setState(() => _index = 3),
      ),
      ExerciseCatalogPage(onOpenProfile: () => setState(() => _index = 3)),
      HistoryPage(
        refreshKey: _historyRefresh,
        onOpenProfile: () => setState(() => _index = 3),
      ),
      const _ProfileStub(),
    ];

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() {
          // Buka tab Aktivitas: muat ulang riwayat (IndexedStack tidak membangun ulang halaman).
          if (i == 2 && _index != 2) _historyRefresh++;
          _index = i;
        }),
      ),
    );
  }
}

class _ProfileStub extends StatelessWidget {
  const _ProfileStub();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('PROFIL', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 36)),
              const SizedBox(height: 8),
              const Text('Segera hadir', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.read<AuthProvider>().logout(),
                child: const Text('KELUAR'),
              ),
            ],
          ),
        ),
      );
}