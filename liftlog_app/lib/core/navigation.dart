import 'package:flutter/foundation.dart';

/// Permintaan pindah tab dari halaman yang dibuka di atas MainShell
/// (mis. tombol "Lihat riwayat" di Ringkasan sesi).
/// Indeks tab: 0 Beranda, 1 Latihan, 2 Aktivitas, 3 Profil.
final ValueNotifier<int?> tabRequest = ValueNotifier<int?>(null);