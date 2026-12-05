import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../workout_session/models/workout_session.dart';
import '../../workout_session/models/workout_set.dart';
import '../session_history_repository.dart';
import '../widgets/history_list.dart' show shortDate;

String _num(double v) =>
    v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

class _Group {
  _Group(this.exerciseId, this.name, this.sets, this.summary);
  final int exerciseId;
  final String name;
  final List<WorkoutSet> sets;
  final ExerciseSummary? summary;

  bool get isDumbbell => (summary?.isDumbbell ?? false) || sets.any((s) => s.weightKg != null);
  bool get isDuration => summary?.isDuration ?? false;
  int get validReps => sets.fold(0, (a, s) => a + s.validReps);
  int get totalReps => sets.fold(0, (a, s) => a + s.totalReps);
  double? get formScore => totalReps > 0 ? validReps / totalReps : null;
}

class SessionDetailPage extends StatefulWidget {
  const SessionDetailPage({super.key, required this.sessionId});
  final int sessionId;

  /// Mengembalikan true bila sesi diubah atau dihapus (riwayat perlu dimuat ulang).
  static Future<bool?> open(BuildContext context, int id) => Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => SessionDetailPage(sessionId: id)));

  @override
  State<SessionDetailPage> createState() => _SessionDetailPageState();
}

class _SessionDetailPageState extends State<SessionDetailPage> {
  late final SessionHistoryRepository _repo;
  final _notes = TextEditingController();

  WorkoutSession? _session;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  String _notesInitial = '';
  final Map<int, double> _weights = {};
  final Map<int, double> _weightsInitial = {};

  @override
  void initState() {
    super.initState();
    _repo = SessionHistoryRepository(context.read<ApiClient>());
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await _repo.detail(widget.sessionId);
      _notesInitial = s.notes ?? '';
      _notes.text = _notesInitial;
      _weights.clear();
      _weightsInitial.clear();
      for (final g in _groups(s)) {
        if (g.isDumbbell) {
          final w = g.sets.first.weightKg ?? 0;
          _weights[g.exerciseId] = w;
          _weightsInitial[g.exerciseId] = w;
        }
      }
      _session = s;
    } catch (e) {
      _error = e is ApiException ? e.message : 'Gagal memuat detail sesi.';
    }
    if (mounted) setState(() => _loading = false);
  }

  List<_Group> _groups(WorkoutSession s) {
    final order = <int>[];
    final map = <int, List<WorkoutSet>>{};
    for (final st in s.sets) {
      map.putIfAbsent(st.exerciseId, () {
        order.add(st.exerciseId);
        return [];
      }).add(st);
    }
    return [
      for (final id in order)
        _Group(
          id,
          map[id]!.first.exerciseName,
          map[id]!..sort((a, b) => a.setNumber.compareTo(b.setNumber)),
          s.summary?.exercises.where((e) => e.exerciseId == id).firstOrNull,
        ),
    ];
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    final s = _session;
    if (s == null || _busy) return;
    setState(() => _busy = true);
    try {
      final notes = _notes.text.trim();
      if (notes != _notesInitial.trim()) {
        await _repo.saveNotes(s.id, notes.isEmpty ? null : notes);
      }
      for (final g in _groups(s)) {
        if (!g.isDumbbell) continue;
        final w = _weights[g.exerciseId];
        if (w == null || w == _weightsInitial[g.exerciseId]) continue;
        for (final set in g.sets) {
          await _repo.setWeight(set.id, w);
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        _snack(e is ApiException ? e.message : 'Gagal menyimpan perubahan.');
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete() async {
    final s = _session;
    if (s == null || _busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('HAPUS SESI?', style: AppText.head(ctx, 22)),
        content: Text('Sesi dan semua set di dalamnya dihapus permanen.',
            style: AppText.body(ctx, 14, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await _repo.delete(s.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        _snack(e is ApiException ? e.message : 'Gagal menghapus sesi.');
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        title: Text('DETAIL SESI', style: AppText.head(context, 18)),
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.lime));
    final s = _session;
    if (s == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Sesi tidak ditemukan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 16),
              AppButton(label: 'COBA LAGI', onPressed: _load),
            ],
          ),
        ),
      );
    }

    final sum = s.summary;
    final groups = _groups(s);
    final minutes = ((sum?.durationSeconds ?? 0) / 60).round();
    final plan = s.planName;
    final subtitle = [
      plan == null
          ? 'Latihan bebas'
          : (sum?.dayNumber != null ? '$plan — Hari ${sum!.dayNumber}' : plan),
      '$minutes Menit',
    ].join(' · ');
    final score = sum?.formScore;
    final dumbbells = groups.where((g) => g.isDumbbell).toList();
    final tiles = <Widget>[
      _Tile(
        label: 'VOLUME',
        value: (sum?.volumeKg ?? 0) > 0 ? _num(sum!.volumeKg) : '–',
        unit: 'KG',
      ),
      _Tile(
        label: 'SKOR FORM',
        value: score == null ? '–' : '${(score * 100).round()}%',
        accent: true,
      ),
      _Tile(
        label: 'ISTIRAHAT',
        value: sum?.avgRestSeconds == null ? '–' : '${sum!.avgRestSeconds}',
        unit: 'DETIK',
      ),
      _Tile(label: 'TOTAL REP', value: '${sum?.validReps ?? 0}', unit: 'VALID'),
      _Tile(label: 'STATUS', value: s.endedAt == null ? 'BERJALAN' : 'SELESAI'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text(shortDate(s.startedAt), style: AppText.head(context, 40)),
        const SizedBox(height: 4),
        Text(subtitle, style: AppText.body(context, 13.5, color: AppColors.textSecondary)),
        const SizedBox(height: 18),
        Text('RINGKASAN TELEMETRI', style: AppText.label(context)),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tiles.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => SizedBox(width: 120, child: tiles[i]),
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < groups.length; i++)
          _ExerciseBlock(key: ValueKey(groups[i].exerciseId), group: groups[i], startExpanded: i == 0),
        if (dumbbells.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final g in dumbbells) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text('KOREKSI BEBAN · ${g.name.toUpperCase()}',
                            style: AppText.label(context)),
                      ),
                      Text('SET 1-${g.sets.length}',
                          style: AppText.label(context, color: AppColors.lime)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Stepper(
                    value: _weights[g.exerciseId] ?? 0,
                    onChanged: (v) => setState(() => _weights[g.exerciseId] = v),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('CATATAN SESI', style: AppText.label(context)),
        const SizedBox(height: 8),
        TextField(
          controller: _notes,
          maxLines: 4,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'Tambah catatan untuk sesi ini (opsional)...',
          ),
        ),
        if (sum?.targetPercent != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined, color: AppColors.lime),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${sum!.targetPercent}% SESUAI RENCANA',
                          style: AppText.head(context, 18, color: AppColors.lime)),
                      const SizedBox(height: 2),
                      Text('Rep valid dibanding target rencana hari itu.',
                          style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        AppButton(label: 'SIMPAN PERUBAHAN', loading: _busy, onPressed: _save),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: _busy ? null : _delete,
          icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
          label: const Text('Hapus Sesi', style: TextStyle(color: AppColors.danger)),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, style: AppText.body(context, 12, weight: FontWeight.w600)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, this.unit = ' ', this.accent = false});
  final String label;
  final String value;
  final String unit;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label(context)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: AppText.head(context, 26, color: accent ? AppColors.lime : Colors.white)),
            ),
            Text(unit, style: AppText.label(context)),
          ],
        ),
      );
}

