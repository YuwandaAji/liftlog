import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../auth/auth_provider.dart';
import '../../history/history_repository.dart';
import '../../history/models/workout_calendar.dart';
import '../../history/pages/session_detail_page.dart';
import '../../history/widgets/history_list.dart' show shortDate;
import '../../pose/engine/form_score.dart';
import '../../workout_plans/models/program_template.dart' show levelLabel, goalLabel;
import '../models/profile_overview.dart';
import '../profile_provider.dart';
import '../profile_repository.dart';
import 'personal_data_page.dart';

const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
const _dow = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

String _clock(int s) {
  final m = s ~/ 60;
  return m == 0 ? '${s}s' : '${m}m ${s % 60}s';
}

String _kg(double v) {
  final n = v.round();
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.refreshKey = 0, required this.onOpenPlan});

  /// Naik tiap kali tab Profil dibuka, supaya data dimuat ulang.
  final int refreshKey;

  /// Membuka halaman Rencana latihan.
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) {
          final api = c.read<ApiClient>();
          return ProfileProvider(
            profiles: ProfileRepository(api),
            history: HistoryRepository(api),
          )..load();
        },
        child: _ProfileView(refreshKey: refreshKey, onOpenPlan: onOpenPlan),
      );
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({required this.refreshKey, required this.onOpenPlan});
  final int refreshKey;
  final VoidCallback onOpenPlan;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  @override
  void didUpdateWidget(covariant _ProfileView old) {
    super.didUpdateWidget(old);
    if (old.refreshKey != widget.refreshKey) context.read<ProfileProvider>().load();
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('KELUAR DARI AKUN?', style: AppText.head(ctx, 22)),
        content: Text('Kamu perlu masuk lagi untuk memakai LiftLog.',
            style: AppText.body(ctx, 14, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final auth = context.read<AuthProvider>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    auth.logout();
  }

  Future<void> _openDataDiri(BuildContext context, ProfileProvider p) async {
    final profile = p.profile;
    if (profile == null) return;
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => DataDiriPage(
        profile: profile,
        onSave: p.saveBody,
        onOpenPlan: widget.onOpenPlan,
        onLogout: () => _logout(context),
      ),
    ));
  }

  Future<void> _openSession(BuildContext context, ProfileProvider p, int id) async {
    final changed = await SessionDetailPage.open(context, id);
    if (changed == true) p.load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileProvider>();
    final profile = p.profile;

    final Widget body;
    if (p.loading && profile == null) {
      body = const Center(child: CircularProgressIndicator(color: AppColors.lime));
    } else if (profile == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p.error ?? 'Gagal memuat profil.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => p.load(), child: const Text('COBA LAGI')),
            ],
          ),
        ),
      );
    } else {
      final o = p.overview;
      final authName = context.watch<AuthProvider>().user?.name;
      final name = (o?.name.isNotEmpty ?? false) ? o!.name : (authName ?? 'Atlet');
      final month = p.currentMonth;
      final score = month?.formScore;
      final level = score == null ? null : formLevel(score);

      body = RefreshIndicator(
        color: AppColors.lime,
        backgroundColor: AppColors.surfaceHigh,
        onRefresh: () => p.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text('LIFTLOG', style: AppText.head(context, 32, color: AppColors.lime)),
            const SizedBox(height: 16),
            _HeaderCard(
              name: name,
              level: profile.level,
              joined: o?.joinedAt,
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'SESI BULAN INI',
                      value: '${month?.sessions ?? 0}',
                      caption: 'Target: ${month?.target ?? 0}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatBox(
                      label: 'STREAK AKTIF',
                      value: '${o?.streakDays ?? 0}',
                      unit: 'HARI',
                      accent: true,
                      caption: 'Terbaik: ${o?.bestStreakDays ?? 0} hari',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatBox(
                      label: 'SKOR FORM',
                      value: score == null ? '–' : '${(score * 100).round()}%',
                      accent: true,
                      caption: level == null
                          ? ' '
                          : (level == FormLevel.valid ? 'Valid' : 'Perhatian'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CalendarCard(onOpenSession: (id) => _openSession(context, p, id)),
            if (o?.lastSession != null) ...[
              const SizedBox(height: 16),
              _LastSessionCard(
                session: o!.lastSession!,
                onTap: () => _openSession(context, p, o.lastSession!.id),
              ),
            ],
            const SizedBox(height: 16),
            _NavTile(
              icon: Icons.tune,
              title: 'PERBARUI PROGRAM LATIHAN',
              subtitle: 'Ubah hari, gerakan, set, dan beban',
              highlight: true,
              onTap: widget.onOpenPlan,
            ),
            const SizedBox(height: 8),
            _NavTile(
              icon: Icons.badge_outlined,
              title: 'DATA DIRI',
              subtitle: [
                if (profile.heightCm != null) 'Tinggi ${profile.heightCm!.round()} cm',
                if (profile.weightKg != null)
                  'Berat ${profile.weightKg! % 1 == 0 ? profile.weightKg!.toInt() : profile.weightKg!.toString().replaceAll('.', ',')} kg',
                if (profile.goal != null) goalLabel(profile.goal!),
              ].join(' · '),
              onTap: () => _openDataDiri(context, p),
            ),
            const SizedBox(height: 8),
            _NavTile(
              icon: Icons.logout,
              title: 'KELUAR',
              subtitle: 'Akhiri sesi di perangkat ini',
              danger: true,
              onTap: () => _logout(context),
            ),
          ],
        ),
      );
    }

    return SafeArea(bottom: false, child: body);
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.name, this.level, this.joined});
  final String name;
  final String? level;
  final DateTime? joined;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((w) => w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final info = [
      if (joined != null) 'Bergabung ${_months[joined!.month - 1].substring(0, 3)} ${joined!.year}',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(_initials, style: AppText.head(context, 24)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.toUpperCase(),
                    style: AppText.head(context, 24), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                if (level != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: AppColors.lime, borderRadius: BorderRadius.circular(6)),
                    child: Text('LEVEL ${levelLabel(level!).toUpperCase()}',
                        style: AppText.label(context, color: Colors.black)),
                  ),
                if (info.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(info, style: AppText.body(context, 12, color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.caption,
    this.unit,
    this.accent = false,
  });

  final String label;
  final String value;
  final String caption;
  final String? unit;
  final bool accent;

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
            SizedBox(
              height: 28,
              child: Text(label,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.label(context)),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: AppText.head(context, 32,
                            color: accent ? AppColors.lime : Colors.white)),
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(unit!, style: AppText.label(context, color: Colors.white)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(caption, style: AppText.body(context, 11.5, color: AppColors.textSecondary)),
          ],
        ),
      );
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({required this.onOpenSession});
  final void Function(int sessionId) onOpenSession;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileProvider>();
    final now = DateTime.now();
    final m = p.visibleMonth;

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
          Text('PELACAKAN SESI', style: AppText.label(context)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: Text('KALENDER AKTIVITAS', style: AppText.head(context, 22))),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => p.changeMonth(DateTime(m.year, m.month - 1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('${_months[m.month - 1].substring(0, 3).toUpperCase()} ${m.year}',
                  style: AppText.head(context, 16, color: AppColors.lime)),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => p.changeMonth(DateTime(m.year, m.month + 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          TableCalendar<void>(
            firstDay: DateTime(now.year - 1, 1, 1),
            lastDay: DateTime(now.year + 1, 12, 31),
            focusedDay: p.selectedDay,
            selectedDayPredicate: (d) => isSameDay(d, p.selectedDay),
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerVisible: false,
            rowHeight: 44,
            daysOfWeekHeight: 26,
            availableGestures: AvailableGestures.horizontalSwipe,
            calendarStyle: const CalendarStyle(outsideDaysVisible: false),
            onDaySelected: (selected, _) => p.selectDay(selected),
            onPageChanged: (focused) => p.changeMonth(focused),
            calendarBuilders: CalendarBuilders(
              dowBuilder: (ctx, day) => Center(
                child: Text(_dow[day.weekday - 1], style: AppText.label(ctx)),
              ),
              defaultBuilder: (ctx, day, _) => _cell(ctx, p, day, false, false),
              todayBuilder: (ctx, day, _) => _cell(ctx, p, day, false, true),
              selectedBuilder: (ctx, day, _) =>
                  _cell(ctx, p, day, true, isSameDay(day, now)),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _Legend(color: AppColors.lime, filled: true, label: 'Latihan'),
              _Legend(color: AppColors.lime, filled: false, label: 'Terjadwal'),
              _Legend(color: const Color(0xFFD0D0D5), filled: true, label: 'Perlu perhatian'),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          _SelectedDay(onOpenSession: onOpenSession),
        ],
      ),
    );
  }

  Widget _cell(BuildContext ctx, ProfileProvider p, DateTime day, bool selected, bool today) {
    final status = p.calendar?.dayOf(day)?.statusAt(DateTime.now()) ?? DayStatus.none;

    Color? fill;
    Color? ring;
    var textColor = Colors.white;
    TextDecoration? deco;
    var dot = false;

    switch (status) {
      case DayStatus.done:
        fill = AppColors.lime;
        textColor = Colors.black;
      case DayStatus.needsAttention:
        fill = const Color(0xFFD0D0D5);
        textColor = Colors.black;
      case DayStatus.planned:
        ring = AppColors.lime;
      case DayStatus.missed:
        ring = AppColors.textSecondary;
        textColor = AppColors.textSecondary;
        deco = TextDecoration.lineThrough;
      case DayStatus.extra:
        dot = true;
      case DayStatus.none:
        textColor = AppColors.textSecondary;
    }

    final border = selected
        ? Border.all(color: Colors.white, width: 2)
        : (ring != null
            ? Border.all(color: ring, width: 1.5)
            : (today ? Border.all(color: Colors.white54) : null));

    return Center(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: border),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text('${day.day}',
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  decoration: deco,
                )),
            if (dot)
              Positioned(
                bottom: 3,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration:
                      const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.filled, required this.label});
  final Color color;
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : Colors.transparent,
              border: Border.all(color: color, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: AppText.body(context, 11.5, color: AppColors.textSecondary)),
        ],
      );
}

