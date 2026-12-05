import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/body_calculator.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_button.dart';
import '../models/profile.dart';

const _factors = {
  'sedentary': 1.2,
  'light': 1.375,
  'moderate': 1.55,
  'active': 1.725,
};

const _activityLabels = {
  'sedentary': ('SEDENTARI', 'Jarang beraktivitas atau olahraga.'),
  'light': ('RINGAN', 'Aktivitas ringan atau olahraga 1–3 hari/minggu.'),
  'moderate': ('SEDANG', 'Olahraga 3–5 hari/minggu.'),
  'active': ('TINGGI', 'Olahraga berat atau aktivitas fisik intensif.'),
};

typedef SaveBody = Future<String?> Function({
  required double weightKg,
  required double heightCm,
  required int age,
  required String gender,
  required String activityLevel,
});

class DataDiriPage extends StatefulWidget {
  const DataDiriPage({
    super.key,
    required this.profile,
    required this.onSave,
    required this.onOpenPlan,
    required this.onLogout,
  });

  final Profile profile;
  final SaveBody onSave;
  final VoidCallback onOpenPlan;
  final VoidCallback onLogout;

  @override
  State<DataDiriPage> createState() => _DataDiriPageState();
}

class _DataDiriPageState extends State<DataDiriPage> {
  late final TextEditingController _weight =
      TextEditingController(text: _fmt(widget.profile.weightKg));
  late final TextEditingController _height =
      TextEditingController(text: _fmt(widget.profile.heightCm));
  late final TextEditingController _age =
      TextEditingController(text: widget.profile.age?.toString() ?? '');
  late String _gender = widget.profile.gender ?? 'male';
  late String _activity = widget.profile.activityLevel ?? 'moderate';

  bool _saving = false;
  String? _error;

  static String _fmt(double? v) {
    if (v == null) return '';
    return v % 1 == 0 ? v.toInt().toString() : v.toString();
  }

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  String? get _weightError {
    final v = _num(_weight);
    return (v == null || v < 20 || v > 300) ? 'Berat 20-300 kg' : null;
  }

  String? get _heightError {
    final v = _num(_height);
    return (v == null || v < 100 || v > 250) ? 'Tinggi 100-250 cm' : null;
  }

  String? get _ageError {
    final v = int.tryParse(_age.text.trim());
    return (v == null || v < 13 || v > 100) ? 'Usia 13-100 tahun' : null;
  }

  bool get _valid => _weightError == null && _heightError == null && _ageError == null;

  BodyNeeds? get _needs => _valid
      ? BodyCalculator.calculate(
          weightKg: _num(_weight)!,
          heightCm: _num(_height)!,
          age: int.parse(_age.text.trim()),
          gender: _gender,
          activityFactor: _factors[_activity]!,
        )
      : null;

