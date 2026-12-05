import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../models/progression_suggestion.dart';
import '../progression_provider.dart';
import '../workout_plan_repository.dart';

String _n(double v) =>
    v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

/// Kartu "Saran progresi" di Ringkasan sesi. Tersembunyi bila sesi tanpa rencana,
/// tanpa data, atau gagal dimuat. Hanya saran: rencana berubah setelah TERAPKAN.
class ProgressionCard extends StatefulWidget {
  const ProgressionCard({super.key, required this.planId, required this.exerciseIds, this.dayNumber});

  final int? planId;
  final Set<int> exerciseIds;
  final int? dayNumber;

  @override
  State<ProgressionCard> createState() => _ProgressionCardState();
}

class _ProgressionCardState extends State<ProgressionCard> {
  ProgressionProvider? _p;

  @override
  void initState() {
    super.initState();
    final id = widget.planId;
    if (id != null) {
      _p = ProgressionProvider(
        WorkoutPlanRepository(context.read<ApiClient>()),
        planId: id,
        exerciseIds: widget.exerciseIds,
        dayNumber: widget.dayNumber,
      )..load();
    }
  }

  @override
  void dispose() {
    _p?.dispose();
    super.dispose();
  }

  Future<void> _apply(ProgressionSuggestion s) async {
    final err = await _p!.apply(s);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'Rencana diperbarui.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        if (p.loading) return const SizedBox.shrink();
        if (p.error != null) return _Note('Saran progresi gagal dimuat: ${p.error}');
        if (p.items.isEmpty) return _Note('Belum ada saran untuk gerakan di sesi ini.');
        return Container(
          margin: const EdgeInsets.only(top: 22),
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
                  const Icon(Icons.trending_up, color: AppColors.lime, size: 22),
                  const SizedBox(width: 8),
                  Text('SARAN PROGRESI', style: AppText.label(context, color: AppColors.lime)),
                ],
              ),
              const SizedBox(height: 4),
              Text('Hanya saran. Rencana tidak berubah sebelum diterapkan.',
                  style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
              for (final s in p.items) ...[
                const Divider(height: 24, color: AppColors.border),
                _SuggestionRow(
                  suggestion: s,
                  applied: p.applied.contains(s.planItemId),
                  busy: p.applying.contains(s.planItemId),
                  onApply: () => _apply(s),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.applied,
    required this.busy,
    required this.onApply,
  });

  final ProgressionSuggestion suggestion;
  final bool applied;
  final bool busy;
  final VoidCallback onApply;

  String? get _change {
    final to = suggestion.suggested;
    if (to == null) return null;
    final from = suggestion.current;
    switch (suggestion.action) {
      case 'increase_weight':
        return '${_n(from.weightKg ?? 0)} kg → ${_n(to.weightKg ?? 0)} kg';
      case 'increase_reps':
        return '${from.targetReps} → ${to.targetReps} rep';
      case 'add_set':
        return '${from.targetSets} → ${to.targetSets} set';
    }
    return null;
  }

  String get _status => switch (suggestion.action) {
        'maintain' => 'DIPERTAHANKAN',
        'insufficient_data' => 'DATA BELUM CUKUP',
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(s.exerciseName.toUpperCase(), style: AppText.head(context, 17))),
            if (applied)
              Text('DITERAPKAN', style: AppText.label(context, color: AppColors.lime))
            else if (!s.actionable)
              Text(_status, style: AppText.label(context)),
          ],
        ),
        const SizedBox(height: 4),
        Text(s.reason,
            style: AppText.body(context, 12.5, color: AppColors.textSecondary, height: 1.4)),
        if (s.actionable && !applied) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(_change ?? '', style: AppText.head(context, 20, color: AppColors.lime)),
              ),
              FilledButton(
                onPressed: busy ? null : onApply,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lime,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: const StadiumBorder(),
                ),
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Text('TERAPKAN'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 22),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text,
            style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
      );
}