class _SelectedDay extends StatelessWidget {
  const _SelectedDay({required this.onOpenSession});
  final void Function(int sessionId) onOpenSession;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileProvider>();
    final info = p.selectedInfo;
    final sessions = info?.sessions ?? const <CalendarSession>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SESI · ${shortDate(p.selectedDay)}', style: AppText.label(context)),
        const SizedBox(height: 8),
        if (sessions.isEmpty)
          Text(
            info?.scheduled == true
                ? 'Terjadwal, belum ada sesi.'
                : 'Tidak ada sesi di tanggal ini.',
            style: AppText.body(context, 13, color: AppColors.textSecondary),
          )
        else
          for (final s in sessions)
            GestureDetector(
              onTap: () => onOpenSession(s.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.title.toUpperCase(), style: AppText.head(context, 17)),
                          const SizedBox(height: 2),
                          Text(
                            '${s.validReps} rep valid · skor ${s.formScore == null ? '–' : '${(s.formScore! * 100).round()}%'} · ${s.minutes} menit',
                            style: AppText.body(context, 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _LastSessionCard extends StatelessWidget {
  const _LastSessionCard({required this.session, required this.onTap});
  final LastSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final d = s.startedAt;
    final when =
        '${d.day} ${_months[d.month - 1].substring(0, 3).toUpperCase()} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final score = s.formScore;
    final good = score != null && formLevel(score) == FormLevel.valid;

    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                const Icon(Icons.check_circle_outline, size: 16, color: AppColors.lime),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('SESI TERAKHIR · $when', style: AppText.label(context)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    s.title.toUpperCase(),
                    style: AppText.head(context, 22),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (score != null) ...[
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(score * 100).round()}%',
                        style: AppText.head(context, 26,
                            color: good ? AppColors.lime : AppColors.danger),
                      ),
                      Text('FORM', style: AppText.label(context)),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Mini(label: 'REPETISI', value: '${s.validReps} Valid'),
                _Mini(label: 'DURASI', value: _clock(s.durationSeconds)),
                _Mini(label: 'VOLUME', value: s.volumeKg > 0 ? '${_kg(s.volumeKg)} Kg' : '–'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label(context)),
            const SizedBox(height: 4),
            Text(value, style: AppText.head(context, 17)),
          ],
        ),
      );
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlight = false,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlight;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : (highlight ? AppColors.lime : Colors.white);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: highlight ? AppColors.lime.withValues(alpha: 0.5) : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.head(context, 17, color: color)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}