class _ExerciseBlock extends StatefulWidget {
  const _ExerciseBlock({super.key, required this.group, required this.startExpanded});
  final _Group group;
  final bool startExpanded;

  @override
  State<_ExerciseBlock> createState() => _ExerciseBlockState();
}

class _ExerciseBlockState extends State<_ExerciseBlock> {
  late bool _open = widget.startExpanded;

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final score = g.formScore;
    final pct = score == null ? '–' : '${(score * 100).round()}%';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(g.name.toUpperCase(),
                          style: AppText.head(context, 22),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(g.isDumbbell ? 'DUMBBELL' : 'BEBAN TUBUH',
                            style: AppText.label(context, color: AppColors.lime)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_open ? '${g.sets.length} SET' : 'DETAIL',
                          style: AppText.label(context, color: AppColors.lime)),
                      Icon(_open ? Icons.expand_less : Icons.expand_more,
                          size: 18, color: AppColors.lime),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!_open) ...[
            const SizedBox(height: 6),
            Text(
              g.isDuration
                  ? '${g.sets.length} Set · ${g.sets.fold<int>(0, (a, s) => a + (s.durationSeconds ?? 0))} detik total'
                  : '${g.sets.length} Set · ${g.validReps} rep total · rata-rata skor $pct',
              style: AppText.body(context, 12.5, color: AppColors.textSecondary),
            ),
          ] else ...[
            const SizedBox(height: 10),
            for (final s in g.sets)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_box, color: AppColors.lime, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SET ${s.setNumber}',
                              style: AppText.body(context, 13.5, weight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            [
                              g.isDuration
                                  ? '${s.durationSeconds ?? 0} detik'
                                  : '${s.validReps} rep · skor ${s.formScore == null ? '–' : '${(s.formScore! * 100).round()}%'}',
                              if (s.actualRestSeconds != null)
                                'istirahat ${s.actualRestSeconds} dtk',
                            ].join(' · '),
                            style: AppText.body(context, 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (s.weightKg != null)
                      Text('${_num(s.weightKg!)} KG', style: AppText.head(context, 17)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white),
          ),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        btn(Icons.remove, () => onChanged((value - 1).clamp(0, 500).toDouble())),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_num(value), style: AppText.head(context, 44)),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('KG', style: AppText.label(context)),
            ),
          ],
        ),
        btn(Icons.add, () => onChanged((value + 1).clamp(0, 500).toDouble())),
      ],
    );
  }
}