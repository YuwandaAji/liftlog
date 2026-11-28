import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../exercises/models/exercise.dart';
import '../models/plan_detail.dart';
import '../models/plan_item.dart';
import '../models/program_template.dart' show ProgramTemplate;
import '../plan_edit_provider.dart';
import '../widgets/plan_day_tab.dart';
import '../widgets/plan_exercise_card.dart';
import '../workout_plan_repository.dart';
import 'edit_plan_item_page.dart';
import '../widgets/plan_item_form.dart';
import 'program_recommendation_page.dart';

const _dow = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];
const _dayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

class WorkoutPlanPage extends StatelessWidget {
  const WorkoutPlanPage({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => PlanEditProvider(WorkoutPlanRepository(c.read<ApiClient>()))..load(),
        child: const _PlanView(),
      );
}

class _PlanView extends StatelessWidget {
  const _PlanView();

  void _snack(BuildContext c, String t) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _changeProgram(BuildContext context, PlanEditProvider p) async {
    final weekdays = p.plan?.weekdays ?? const <int>[];
    if (weekdays.length < 2) {
      _snack(context, 'Atur hari latihan lebih dulu.');
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('GANTI PROGRAM?', style: AppText.head(ctx, 22)),
        content: Text(
          'Rencana saat ini, termasuk urutan, set, beban, dan istirahat yang sudah kamu ubah, '
          'akan diganti dengan program baru. Riwayat sesi tetap tersimpan.',
          style: AppText.body(ctx, 14, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Lanjut')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProgramRecommendationPage(weekdays: weekdays)),
    );
    // Bila program diterapkan, halaman ini sudah ditutup oleh alur onboarding (popUntil).
    if (context.mounted) p.load();
  }

  static const _sheetShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)));

