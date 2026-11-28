import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../models/plan_item.dart';
import '../plan_edit_provider.dart';
import '../widgets/plan_item_form.dart';

class EditPlanItemPage extends StatefulWidget {
  const EditPlanItemPage({super.key, required this.item, required this.provider});

  final PlanItem item;
  final PlanEditProvider provider;

  static Future<bool?> open(BuildContext context, PlanItem item, PlanEditProvider provider) =>
      Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => EditPlanItemPage(item: item, provider: provider)),
      );

  @override
  State<EditPlanItemPage> createState() => _EditPlanItemPageState();
}

class _EditPlanItemPageState extends State<EditPlanItemPage> {
  late double _sets = widget.item.targetSets.toDouble();
  late double _reps = (widget.item.targetReps ?? 10).toDouble();
  late double _duration = (widget.item.targetDurationSeconds ?? 30).toDouble();
  late double _weight = widget.item.weightKg ?? 0;
  late int _rest = widget.item.restSeconds;

  bool _busy = false;
  String? _error;

  PlanItem get _item => widget.item;
  bool get _isDuration => _item.exerciseKind == 'duration';
  bool get _isDumbbell => _item.exerciseType == 'dumbbell';

  String get _cameraTip => _item.cameraPosition == 'front'
      ? 'Letakkan ponsel setinggi dada pada jarak sekitar 2–2,5 meter di depan tubuhmu.'
      : 'Letakkan ponsel setinggi pinggul pada jarak sekitar 2–2,5 meter dari sisi samping tubuhmu.';

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.provider.updateItem(
      _item.id,
      targetSets: _sets.round(),
      targetReps: _isDuration ? null : _reps.round(),
      targetDurationSeconds: _isDuration ? _duration.round() : null,
      weightKg: _isDumbbell ? _weight : null,
      restSeconds: _rest,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('HAPUS DARI RENCANA?', style: AppText.head(ctx, 22)),
        content: Text('${_item.exerciseName} dihapus dari Hari ${_item.dayNumber}.',
            style: AppText.body(ctx, 14, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.provider.deleteItem(_item.id);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = _item.exercise;
    final muscles = ex?.muscles ?? const <String>[];

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        title: Text(_item.exerciseName.toUpperCase(), style: AppText.head(context, 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(_isDumbbell ? 'DUMBBELL' : 'BEBAN TUBUH',
                                  style: AppText.label(context, color: Colors.black)),
                            ),
                            Text(
                              'HARI ${_item.dayNumber} · URUTAN ${_item.position.toString().padLeft(2, '0')}',
                              style: AppText.label(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(_item.exerciseName.toUpperCase(), style: AppText.head(context, 34)),
                      ],
                    ),
                  ),
                  if (ex != null) ...[
                    const SizedBox(width: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        ex.imageAsset,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.surfaceHigh,
                          child: const Icon(Icons.fitness_center, color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Info(
                      label: 'FOKUS UTAMA',
                      value: muscles.isEmpty ? '-' : muscles.first.toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Info(
                      label: 'KAMERA',
                      value: _item.cameraText.isEmpty ? '-' : _item.cameraText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PlanStepper(
              caption: 'VOLUME LATIHAN',
              title: 'JUMLAH SET',
              value: _sets,
              min: 1,
              max: 10,
              onChanged: (v) => setState(() => _sets = v),
            ),
            const SizedBox(height: 10),
            if (_isDuration)
              PlanStepper(
                caption: 'TARGET PER SET',
                title: 'DURASI',
                value: _duration,
                min: 5,
                max: 600,
                step: 5,
                unit: 'dtk',
                onChanged: (v) => setState(() => _duration = v),
              )
            else
              PlanStepper(
                caption: 'TARGET PER SET',
                title: 'REPETISI',
                value: _reps,
                min: 1,
                max: 100,
                onChanged: (v) => setState(() => _reps = v),
              ),
            const SizedBox(height: 10),
            if (_isDumbbell)
              PlanStepper(
                caption: 'BEBAN EKSTERNAL',
                title: 'BEBAN TAMBAHAN',
                value: _weight,
                min: 0,
                max: 500,
                unit: 'kg',
                onChanged: (v) => setState(() => _weight = v),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('BEBAN EKSTERNAL', style: AppText.label(context)),
                          const SizedBox(height: 6),
                          Text('BEBAN TAMBAHAN',
                              style: AppText.head(context, 20, color: AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text('Terkunci: gerakan beban tubuh',
                              style: AppText.body(context, 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.lock_outline, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text('0 KG', style: AppText.head(context, 18, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            RestSlider(seconds: _rest, onChanged: (v) => setState(() => _rest = v)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.videocam_outlined, color: AppColors.lime, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PETUNJUK KAMERA',
                            style: AppText.head(context, 15, color: AppColors.lime)),
                        const SizedBox(height: 4),
                        Text(_cameraTip,
                            style: AppText.body(context, 12.5,
                                color: AppColors.textSecondary, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppButton(label: 'SIMPAN PERUBAHAN', loading: _busy, onPressed: _save),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
              label: const Text('Hapus dari rencana', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label(context)),
            const SizedBox(height: 6),
            Text(value, style: AppText.head(context, 17, color: AppColors.lime)),
          ],
        ),
      );
}