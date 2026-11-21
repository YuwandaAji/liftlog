import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../history_provider.dart';
import '../models/history_list.dart';
import '../session_history_repository.dart';
import '../widgets/history_list.dart';
import '../widgets/progress_chart.dart';
import 'session_detail_page.dart';

const _monthFull = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.onOpenProfile, this.refreshKey = 0});

  /// Pindah ke tab Profil.
  final VoidCallback onOpenProfile;

  final int refreshKey;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => HistoryProvider(SessionHistoryRepository(c.read<ApiClient>()))..load(),
        child: _HistoryView(onOpenProfile: onOpenProfile, refreshKey: refreshKey),
      );
}

class _HistoryView extends StatefulWidget {
  const _HistoryView({required this.onOpenProfile, required this.refreshKey});
  final VoidCallback onOpenProfile;
  final int refreshKey;

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  int _tab = 0;

    @override
  void didUpdateWidget(covariant _HistoryView old) {
    super.didUpdateWidget(old);
    if (old.refreshKey != widget.refreshKey) {
      context.read<HistoryProvider>().load();
    }
  }

  Future<void> _openSession(int id) async {
    final changed = await SessionDetailPage.open(context, id);
    if (changed == true && mounted) context.read<HistoryProvider>().load();
  }

  Future<void> _open(HistorySession s) => _openSession(s.id);

  @override
  Widget build(BuildContext context) {
    final p = context.watch<HistoryProvider>();
    final list = p.list;

    final Widget body;
    if (p.loading && list == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.lime));
    } else if (list == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p.error ?? 'Gagal memuat riwayat.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => p.load(), child: const Text('COBA LAGI')),
            ],
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        color: AppColors.lime,
        backgroundColor: AppColors.surfaceHigh,
        onRefresh: () => p.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                Text('LIFTLOG', style: AppText.head(context, 32, color: AppColors.lime)),
                const Spacer(),
                GestureDetector(
                  onTap: widget.onOpenProfile,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.person_outline, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('RIWAYAT LATIHAN', style: AppText.head(context, 34)),
            const SizedBox(height: 14),
            _MonthCard(month: list.month),
            const SizedBox(height: 14),
            _Tabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
            const SizedBox(height: 16),
            if (_tab == 0)
              HistoryListView(sessions: list.sessions, onOpen: _open)
            else
              ProgressCharts(charts: p.charts, onOpenSession: _openSession),
          ],
        ),
      );
    }

    return SafeArea(bottom: false, child: body);
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.month});
  final MonthSummary month;

  @override
  Widget build(BuildContext context) {
    final score = month.formScore;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    'RINGKASAN ${_monthFull[month.month - 1].toUpperCase()} ${month.year}',
                    style: AppText.label(context)),
              ),
              const Icon(Icons.calendar_today_outlined,
                  size: 16, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(value: '${month.sessions}', label: 'TOTAL SESI'),
              _Stat(value: '${month.validReps}', label: 'REP VALID'),
              _Stat(
                value: score == null ? '–' : '${(score * 100).round()}%',
                label: 'RATA-RATA FORM',
                accent: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.accent = false});
  final String value;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: AppText.head(context, 30, color: accent ? AppColors.lime : Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: AppText.label(context)),
          ],
        ),
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i, String label) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: index == i ? AppColors.lime : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Center(
                child: Text(label,
                    style: AppText.head(context, 15,
                        color: index == i ? Colors.white : AppColors.textSecondary)),
              ),
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [tab(0, 'DAFTAR'), tab(1, 'GRAFIK')]),
    );
  }
}