  Future<void> _editDays(BuildContext context, PlanEditProvider p) async {
    final plan = p.plan;
    if (plan == null) return;
    final picked = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: _sheetShape,
      builder: (_) => _WeekdaySheet(initial: plan.weekdays, count: plan.daysPerWeek),
    );
    if (picked == null || !context.mounted) return;
    final err = await p.saveSchedule(picked);
    if (err != null && context.mounted) _snack(context, err);
  }

  Future<void> _addExercise(BuildContext context, PlanEditProvider p) async {
    final plan = p.plan;
    if (plan == null) return;
    final existing = plan.itemsOfDay(p.selectedDay).map((i) => i.exerciseId).toSet();
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: _sheetShape,
      builder: (_) => _ExercisePicker(provider: p, exclude: existing),
    );
    if (picked == null || !context.mounted) return;

    final err = await p.addItem(picked.id);
    if (!context.mounted) return;
    if (err != null) {
      _snack(context, err);
      return;
    }
    final items = p.plan?.itemsOfDay(p.selectedDay) ?? const <PlanItem>[];
    if (items.isNotEmpty) await EditPlanItemPage.open(context, items.last, p);
  }
  
  Future<void> _editRestAfter(BuildContext context, PlanEditProvider p, PlanItem item) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: _sheetShape,
      builder: (_) => _RestAfterSheet(initial: item.effectiveRestAfter),
    );
    if (picked == null || !context.mounted) return;
    final err = await p.updateItem(item.id, restAfterSeconds: picked);
    if (err != null && context.mounted) _snack(context, err);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlanEditProvider>();
    final plan = p.plan;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        title: Text('RENCANA LATIHAN', style: AppText.head(context, 18)),
        actions: [
          TextButton(
            onPressed: () => _changeProgram(context, p),
            child: Text('GANTI', style: AppText.label(context, color: AppColors.lime)),
          ),
        ],
      ),
      bottomNavigationBar: plan == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: AppButton(
                  label: '+ TAMBAH GERAKAN',
                  onPressed: p.busy ? null : () => _addExercise(context, p),
                ),
              ),
            ),
      body: SafeArea(child: _body(context, p)),
    );
  }

  Widget _body(BuildContext context, PlanEditProvider p) {
    if (p.loading && p.plan == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.lime));
    }

    if (p.error != null && p.plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p.error!,
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: p.load, child: const Text('COBA LAGI')),
            ],
          ),
        ),
      );
    }

    final plan = p.plan;
    if (plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Belum ada rencana latihan.',
                  style: AppText.body(context, 15, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              AppButton(label: 'BUAT RENCANA', onPressed: () => _changeProgram(context, p))
            ],
          ),
        ),
      );
    }

    final day = p.selectedDay;
    final items = p.itemsOfDay(day);
    final minutes = ProgramTemplate.minutesForSets(items.fold(0, (s, i) => s + i.targetSets));
    final wd = plan.weekdayOf(day);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (p.busy) const LinearProgressIndicator(color: AppColors.lime, minHeight: 2),
        const SizedBox(height: 8),
        Text(plan.name.toUpperCase(), style: AppText.head(context, 36)),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text('${plan.daysPerWeek} sesi per minggu',
                style: AppText.body(context, 13, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var d = 1; d <= 7; d++) ...[
              Expanded(child: _WeekdayChip(label: _dow[d - 1], on: plan.weekdays.contains(d))),
              if (d < 7) const SizedBox(width: 4),
            ],
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: p.busy ? null : () => _editDays(context, p),
            icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.lime),
            label: Text('UBAH HARI', style: AppText.label(context, color: AppColors.lime)),
          ),
        ),
        PlanDayTabs(days: plan.dayCount, selected: day, onSelect: p.selectDay),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer_outlined, color: AppColors.lime, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${planDayTitle(items)} · TARGET ~$minutes MENIT',
                        style: AppText.head(context, 15)),
                    const SizedBox(height: 2),
                    Text('${items.length} GERAKAN', style: AppText.label(context)),
                  ],
                ),
              ),
              if (wd != null) ...[
                const SizedBox(width: 12),
                Text(_dayNames[wd - 1].toUpperCase(),
                    style: AppText.label(context, color: AppColors.lime)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('Belum ada gerakan di hari ini.',
                  style: AppText.body(context, 14, color: AppColors.textSecondary)),
            ),
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: items.length,
          onReorder: (oldIndex, newIndex) async {
            final err = await p.reorderDay(day, oldIndex, newIndex);
            if (err != null && context.mounted) _snack(context, err);
          },
          itemBuilder: (context, i) {
            final item = items[i];
            final last = i == items.length - 1;
            return Column(
              key: ValueKey(item.id),
              children: [
                PlanExerciseCard(
                  index: i + 1,
                  item: item,
                  dragIndex: i,
                  bottomGap: last ? 10 : 0,
                  onEdit: () => EditPlanItemPage.open(context, item, p),
                ),
                if (!last)
                  PlanRestConnector(
                    seconds: item.effectiveRestAfter,
                    onTap: () => _editRestAfter(context, p, item),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: () => _changeProgram(context, p),
            icon: const Icon(Icons.refresh, size: 18, color: AppColors.lime),
            label: Text('BUAT ULANG REKOMENDASI',
                style: AppText.label(context, color: AppColors.lime)),
          ),
        ),
        Center(
          child: Text('Pilih program lain sesuai profil, atau sesuaikan urutan dan beban sendiri.',
              textAlign: TextAlign.center,
              style: AppText.body(context, 12, color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}

class _WeekdayChip extends StatelessWidget {
  const _WeekdayChip({required this.label, required this.on});
  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: on ? AppColors.lime : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(label,
              style: AppText.label(context, color: on ? Colors.black : AppColors.textSecondary)),
        ),
      );
}

class _WeekdaySheet extends StatefulWidget {
  const _WeekdaySheet({required this.initial, required this.count});
  final List<int> initial;
  final int count;

  @override
  State<_WeekdaySheet> createState() => _WeekdaySheetState();
}

class _WeekdaySheetState extends State<_WeekdaySheet> {
  late final Set<int> _sel = widget.initial.toSet();

  @override
  Widget build(BuildContext context) {
    final ok = _sel.length == widget.count;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('UBAH HARI LATIHAN', style: AppText.head(context, 22)),
            const SizedBox(height: 4),
            Text('Pilih tepat ${widget.count} hari. Hari 1 adalah hari pertama dalam seminggu yang dipilih.',
                style: AppText.body(context, 12.5, color: AppColors.textSecondary, height: 1.4)),
            const SizedBox(height: 14),
            Row(
              children: [
                for (var d = 1; d <= 7; d++) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        if (!_sel.remove(d)) _sel.add(d);
                      }),
                      child: _WeekdayChip(label: _dow[d - 1], on: _sel.contains(d)),
                    ),
                  ),
                  if (d < 7) const SizedBox(width: 4),
                ],
              ],
            ),
            const SizedBox(height: 14),
            AppButton(
              label: ok ? 'SIMPAN HARI' : 'PILIH ${widget.count} HARI (${_sel.length}/${widget.count})',
              onPressed: ok ? () => Navigator.pop(context, (_sel.toList()..sort())) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.provider, required this.exclude});
  final PlanEditProvider provider;
  final Set<int> exclude;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  late final Future<List<Exercise>> _future = widget.provider.loadExercises();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TAMBAH GERAKAN', style: AppText.head(context, 22)),
                const SizedBox(height: 4),
                Text('Gerakan yang sudah ada di hari ini tidak ditampilkan.',
                    style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Expanded(
                  child: FutureBuilder<List<Exercise>>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(
                            child: CircularProgressIndicator(color: AppColors.lime));
                      }
                      if (snap.hasError) {
                        return Center(
                          child: Text('Gagal memuat daftar gerakan.',
                              style: AppText.body(context, 14, color: AppColors.danger)),
                        );
                      }
                      final list =
                          snap.data!.where((e) => !widget.exclude.contains(e.id)).toList();
                      if (list.isEmpty) {
                        return Center(
                          child: Text('Semua gerakan sudah ada di hari ini.',
                              style: AppText.body(context, 14, color: AppColors.textSecondary)),
                        );
                      }
                      return ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, i) {
                          final e = list[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(e.name.toUpperCase(), style: AppText.head(context, 18)),
                            subtitle: Text('${e.typeLabel} · ${e.kindLabel} · Kamera ${e.cameraLabel}',
                                style: AppText.body(context, 12, color: AppColors.textSecondary)),
                            trailing: const Icon(Icons.add_circle_outline, color: AppColors.lime),
                            onTap: () => Navigator.pop(context, e),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _RestAfterSheet extends StatefulWidget {
  const _RestAfterSheet({required this.initial});
  final int initial;

  @override
  State<_RestAfterSheet> createState() => _RestAfterSheetState();
}

class _RestAfterSheetState extends State<_RestAfterSheet> {
  late int _value = widget.initial;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ISTIRAHAT ANTAR GERAKAN', style: AppText.head(context, 22)),
              const SizedBox(height: 4),
              Text('Jeda setelah set terakhir gerakan ini, sebelum gerakan berikutnya.',
                  style: AppText.body(context, 12.5, color: AppColors.textSecondary, height: 1.4)),
              const SizedBox(height: 14),
              RestSlider(
                caption: 'SETELAH GERAKAN INI',
                title: 'JEDA KE GERAKAN BERIKUTNYA',
                seconds: _value,
                onChanged: (v) => setState(() => _value = v),
              ),
              const SizedBox(height: 14),
              AppButton(label: 'SIMPAN', onPressed: () => Navigator.pop(context, _value)),
            ],
          ),
        ),
      );
}