  Future<void> _pickActivity() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TINGKAT AKTIVITAS', style: AppText.head(ctx, 20)),
              const SizedBox(height: 8),
              for (final e in _activityLabels.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.value.$1,
                      style: AppText.body(ctx, 15, weight: FontWeight.w700)),
                  subtitle: Text(e.value.$2,
                      style: AppText.body(ctx, 12.5, color: AppColors.textSecondary)),
                  trailing: e.key == _activity
                      ? const Icon(Icons.check, color: AppColors.lime)
                      : null,
                  onTap: () => Navigator.pop(ctx, e.key),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) setState(() => _activity = picked);
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.onSave(
      weightKg: _num(_weight)!,
      heightCm: _num(_height)!,
      age: int.parse(_age.text.trim()),
      gender: _gender,
      activityLevel: _activity,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final needs = _needs;
    final days = widget.profile.trainingDaysCount;
    final act = _activityLabels[_activity]!;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        title: Text('DATA DIRI', style: AppText.head(context, 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text('DATA DIRI', style: AppText.head(context, 40)),
            const SizedBox(height: 6),
            Text('Dipakai untuk menghitung kebutuhan harian (BMR, TDEE, dan protein).',
                style: AppText.body(context, 13.5, color: AppColors.textSecondary, height: 1.4)),
            const SizedBox(height: 16),
            _FieldCard(
              label: 'BERAT BADAN',
              controller: _weight,
              suffix: 'kg',
              error: _weightError,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 10),
            _FieldCard(
              label: 'TINGGI BADAN',
              controller: _height,
              suffix: 'cm',
              error: _heightError,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FieldCard(
                      label: 'USIA',
                      controller: _age,
                      suffix: 'th',
                      error: _ageError,
                      decimal: false,
                      onChanged: () => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _genderCard()),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _TapCard(
              label: 'TINGKAT AKTIVITAS',
              value: act.$1,
              sub: act.$2,
              onTap: _pickActivity,
            ),
            const SizedBox(height: 10),
            _TapCard(
              label: 'HARI TERSEDIA',
              value: days == null ? '–' : '$days hari / minggu',
              sub: 'Ubah hari latihan di halaman Rencana',
              onTap: widget.onOpenPlan,
            ),
            const SizedBox(height: 20),
            Text('KEBUTUHAN HARIAN', style: AppText.head(context, 22)),
            const SizedBox(height: 4),
            Text('Perkiraan dengan rumus, bukan saran medis.',
                style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _NeedBox(
                      label: 'ENERGI (TDEE)',
                      value: needs == null ? '–' : formatThousands(needs.tdee),
                      unit: 'KKAL',
                      sub: needs == null ? ' ' : 'BMR ${formatThousands(needs.bmr)}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _NeedBox(
                      label: 'PROTEIN',
                      value: needs == null ? '–' : '${needs.proteinGrams}',
                      unit: 'G',
                      sub: '1,6 g/kg BB',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppButton(label: 'SIMPAN PERUBAHAN', loading: _saving, onPressed: _valid ? _save : null),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout, color: AppColors.danger, size: 18),
              label: const Text('Keluar akun', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _genderCard() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('JENIS KELAMIN', style: AppText.label(context)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final g in const [('male', 'Pria'), ('female', 'Wanita')]) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _gender = g.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _gender == g.$1 ? AppColors.lime : AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(g.$2,
                              style: AppText.body(context, 13,
                                  weight: FontWeight.w800,
                                  color: _gender == g.$1 ? Colors.black : Colors.white)),
                        ),
                      ),
                    ),
                  ),
                  if (g.$1 == 'male') const SizedBox(width: 6),
                ],
              ],
            ),
          ],
        ),
      );
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({
    required this.label,
    required this.controller,
    required this.suffix,
    required this.onChanged,
    this.error,
    this.decimal = true,
  });

  final String label;
  final TextEditingController controller;
  final String suffix;
  final VoidCallback onChanged;
  final String? error;
  final bool decimal;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: error == null ? AppColors.border : AppColors.danger),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label(context)),
            TextField(
              controller: controller,
              keyboardType: TextInputType.numberWithOptions(decimal: decimal),
              onChanged: (_) => onChanged(),
              style: AppText.head(context, 28),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                suffixText: suffix,
                suffixStyle: AppText.body(context, 14, color: AppColors.textSecondary),
                contentPadding: const EdgeInsets.only(top: 6),
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: AppColors.danger, fontSize: 11.5)),
          ],
        ),
      );
}

class _TapCard extends StatelessWidget {
  const _TapCard({required this.label, required this.value, required this.sub, required this.onTap});
  final String label;
  final String value;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.label(context)),
                    const SizedBox(height: 4),
                    Text(value, style: AppText.head(context, 20)),
                    const SizedBox(height: 2),
                    Text(sub, style: AppText.body(context, 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}

class _NeedBox extends StatelessWidget {
  const _NeedBox({required this.label, required this.value, required this.unit, required this.sub});
  final String label;
  final String value;
  final String unit;
  final String sub;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value, style: AppText.head(context, 34, color: AppColors.lime)),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(unit, style: AppText.label(context)),
                ),
              ],
            ),
            Text(sub, style: AppText.body(context, 12, color: AppColors.textSecondary)),
          ],
        ),
      );
}