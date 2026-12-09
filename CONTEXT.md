# LiftLog: Konteks Proyek

Tugas UAS Pemrograman Aplikasi Bergerak. Individu, 6 minggu (mulai akhir Oktober 2026).
Aplikasi Android (Flutter) + REST API (Laravel) + MySQL.
Laporan: draft artikel ilmiah mengikuti template JSI, 8-12 halaman.

Dokumen ini dibaca oleh AI lain (Claude, Kimi, GPT, dll.). Ikuti isinya. Jangan menambah fitur di luar scope.

## 1. Ringkasan

LiftLog adalah pencatat latihan yang menghitung repetisi otomatis lewat kamera (deteksi pose on-device), memberi skor form, saran progresi, rencana latihan terjadwal per hari, dan kalkulator kebutuhan tubuh.

Pembeda utama dari aplikasi sejenis: penghitung repetisi berbasis kamera, skor form, penjadwalan per hari dengan kalender, dan penentuan level lewat onboarding.

## 2. Scope (jangan keluar dari ini)

- Hanya latihan **tanpa alat (bodyweight)** dan **dumbbell**. Tidak ada barbel batang, mesin, atau kabel. Kata "barbel" yang dipakai pemilik proyek berarti dumbbell.
- Hanya **8 gerakan** yang bisa dideteksi kamera. Tidak ada gerakan yang dicatat manual.
- **Tidak ada** pelacak makanan atau kalori harian. Hanya kalkulator kebutuhan (BMR, TDEE, protein). Alasan: topik teman sekelas (DeficCal) berfokus ke kalori dan tidak boleh sama.
- Platform **Android saja**. `google_mlkit_pose_detection` tidak jalan di Web/Chrome atau desktop.
- Contoh gerakan memakai **YouTube embed** (`youtube_id`). Tidak mengunduh video. Sumber video dicantumkan.
- Bukan aplikasi medis. Tidak ada klaim koreksi postur atau saran kesehatan. Ada disclaimer di layar awal.
- Topik tidak boleh sama dengan topik teman sekelas (Nugas, KosSync, Habisin, Catatan Keuangan, JejakMagang, AfterBuy, BorrowIt, Moco, DevFolio, Jepret Kampus, dll.).

### Katalog gerakan (master, hanya diisi seeder, tidak bisa diedit user)

| # | Nama | type | kind | Sinyal kamera | camera_position |
|---|------|------|------|---------------|-----------------|
| 1 | Squat | bodyweight | reps | Sudut lutut | side |
| 2 | Push-up | bodyweight | reps | Sudut siku | side |
| 3 | Crunch | bodyweight | reps | Perubahan sudut bahu-pinggul-lutut | side |
| 4 | Forearm Plank | bodyweight | duration | Garis bahu-pinggul-pergelangan kaki | side |
| 5 | Dumbbell Squat | dumbbell | reps | Sudut lutut | side |
| 6 | Zottman Curl | dumbbell | reps | Sudut siku | front |
| 7 | Dumbbell Lateral Raise | dumbbell | reps | Sudut bahu | front |
| 8 | Neutral Grip Front Raise | dumbbell | reps | Sudut bahu | side |

## 3. Stack dan konvensi

- Backend: Laravel (Sanctum untuk token), MySQL, database `liftlog`. Zona waktu `Asia/Jakarta`.
- Frontend: Flutter. Paket utama: `dio`, `provider`, `flutter_secure_storage`, `camera`, `google_mlkit_pose_detection`, `permission_handler`, `youtube_player_iframe`, `url_launcher`, `table_calendar`, `fl_chart`, `flutter_local_notifications`, `flutter_tts`, `intl`. Font dibundel sebagai aset di `assets/fonts/` (Oswald untuk judul, Inter untuk teks isi), tanpa paket `google_fonts` supaya jalan offline.
- **Nama tabel, model, kolom, dan endpoint memakai BAHASA INGGRIS.** Antarmuka (teks di layar) memakai bahasa Indonesia. Istilah latihan seperti rep dan set boleh tetap.
- Model Laravel memakai `protected $guarded = [];`. Relasi yang namanya berbeda dari model memakai argumen foreign key (contoh: `belongsTo(WorkoutPlan::class, 'workout_plan_id')`).
- Kode migration hanya di `database/migrations/`. Model hanya berisi `$guarded`, `$casts`, dan relasi.
- Respons API berupa JSON. Semua endpoint selain register dan login memakai `auth:sanctum`.
- Data user hanya bisa diakses pemiliknya (filter `user_id` di setiap query).
- Tidak ada `get_it`, `go_router`, atau lapisan domain (entity, usecase). Struktur sengaja ringan.

## 4. Skema database

```mermaid
erDiagram
    users ||--|| profiles : has
    users ||--o{ workout_plans : creates
    users ||--o{ workout_sessions : performs
    workout_plans ||--o{ plan_items : contains
    workout_plans ||--o{ plan_schedules : "training days"
    workout_plans ||--o{ workout_sessions : "based on (optional)"
    exercises ||--o{ plan_items : used_in
    exercises ||--o{ workout_sets : performed
    exercises ||--o{ program_template_items : used_in
    workout_sessions ||--o{ workout_sets : contains
    program_templates ||--o{ program_template_items : contains

    users {
        bigint id PK
        string name
        string email UK
        string password
    }
    profiles {
        bigint id PK
        bigint user_id FK,UK
        enum goal
        tinyint experience
        tinyint frequency
        tinyint training_days_count
        decimal weight_kg
        decimal height_cm
        tinyint age
        enum gender
        decimal activity_factor
        enum level
    }
    exercises {
        bigint id PK
        string name
        enum type "bodyweight, dumbbell"
        enum kind "reps, duration"
        string joint_a
        string joint_b
        string joint_c
        smallint lower_angle
        smallint upper_angle
        json form_checks "nullable; pemeriksaan form tambahan"
        string target_muscle
        string youtube_id
        string video_source
        text steps
        text common_mistakes
        enum camera_position
    }
    program_templates {
        bigint id PK
        string name
        enum level
        enum goal
        tinyint days
    }
    program_template_items {
        bigint id PK
        bigint program_template_id FK
        bigint exercise_id FK
        tinyint day_number
        tinyint position
        tinyint target_sets
        smallint target_reps
        smallint target_duration_seconds
        decimal weight_kg
    }
    workout_plans {
        bigint id PK
        bigint user_id FK
        string name
        tinyint days_per_week
        boolean is_active
        timestamp created_at
    }
    plan_schedules {
        bigint id PK
        bigint workout_plan_id FK
        tinyint weekday "1-7, Monday=1"
        tinyint day_number
    }
    plan_items {
        bigint id PK
        bigint workout_plan_id FK
        bigint exercise_id FK
        tinyint day_number
        tinyint position
        tinyint target_sets
        smallint target_reps
        smallint target_duration_seconds
        decimal weight_kg
        smallint rest_seconds
        smallint rest_after_seconds "nullable; jeda setelah gerakan ini, null = rest_seconds"
    }
    workout_sessions {
        bigint id PK
        bigint user_id FK
        bigint workout_plan_id FK "nullable"
        datetime started_at
        datetime ended_at
        text notes
    }
    workout_sets {
        bigint id PK
        bigint workout_session_id FK
        bigint exercise_id FK
        tinyint set_number
        smallint valid_reps
        smallint total_reps
        smallint duration_seconds
        decimal weight_kg
        decimal form_score
        smallint actual_rest_seconds
    }
```

Constraint dan index tambahan:

- Unique `plan_schedules (workout_plan_id, weekday)`.
- Index `workout_sets (exercise_id, workout_session_id)` untuk progresi per gerakan.
- Index `workout_sessions (user_id, started_at)` untuk riwayat dan kalender.

Enum nilai:

- `goal`: `muscle`, `stamina`, `general`
- `level`: `beginner`, `intermediate`, `advanced`
- `gender`: `male`, `female`
- `type`: `bodyweight`, `dumbbell`; `kind`: `reps`, `duration`; `camera_position`: `side`, `front`

## 5. Aturan bisnis

### Penghitung repetisi (mesin berbasis konfigurasi)

Tiap gerakan punya tiga titik sendi (`joint_a`, `joint_b`, `joint_c`), ambang `lower_angle` dan `upper_angle`, dan jenis (`reps` atau `duration`). Menambah gerakan = menambah satu baris di tabel `exercises`, bukan kode baru.

Satu rep valid = siklus atas, bawah, atas. Bila fase bawah tidak tercapai, atau pemeriksaan form tambahan dilanggar (bagian berikutnya), rep ditandai "kurang" (masuk `total_reps` tapi bukan `valid_reps`). `total_reps` = jumlah siklus gerak yang terdeteksi, jadi tetap bisa dibandingkan dengan hitungan manual untuk evaluasi akurasi; `valid_reps` = siklus yang lolos kedalaman **dan** pemeriksaan form.

`form_score = valid_reps / total_reps` (0 sampai 1). Valid bila >= 0.8, Perhatian bila < 0.8.

Ambang awal (dikalibrasi saat uji):

| Gerakan | Fase bawah | Fase atas |
|---|---|---|
| Squat / Dumbbell Squat | Lutut < 100 derajat | Lutut > 160 derajat |
| Push-up | Siku < 90 | Siku > 160 |
| Crunch | Sudut mengecil >= 20-25 derajat dari baseline berbaring (kalibrasi di awal set) | Kembali ke baseline |
| Zottman Curl | Siku > 150 | Siku < 50 |
| Lateral Raise | Lengan-badan < 30 | Lengan-badan > 80 |
| Front Raise | Lengan-badan < 30 | Lengan-badan > 70 |
| Forearm Plank | Timer berjalan hanya saat sudut tubuh 160-180 derajat | |

Arti `lower_angle` dan `upper_angle` di tabel `exercises`: `lower_angle` adalah batas zona sudut kecil (sudut <= nilai itu), `upper_angle` batas zona sudut besar (sudut >= nilai itu). Satu rep valid bila **kedua zona dikunjungi dalam satu siklus** lalu kembali ke zona awal. Gerak yang keluar dari zona awal tapi kembali tanpa mencapai zona lawan dihitung "kurang". Pengecualian:

- **Crunch** memakai selisih dari baseline berbaring: `lower_angle` = pengurangan sudut minimal agar rep valid, `upper_angle` = toleransi untuk dianggap kembali ke baseline.
- **Forearm Plank** memakai rentang `lower_angle` sampai `upper_angle` untuk menjalankan timer.
- Nama sendi (`hip`, `knee`, dst.) bersifat generik. Mesin memilih sisi kiri atau kanan yang `likelihood`-nya lebih tinggi pada landmark ML Kit.

### Pemeriksaan form tambahan (`exercises.form_checks`)

Mesin awalnya hanya membaca satu sudut per gerakan, jadi rep tetap valid walau bagian tubuh lain salah (mis. pinggul turun saat push-up). Karena itu tiap gerakan boleh punya nol atau lebih pemeriksaan tambahan, disimpan sebagai JSON di kolom `form_checks` (bukan kode, sesuai aturan di atas). Bentuk tiap elemen: `{id, a, b, c, min, max, cue, min_frames}` (tiga sendi generik, rentang sudut yang diizinkan, kalimat umpan balik, jumlah frame berturut-turut di luar rentang agar dihitung pelanggaran; bawaan 4).

- Dievaluasi hanya selama satu siklus rep berjalan (sejak keluar dari zona awal sampai kembali). Dilanggar = rep jadi "kurang" dan suara menyebut `cue` (mis. "Luruskan pinggul"), bukan "Kurang" saja.
- Bila sendi pemeriksaan tidak terbaca (likelihood < 0,5), pemeriksaan itu dilewati, bukan dihukum.
- Tidak berlaku untuk Forearm Plank (rentang garis tubuh sudah jadi syarat timer) dan Crunch (belum ada pemeriksaan yang andal).
- Isi diatur `ExerciseFormChecksSeeder` (memperbarui per nama gerakan, aman dijalankan berulang; dipanggil setelah `ExerciseSeeder` di `DatabaseSeeder`). `GET /exercises` ikut membawa kolomnya; Flutter menerimanya sebagai daftar atau string JSON.

Ambang awal (tebakan, **belum dikalibrasi di HP**):

| Gerakan | Pemeriksaan | Rentang | Cue |
|---|---|---|---|
| Squat / Dumbbell Squat (samping) | bahu-pinggul-lutut | 35-180 | Dada terlalu condong |
| Push-up (samping) | bahu-pinggul-pergelangan kaki | 155-180 | Luruskan pinggul |
| Zottman Curl (depan) | siku-bahu-pinggul | 0-40 | Rapatkan siku ke badan |
| Lateral Raise (depan) | bahu-siku-pergelangan tangan | 140-180 | Jaga lengan tetap lurus |
| Front Raise (samping) | bahu-siku-pergelangan tangan; bahu-pinggul-lutut | 140-180; 160-180 | Jaga lengan tetap lurus; Jangan condong ke belakang |

Keterbatasan satu kamera 2D yang perlu dibahas di artikel: lutut masuk ke dalam (squat), siku melebar (push-up), ayunan siku ke depan (curl dari depan), serta bahu terangkat atau badan berputar (lateral raise) tidak terlihat dari sudut kamera yang dipakai. Kalibrasi: Kamera live di build debug menampilkan nilai sudut tiap pemeriksaan di pojok kiri atas; ubah `min` atau `max` di seeder lalu jalankan ulang seeder tanpa build ulang (aplikasi dimuat ulang karena katalog hanya dimuat sekali).

`pose/engine/` harus **Dart murni** (tanpa import Flutter atau ML Kit) supaya bisa diuji dengan urutan sudut palsu.

### Hasil kamera tidak bisa diedit

`valid_reps`, `total_reps`, dan `form_score` hanya diisi saat set dibuat. Endpoint update set hanya menerima `weight_kg`. Alasan: data evaluasi akurasi untuk artikel harus bisa dipercaya. Server menghitung sendiri `set_number` (urutan per gerakan di sesi) dan `form_score = valid_reps / total_reps` bila `total_reps > 0`; klien hanya mengirim `valid_reps` dan `total_reps`.

### Onboarding dan level

Pertanyaan sekali di awal: tujuan (`goal`), pengalaman (`experience` 0-2), frekuensi latihan sekarang (`frequency` 0-2), hari latihan yang dipilih (2-4 hari, Senin-Minggu), dan data tubuh (berat, tinggi, usia, jenis kelamin, `activity_factor`).

`score = experience + frequency`. `<= 1` beginner, `<= 3` intermediate, selebihnya advanced. Level naik otomatis bila progresi tercapai beberapa sesi berturut-turut (belum diimplementasikan: bagian 10 menaruh evaluasi berkala di luar scope; keputusan "Tahap B" belum diambil).

### Rekomendasi program dan rencana

- Rekomendasi hanya template awal dari `program_templates` (cocokkan `level`, `goal`, `days`), logikanya di `app/Services/TemplateRecommender.php`. Pencarian bertingkat, berhenti di yang pertama cocok: level + goal + days (`exact`), level + days (`level_days`), satu level di bawahnya dengan days yang sama (`lower_level_days`), beginner + days (`beginner_days`), lalu beginner dengan jumlah hari terdekat (`beginner_nearest`). Nilai `match` dikirim ke klien. Selama tiap kombinasi level dan hari hanya punya satu template, `goal` hanya memengaruhi `match`, bukan template yang terpilih.
- Template yang di-seed (9): pemula Full Body 2, 3, 4 hari (goal general); menengah Kekuatan 2, 3, 4 hari dan lanjut Kekuatan 2, 3, 4 hari (goal muscle). Goal stamina belum punya template. Angka set, rep, durasi, dan beban dumbbell di seeder adalah nilai awal dan bebas diubah.
- `generate`: hari terpilih diurutkan lalu dipetakan ke `day_number` 1..n. Bila jumlah hari terpilih tidak sama dengan `days` template, dipakai yang lebih kecil dan sisanya menjadi hari istirahat (`days_per_week` = jumlah yang dipakai). `plan_items.rest_seconds` diisi dari tipe gerakan (bodyweight 60, dumbbell 90). Semua dalam satu transaksi.
- Zona waktu server: `APP_TIMEZONE=Asia/Jakarta` di `.env`, karena `GET /workout-plans/today` memakai `now()->dayOfWeekIso`.
- Template disalin ke `workout_plans`, `plan_items`, dan `plan_schedules`. Rencana lama dinonaktifkan (`is_active = false`), tidak dihapus, supaya riwayat sesi tetap punya acuan.
- User bebas mengedit rencananya (gerakan, urutan, set, rep atau durasi, beban, istirahat, hari). Rekomendasi tidak boleh menimpa tanpa persetujuan.
- Katalog gerakan tidak bisa diedit user (hanya seeder).
- Mengganti program meminta konfirmasi bila rencana pernah diedit manual.

### Jadwal latihan mingguan

- User memilih 2-4 hari (Senin = 1). Hari terpilih diurutkan lalu dipetakan ke `day_number` 1..n di `plan_schedules` (contoh: Senin = Hari 1, Rabu = Hari 2, Sabtu = Hari 3).
- "Latihan hari ini" ditentukan dari `now()->dayOfWeekIso` terhadap `plan_schedules`. Bila hari ini tidak terjadwal, Beranda menampilkan "Hari istirahat" dengan tombol Latihan bebas. Bila sudah latihan hari ini, tampil "Sudah latihan hari ini" (respons `today` membawa objek `session` bila ada, sudah diimplementasi).
- Latihan bebas (di luar rencana) membuat sesi dengan `workout_plan_id` kosong.

### Penanda kalender (di tab Profil)

| Status | Tampilan |
|---|---|
| Terjadwal, belum dikerjakan (hari ini atau mendatang) | Cincin tipis aksen lime |
| Terjadwal dan selesai | Lingkaran lime penuh (abu terang bila skor form < 0.8) |
| Terjadwal tapi terlewat | Cincin abu dengan garis coret |
| Latihan di luar jadwal | Titik kecil di bawah angka |

Endpoint kalender mengembalikan semua tanggal dalam bulan dengan penanda `terjadwal` (dihitung dari `plan_schedules` rencana aktif, sejak `workout_plans.created_at`), `jumlah_sesi`, dan `skor_form`. Status akhir dihitung di Flutter. Batasan UAS: tanggal lampau mengikuti rencana aktif sekarang.

### Rekor pribadi (PR)

Dihitung server (`PersonalRecordService`) dari sesi yang sudah selesai: dumbbell = beban tertinggi pada set dengan `valid_reps > 0`; bodyweight = `valid_reps` terbanyak dalam satu set. Rekor baru hanya bila gerakan itu sudah punya riwayat dari sesi **sebelum** `started_at` sesi ini (sesi pertama bukan rekor, belum ada pembanding). Gerakan durasi (plank) belum dihitung karena kontrak `metric` hanya `weight|reps`.

### Saran progresi

Dihitung server (`ProgressionService`, logika murni tanpa query; semua angka aturan berupa konstanta di kelas itu). Hanya saran: rencana berubah hanya bila user menekan Terapkan (memakai `PUT /api/plan-items/{id}`).

- **Sesi yang dievaluasi:** 2 sesi selesai terakhir milik user pada rencana yang sama dan hari rencana yang sama (hari dicari dari `plan_schedules` pada hari sesi dimulai, seperti `SessionSummaryService`). Latihan bebas tidak ikut. Kurang dari 2 sesi: `insufficient_data`.
- **Target tercapai:** jumlah set di sesi >= `target_sets`, setiap set `valid_reps >= target_reps`, dan skor form gerakan (sum valid / sum total) >= 80% (dihitung dengan bilangan bulat).
- **Dumbbell:** target tercapai 2 sesi berturut-turut: beban naik 1 kg (2 kg untuk Dumbbell Squat). Kedua sesi harus memakai beban yang sama dengan beban rencana, bila tidak hasilnya `insufficient_data` (mencegah saran berulang tepat setelah Terapkan). Tidak tercapai: `maintain`. Tidak ada penurunan beban atau deload.
- **Bodyweight (reps):** kondisi sama: target rep +2 (batas atas 15); bila target sudah >= 15, set +1 (maks. 5 set); bila keduanya di batas: `maintain`.
- **Forearm Plank (durasi):** diabaikan, tidak ada di respons.
- **Batasan UAS:** set tidak menyimpan target saat itu, jadi evaluasi memakai target `plan_items` sekarang; hari rencana sesi lampau mengikuti jadwal sekarang.
- Level menentukan target rep dan beban awal.

### Timer istirahat

- Mulai otomatis begitu set disimpan. Default: bodyweight 60 detik, dumbbell 90 detik (`plan_items.rest_seconds`).
- Tombol +15 detik dan Lewati. Getar, bunyi, dan notifikasi lokal saat habis.
- Implementasi menyimpan **waktu selesai** lalu menghitung sisa tiap tick (jangan mengurangi angka dengan `Timer.periodic`, agar akurat saat layar mati).
- Istirahat sebenarnya disimpan di `workout_sets.actual_rest_seconds` pada set **berikutnya** (lama istirahat sebelum set itu; set pertama `null`), karena `PUT /workout-sets/{id}` hanya menerima `weight_kg`.
- Saat habis: getar, bunyi klik sistem, dan ucapan voice coach. Notifikasi lokal belum dibuat.
- Istirahat setelah set terakhir sebuah gerakan memakai `plan_items.rest_after_seconds` (nullable, `unsignedSmallInteger`; null = sama dengan `rest_seconds`); istirahat antar set memakai `rest_seconds`. Setelah timer habis, set berikutnya dimulai otomatis: set lanjutan langsung ke Live kamera, gerakan baru membuka Panduan kamera dulu (sekali per gerakan). Otomatis hanya bila halaman Sesi sedang di depan (tidak bila dialog atau halaman lain terbuka).
- Voice coach (suara TTS di perangkat, offline): menyebut angka rep valid; "Kurang" untuk rep kurang; untuk target >= 8 rep ada "Bagus, tinggal setengah lagi." di titik tengah, hitung mundur "4 lagi", "3 lagi", "2 lagi", "Satu lagi, semangat!", dan "N. Target tercapai, simpan set." di rep terakhir (target di bawah 8 hanya angka); gerakan durasi menyebut tiap 10 detik; setelah set disimpan "Bagus. Istirahat 1 menit." (menit bila kelipatan 60, selain itu detik); "Waktu istirahat habis..." saat timer selesai; "Latihan selesai. Kerja bagus!" saat sesi ditutup. Bahasa bawaan Indonesia, dan teks hanya ada di `voice_coach.dart` dan `_speak` pada Kamera live.

### Kebutuhan tubuh (kalkulator, tanpa pelacakan makanan)

- BMR (Mifflin-St Jeor): `10*BB + 6.25*TB - 5*usia + 5` (pria) atau `- 161` (wanita)
- TDEE = BMR x `activity_factor` (1.2 / 1.375 / 1.55 / 1.725)
- Protein: 1.6 g per kg berat badan
- Ditampilkan sebagai info di Beranda dan Data diri, dengan teks "perkiraan dari rumus, bukan saran medis". Jangan memakai kalimat memerintah.

### Video contoh saat latihan

- Tampil di halaman Sesi latihan (senyap, berulang) dan sebagai bottom sheet "Lihat contoh" di Kamera live.
- Saat bottom sheet terbuka, deteksi pose dijeda dan rep tidak bertambah.
- Gambar kartu katalog: file asset `assets/images/exercises/{slug}.jpg` (slug = nama gerakan huruf kecil, selain huruf dan angka diganti `_`; contoh `neutral_grip_front_raise.jpg`; subfolder terdaftar di `pubspec.yaml`). Bila file belum ada, kartu memakai thumbnail YouTube `https://img.youtube.com/vi/{youtube_id}/mqdefault.jpg` (16:9, tanpa pita hitam), lalu warna polos. Halaman Detail memakai `hqdefault.jpg` di kotak 16:9 dengan `BoxFit.cover` (pita hitam 4:3 terpotong). Bila offline, tampilkan teks `steps` dan `common_mistakes`. Fitur kamera tetap jalan tanpa internet.
- Paket pemutar: **`youtube_player_iframe`** (bukan `youtube_player_flutter`). Error 152/153 ("video player configuration error") muncul bila embed tidak membawa Referer. Atur `origin` di `YoutubePlayerParams`: paket 6.x (Flutter 3.38 atau lebih baru) memakai `https://` + `applicationId` aplikasi; paket 5.x memakai `https://www.youtube-nocookie.com`. Terpasang `youtube_player_iframe: ^6.0.2` dan `url_launcher: ^6.3.2` (6.x butuh Flutter >= 3.38). Origin diatur lewat konstanta `kYoutubeOrigin` di `exercise_video.dart` (`https://com.example.liftlog_app`; samakan dengan `applicationId` di `android/app/build.gradle.kts`). Pemutar baru dibuat saat thumbnail ditekan (bukan saat halaman dibuka); tautan "Buka di YouTube" selalu tampil di bawah video. Bila build gagal soal `minSdk`, naikkan ke 24 (kebutuhan `webview_flutter`).
- Jangan menguji embed dengan membuka `youtube.com/embed/ID` di address bar (selalu 153 karena tanpa Referer). Cek apakah video boleh disematkan lewat oEmbed: `https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=ID&format=json` (401 berarti embed dinonaktifkan). Tes akhir dilakukan di aplikasi.
- Cadangan bila satu video gagal: thumbnail plus tombol "Buka di YouTube" lewat `url_launcher`.
- Format teks di tabel `exercises`: `steps` berupa satu langkah per baris berawalan "1. " (nomor dibuang saat parsing, tampil sebagai kartu bernomor), `common_mistakes` satu kalimat per baris. Tidak ada judul per langkah, jadi desain Stitch yang memuat judul langkah ditampilkan sebagai kalimat penuh.
- Status data: 8 `youtube_id` sudah terisi lewat `ExerciseSeeder` (mengikuti urutan katalog). `video_source` (judul dan kanal, format "judul - kanal") sudah terisi untuk kedelapan gerakan. Halaman Detail menampilkannya sebagai "Sumber: YouTube · ..." dan menyembunyikannya bila masih berawalan `ISI:`.

## 6. Endpoint (rencana, nama Inggris)

Auth dan profil:

- `POST /api/register` (membuat baris `profiles` kosong)
- `POST /api/login`
- `POST /api/logout`
- `GET /api/profile`, `PUT /api/profile` (onboarding dan Data diri). Body: `goal`, `experience` (0-2), `frequency` (0-2), `training_weekdays` (array 2-4 angka 1-7, Senin = 1), `weight_kg`, `height_cm`, `age`, `gender`, `activity_level` (`sedentary`, `light`, `moderate`, `active`, diubah server menjadi `activity_factor` 1.2 / 1.375 / 1.55 / 1.725). `training_weekdays` **tidak disimpan di profil**: hanya mengisi `training_days_count`, sedangkan hari-harinya disimpan di `plan_schedules` saat rencana dibuat (Flutter menahannya di `onboarding_provider` sampai tahap generate). `level` dihitung server dari `experience + frequency`.

Katalog dan template:

- `GET /api/exercises`, `GET /api/exercises/{id}`
- `GET /api/program-templates`, `GET /api/program-templates/{id}` (sudah ada; daftar sudah membawa `items.exercise`)
- `GET /api/recommendation` (sudah ada; pratinjau tanpa menyimpan; respons `{match, template}`; query opsional `days` 2-4)

Rencana:

- `POST /api/workout-plans/generate` (body: `weekdays` = array hari latihan, Senin = 1; `template_id` opsional; sudah ada, respons 201 berisi rencana lengkap dengan `items.exercise` dan `schedules`)
- `GET /api/workout-plans`, `GET /api/workout-plans/{id}` (sudah ada)
- `GET /api/workout-plans/{id}/progression` (sudah ada, `ProgressionController`; respons array `{plan_item_id, exercise_id, exercise_name, day_number, action: increase_weight|increase_reps|add_set|maintain|insufficient_data, current: {weight_kg, target_reps, target_sets}, suggested: {weight_kg, target_reps, target_sets} atau null, reason, sessions_evaluated}`; hanya membaca data, tanpa tabel atau kolom baru, hasil kamera tidak berubah; item durasi (Forearm Plank) tidak dikembalikan; rencana dan sesi difilter `user_id`)
- `PUT /api/workout-plans/{id}`, `DELETE /api/workout-plans/{id}` (belum dibuat; Stitch tidak punya ganti nama atau hapus rencana, dan "Ganti program" memakai `generate`)
- `GET /api/workout-plans/today` (sudah ada; respons `{plan, weekday, scheduled, day_number, schedules, items, session}`; `session` = sesi yang selesai hari ini, berisi `{id, form_score, valid_reps, duration_minutes, volume_kg, ended_at}`, atau null)
- `PUT /api/workout-plans/{id}/schedule` (sudah ada; body `weekdays`; jumlahnya harus sama dengan `days_per_week` program, mengganti jumlah hari = buat ulang rekomendasi; `day_number` mengikuti urutan hari dalam seminggu)
- `POST /api/workout-plans/{id}/items` (sudah ada; body `exercise_id`, `day_number`, opsional set, rep atau durasi, beban, `rest_seconds`, `rest_after_seconds`; bawaan 3 set, 10 rep atau 30 detik, istirahat 60 detik bodyweight atau 90 detik dumbbell; beban hanya dumbbell), `PUT /api/plan-items/{id}` (sudah ada; rep, durasi, dan beban hanya sesuai jenis gerakan), `DELETE /api/plan-items/{id}` (sudah ada; 422 bila itu item terakhir hari itu; urutan dirapikan 1..n). Kepemilikan item dicek lewat rencana milik pengguna.
- `PUT /api/workout-plans/{id}/days/{day}/order` (sudah ada; body `item_ids` = semua id item hari itu dengan urutan baru; 422 bila tidak cocok; posisi ditulis dua tahap dalam transaksi)

Sesi dan set:

- `POST /api/workout-sessions` (body opsional `workout_plan_id`; sudah ada. Bila ada sesi belum selesai hari ini dengan rencana yang sama, server mengembalikannya dengan status 200; sesi baru 201)
- `POST /api/workout-sessions/{id}/sets` (sudah ada; body: `exercise_id`, `valid_reps`, `total_reps`, opsional `duration_seconds`, `weight_kg`, `form_score`, `actual_rest_seconds`; 422 bila sesi sudah selesai)
- `PUT /api/workout-sets/{id}` (hanya `weight_kg`; sudah ada)
- `PUT /api/workout-sessions/{id}/finish` (sudah ada; 422 bila belum ada set; respons memuat `summary` `{sets_count, valid_reps, total_reps, form_score, duration_seconds, volume_kg, avg_rest_seconds, day_number, target_percent, exercises_planned, exercises_complete, exercises[], records[]}`, dibangun `SessionSummaryService`; `GET /workout-sessions/{id}` memuat summary yang sama. `target_percent` hanya untuk gerakan berbasis rep pada rencana hari itu (hari dicari dari jadwal pada hari sesi dimulai); null untuk latihan bebas)
- `GET /api/workout-sessions` (sudah ada; respons `{month: {year, month, sessions, valid_reps, form_score}, sessions: [{id, started_at, ended_at, plan_name, day_number, sets_count, valid_reps, total_reps, form_score, duration_seconds, exercise_names[]}]}`; hanya sesi selesai, maks. 100 terbaru; `month` = ringkasan bulan berjalan)
- `GET /api/workout-sessions/{id}` (sudah ada; memuat `plan`, `sets.exercise`, dan `summary` yang sama seperti `finish`)
- `PUT /api/workout-sessions/{id}` (hanya `notes`), `DELETE /api/workout-sessions/{id}` (sudah ada)

Riwayat dan statistik:

- `GET /api/workout-sessions/calendar?month=YYYY-MM` (sudah ada; respons `{month, days: [{date, terjadwal, jumlah_sesi, skor_form, sessions: [{id, title, valid_reps, form_score, minutes}]}], summary: {sessions, target, form_score}}`; `terjadwal` dihitung dari jadwal rencana aktif sejak `workout_plans.created_at`, `target` = jumlah hari terjadwal pada bulan itu; status akhir tiap hari dihitung di Flutter)
- `GET /api/profile/overview` (sudah ada, `ProfileOverviewController`; respons `{name, joined_at, streak_days, best_streak_days, last_session: {id, started_at, title, valid_reps, form_score, duration_seconds, volume_kg} atau null}`; `StreakService` dipakai bersama `/stats/weekly`, rantai terbaik dihitung dengan aturan yang sama atas seluruh riwayat)
- `GET /api/exercises/{id}/progress` (belum dibuat; tab Grafik memakai `/history/charts`, endpoint ini cocok untuk Detail gerakan nanti)
- `GET /api/history/charts` (sudah ada, `HistoryController`; respons `{days: 30, form_avg, form_trend: [{session_id, date, title, valid_reps, total_reps, form_score}], muscles: [{label, sets, percent}]}`; tren per sesi dalam 30 hari, distribusi = jumlah set per nilai `target_muscle` gerakan, maks. 5)
- `GET /api/personal-records` (kontrak yang diharapkan Flutter: array terbaru lebih dulu, `{exercise_name, metric: weight|reps, value, delta, achieved_at}`; Beranda hanya menampilkan yang tercapai dalam 7 hari terakhir; sudah ada: rekor terbaru per gerakan dari 20 sesi terakhir)
- `GET /api/stats/weekly` (kontrak: `{sessions_done, sessions_target, valid_reps, valid_reps_delta, avg_form_score 0..1, streak_days, done_weekdays: [1,3]}`; sudah ada, `StatsController`. Minggu Senin sampai Minggu; `valid_reps_delta` = selisih terhadap minggu lalu; `sessions_target` = `days_per_week` rencana aktif (cadangan: jumlah jadwal); `streak_days` = hari berturut-turut yang punya sesi selesai, dihitung mundur dari hari ini: hari istirahat (bukan hari jadwal) tidak memutus rantai, hari jadwal yang terlewat memutus kecuali hari ini, dan tanpa rencana aktif setiap hari tanpa sesi memutus; zona waktu mengikuti `config/app.php`, yaitu Asia/Jakarta)

## 7. Peta halaman (18 halaman, 4 tab bawah)

Tab bawah: Beranda, Katalog, Riwayat, Profil (label di desain Stitch: Beranda, Latihan, Aktivitas, Profil; dipakai di aplikasi).

| # | Halaman | Isi |
|---|---------|-----|
| 1 | Login | Email dan kata sandi (tanpa "Lupa kata sandi"), disclaimer bukan aplikasi medis |
| 2 | Register | Nama, email, kata sandi (tanpa kolom ulangi sandi), checkbox wajib "Ketentuan & Privasi", disclaimer |
| 3 | Onboarding (4 langkah) | Tujuan, pengalaman, frekuensi, hari latihan, data tubuh |
| 4 | Program untukmu | Rekomendasi program (jadwal per hari, perkiraan durasi), Pakai atau Pilih program lain |
| 5 | Pilih program lain | Halaman penuh (bukan dialog): filter tingkat, kartu template, perbandingan set mingguan |
| 6 | Beranda (tab) | Latihan hari ini, ringkasan minggu, rekor, kebutuhan harian |
| 7 | Rencana latihan | Tab hari, urutan gerakan (geser), istirahat antar gerakan, Tambah gerakan, Ubah hari latihan, Ganti program dan Buat ulang rekomendasi |
| 8 | Edit item rencana | Set, rep atau durasi, beban, istirahat |
| 9 | Katalog (tab) | 8 gerakan, filter Semua, Bodyweight, Dumbbell |
| 10 | Detail gerakan | Video YouTube, langkah, kesalahan umum, posisi kamera |
| 11 | Panduan posisi kamera | Daftar cek posisi HP, video contoh singkat |
| 12 | Kamera live | Rep counter, skor form, umpan balik, ikon Lihat contoh |
| 13 | Sesi latihan | Pusat sesi: timer total, kartu gerakan dan set, video, tombol Mulai set dengan kamera, daftar Berikutnya. Mode istirahat: hitung mundur |
| 14 | Ringkasan sesi | Total rep valid, skor form, lencana rekor baru |
| 15 | Riwayat (tab) | Tab Daftar dan tab Grafik (tren skor form per sesi dan distribusi beban otot, mengikuti Stitch) |
| 16 | Detail sesi | Set per gerakan, edit catatan dan beban, hapus sesi |
| 17 | Profil (tab) | Nama, level, kartu ringkasan, kalender aktivitas dengan penanda jadwal, daftar sesi di tanggal terpilih |
| 18 | Data diri | Data tubuh (berat, tinggi, usia, jenis kelamin, tingkat aktivitas), hari tersedia (hanya tampil; diubah di Rencana), kebutuhan harian, Keluar |

Alur utama:

- Pertama kali: Register, Onboarding, Program untukmu, Beranda.
- Latihan terjadwal: Beranda, Sesi latihan, Panduan kamera (pertama kali per gerakan), Kamera live, simpan set, kembali ke Sesi latihan (mode istirahat), ulang per set dan gerakan, Ringkasan sesi.
- Latihan bebas: Katalog, Detail gerakan, Mulai dengan kamera, Kamera live, Ringkasan sesi (sesi tanpa rencana).

Prioritas bila waktu mepet:

- Inti demo: halaman 1, 2, 3, 6, 9, 10, 12, 13, 14, 15 (tab Daftar), 17.
- Dipangkas lebih dulu: halaman 5, tab Grafik di halaman 15.

## 8. Gaya antarmuka

Terinspirasi aplikasi pelatihan olahraga premium (gaya Nike Training Club), tanpa logo atau aset merek: latar hitam pekat, teks putih, satu warna aksen hijau lime (`#C6FF00`) untuk angka penting dan tombol utama, judul huruf kapital tebal font condensed (Oswald), teks isi Inter, tombol pill lebar penuh, kartu besar tanpa bayangan. Thumbnail YouTube dipakai sebagai gambar kartu gerakan. Bahasa antarmuka: Indonesia.

## 9. Struktur folder Flutter (final, sudah dibuat)

```
lib/
├── main.dart
├── app.dart
│
├── core/
│   ├── api_client.dart
│   ├── token_storage.dart
│   ├── router.dart
│   ├── navigation.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── app_text.dart
│   │   └── app_colors.dart
│   ├── utils/
│   │   ├── body_calculator.dart
│   │   ├── format.dart
│   │   └── validators.dart
│   └── widgets/
│       ├── app_button.dart
│       ├── app_text_field.dart
│       ├── app_loading.dart
│       └── app_error.dart
│
├── features/
│   ├── auth/
│   │   ├── auth_repository.dart
│   │   ├── auth_provider.dart
│   │   ├── models/
│   │   │   └── user.dart
│   │   └── pages/
│   │       ├── auth_gate.dart
│   │       ├── login_page.dart
│   │       └── register_page.dart
│   │
│   ├── onboarding/
│   │   ├── onboarding_provider.dart
│   │   ├── pages/
│   │   │   └── onboarding_page.dart
│   │   └── widgets/
│   │       ├── goal_step.dart
│   │       ├── experience_step.dart
│   │       ├── schedule_step.dart
│   │       ├── body_data_step.dart
│   │       ├── option_card.dart
│   │       └── step_parts.dart
│   │
│   ├── home/
│   │   ├── home_provider.dart
│   │   ├── pages/
│   │   │   ├── home_page.dart
│   │   │   └── main_shell.dart
│   │   └── widgets/
│   │       ├── today_workout_card.dart
│   │       └── weekly_summary_card.dart
│   │
│   ├── exercises/
│   │   ├── exercise_repository.dart
│   │   ├── exercise_provider.dart
│   │   ├── models/
│   │   │   └── exercise.dart
│   │   ├── pages/
│   │   │   ├── exercise_catalog_page.dart
│   │   │   └── exercise_detail_page.dart
│   │   └── widgets/
│   │       ├── exercise_card.dart
│   │       ├── exercise_filter.dart
│   │       └── exercise_video.dart
│   │
│   ├── workout_plans/
│   │   ├── workout_plan_repository.dart
│   │   ├── workout_plan_provider.dart
│   │   ├── plan_edit_provider.dart
│   │   ├── progression_provider.dart
│   │   ├── models/
│   │   │   ├── workout_plan.dart
│   │   │   ├── progression_suggestion.dart
│   │   │   ├── plan_item.dart
│   │   │   ├── plan_schedule.dart
│   │   │   ├── plan_detail.dart
│   │   │   └── program_template.dart
│   │   ├── pages/
│   │   │   ├── workout_plan_page.dart
│   │   │   ├── program_recommendation_page.dart
│   │   │   ├── program_picker_page.dart
│   │   │   └── edit_plan_item_page.dart
│   │   └── widgets/
│   │       ├── plan_day_tab.dart
│   │       ├── plan_exercise_card.dart
│   │       ├── plan_item_form.dart
│   │       └── progression_card.dart
│   │
│   ├── workout_session/
│   │   ├── workout_session_repository.dart
│   │   ├── workout_session_provider.dart
│   │   ├── rest_timer_provider.dart
│   │   ├── voice_coach.dart
│   │   ├── models/
│   │   │   ├── workout_session.dart
│   │   │   ├── workout_set.dart
│   │   │   ├── set_result.dart
│   │   │   └── session_step.dart
│   │   ├── pages/
│   │   │   ├── workout_session_page.dart
│   │   │   └── session_summary_page.dart
│   │   └── widgets/
│   │       ├── session_exercise_card.dart
│   │       ├── rest_timer.dart
│   │       ├── next_exercise_list.dart
│   │       └── example_video.dart
│   │
│   ├── pose/
│   │   ├── engine/
│   │   │   ├── angle_calculator.dart
│   │   │   ├── rep_counter_engine.dart
│   │   │   └── form_score.dart
│   │   ├── services/
│   │   │   ├── camera_service.dart
│   │   │   └── pose_detector_service.dart
│   │   ├── pages/
│   │   │   ├── camera_guide_page.dart
│   │   │   └── live_camera_page.dart
│   │   └── widgets/
│   │       ├── pose_overlay.dart
│   │       ├── rep_counter_display.dart
│   │       └── form_score_display.dart
│   │
│   ├── history/
│   │   ├── history_repository.dart
│   │   ├── session_history_repository.dart
│   │   ├── history_provider.dart
│   │   ├── models/
│   │   │   ├── personal_record.dart
│   │   │   ├── weekly_stats.dart
│   │   │   ├── workout_calendar.dart
│   │   │   ├── history_list.dart
│   │   │   └── history_charts.dart
│   │   ├── pages/
│   │   │   ├── history_page.dart
│   │   │   └── session_detail_page.dart
│   │   └── widgets/
│   │       ├── history_list.dart
│   │       └── progress_chart.dart
│   │
│   └── profile/
│       ├── profile_repository.dart
│       ├── profile_provider.dart
│       ├── models/
│       │   ├── profile.dart
│       │   └── profile_overview.dart
│       └── pages/
│           ├── profile_page.dart
│           └── data_diri_page.dart
│
└── shared/
    ├── enums/
    │   ├── exercise_type.dart
    │   ├── exercise_kind.dart
    │   └── workout_level.dart
    └── widgets/
        ├── bottom_navigation_bar.dart
        ├── personal_record_card.dart
        └── empty_state.dart
```

Aturan struktur:

- Alur data searah: `pages/widgets -> provider -> repository -> core/api_client.dart -> Laravel API`. Layar tidak memanggil API langsung.
- `onboarding` tidak punya model dan repository sendiri. Datanya disimpan lewat `profile_repository.dart`.
- Kalender ada di `profile/pages/profile_page.dart` (`_CalendarCard`, `table_calendar`), bukan di `history`; `history` hanya tab Daftar dan Grafik. Rancangan awal menaruhnya di `profile/widgets/activity_calendar.dart`, tetapi widget Profil dibuat privat di `profile_page.dart`.
- `personal_record_card.dart` ada di `shared/widgets` (dipakai Beranda dan Riwayat).
- `pose/engine/` Dart murni dan punya unit test di `test/pose/` (`angle_calculator_test.dart`, `form_score_test.dart`, `rep_counter_engine_test.dart`, `form_checks_test.dart`), dijalankan dengan `flutter test test/pose`. Tes memakai import relatif ke `lib/`.
- Alamat API: emulator Android `http://10.0.2.2:8000/api`, HP fisik `http://IP-LAPTOP:8000/api` (server dengan `php artisan serve --host=0.0.0.0`).
- Android: `flutter_tts` butuh intent `android.intent.action.TTS_SERVICE` di blok `<queries>` pada `AndroidManifest.xml` (Android 11 ke atas). Bila suara Indonesia belum terpasang di mesin TTS HP, ucapan memakai bahasa bawaan mesin.
- Alternatif lewat USB atau wireless debugging: `adb reverse tcp:8000 tcp:8000`, lalu build tanpa `--dart-define` (bawaan `http://127.0.0.1:8000/api`). `adb reverse` hilang bila koneksi putus; bila ada dua entri perangkat, pakai `adb -s ALAMAT ...`.
- Catatan build Android (Windows): `compileSdk = 37` (diminta `permission_handler_android`), `isCoreLibraryDesugaringEnabled = true` dengan `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")` (diminta `flutter_local_notifications`), dan `kotlin.incremental=false` di `android/gradle.properties`. `GRADLE_USER_HOME` dan `TEMP` dialihkan ke D: karena disk C: sempit; SDK di `D:\Android\SDK`.

### Fondasi Flutter yang sudah ada

- **`core/api_client.dart`**: pembungkus Dio. Base URL dari `--dart-define=API_URL=...` (bawaan emulator `http://10.0.2.2:8000/api`). Header `Accept: application/json` dan `Authorization: Bearer <token>` dipasang otomatis dari `TokenStorage`. Method `get`, `post`, `put`, `delete` mengembalikan `res.data`. Semua error dibungkus `ApiException(message, statusCode, errors)`; pesan validasi 422 Laravel diambil dari `errors`. Respons 401 memanggil `onUnauthorized` (dipasang di `main.dart` ke `AuthProvider.expire`).
- **`core/token_storage.dart`**: token Sanctum di `flutter_secure_storage` (`read`, `save`, `clear`).
- **Auth**: `AuthProvider` (ChangeNotifier) punya status `unknown`, `unauthenticated`, `needsOnboarding`, `authenticated`. Setelah login atau register, status ditentukan dari `GET /api/profile` (`level` terisi berarti onboarding selesai). `AuthGate` (`features/auth/pages/auth_gate.dart`) memilih layar dari status itu, jadi navigasi Login, Onboarding, Beranda otomatis, termasuk saat logout atau token kedaluwarsa. `AuthRepository.isOnboarded()` menerima respons profil langsung atau `{profile: {...}}`.
- **`app.dart`** memasang `Provider<TokenStorage>`, `Provider<ApiClient>`, `ChangeNotifierProvider<AuthProvider>`. `home` adalah `AuthGate`. `core/router.dart` hanya berisi route named tambahan (saat ini `/register`).
- **Validator form** di `core/utils/validators.dart` (`required`, `email`, `password` min. 8, `match`, `number(label, min, max)`).
- **Widget dasar**: `AppButton` (ada status loading), `AppTextField` (label kapital di atas field, parameter `hint` dan `textInputAction`, field `surfaceHigh` tanpa border kecuali fokus lime atau error merah, ikon mata untuk sandi), `AppLoading`, `AppError`.
- **Tema** (`core/theme`): warna `black #000000`, `surface #111111`, `surfaceHigh #1C1C1E`, `border #2A2A2D`, `lime #C6FF00`, `textSecondary #9A9AA0`, `danger #FF5252`. Font dibundel di `assets/fonts/`: Oswald (judul, bobot 600 dan 700) dan Inter 18pt (teks isi, bobot 400 sampai 700), terdaftar di `pubspec.yaml`. `_head()` memakai Oswald w700 (sebelumnya salah memakai BarlowCondensed sehingga judul jatuh ke Inter). `displayMedium` berukuran 56 dipakai untuk judul halaman (MASUK, DAFTAR).
- `HomePage` masih placeholder (judul plus tombol logout).
- Layar mengambil `AuthProvider` lewat `context.watch` atau `context.read`. Layar tidak memanggil API langsung.
- **UI Login dan Register** (sesuai Stitch, latar `surface`): header LIFTLOG dengan titik lime dan "HOME WORKOUT TRACKER", kartu hero bergambar dengan overlay gelap (`assets/images/auth_login.jpg` dan `auth_register.jpg`, terdaftar lewat `assets/images/` di `pubspec.yaml`, fallback warna polos bila file tidak ada), judul MASUK atau DAFTAR, form, tombol pill lime, tautan pindah halaman, dan disclaimer "bukan aplikasi medis". `_Brand` dan `_Hero` saat ini private dan terduplikasi di `login_page.dart` dan `register_page.dart` (rencana: pindah ke `features/auth/widgets/` bila perlu).
- **Register**: tanpa kolom ulangi sandi (tidak ada di desain). `AuthProvider.register()` tetap menerima konfirmasi dan dipanggil dengan sandi yang sama dua kali, jadi API tidak berubah. Checkbox persetujuan wajib dicentang; bila tombol Daftar ditekan tanpa centang, muncul pesan merah dan border checkbox merah. Teks "Ketentuan & Privasi" hanya teks, belum ada halamannya.
- **Onboarding** (4 langkah sesuai Stitch: Tujuan, Pengalaman, Frekuensi & Hari, Data tubuh): `OnboardingProvider` menahan seluruh jawaban dan `step`; `onboarding_page.dart` berisi header stepper, tombol LANJUT atau SELESAI, dan footer; tiap langkah ada di `widgets/*_step.dart`, kartu pilihan di `option_card.dart`, bagian bersama di `step_parts.dart`. Tidak ada pilihan awal; LANJUT atau SELESAI nonaktif sampai langkah itu valid. Hari latihan wajib 2-4. Rentang data tubuh harus sama dengan validasi server: berat 20-300 kg, tinggi 100-250 cm, usia 13-100. Nilai ke API: `goal` (`muscle`, `stamina`, `general`), `experience` dan `frequency` 0-2, `activity_level` (`sedentary`, `light`, `moderate`, `active`), `gender` (`male`, `female`). Gambar hero langkah 1: `assets/images/onboarding_goal.jpg` (dumbbell, fallback warna polos). Desain diubah dari Stitch: barbel diganti dumbbell, "BMR Presisi" jadi "Untuk rumus BMR", info "bukan saran medis", badge "Terkunci" dan "Rekomendasi Optimal" tidak dibuat.
- **Alur SELESAI**: `PUT /api/profile`, lalu membuka `ProgramRecommendationPage(weekdays)`. Di sana PAKAI PROGRAM INI memanggil `POST /workout-plans/generate`, lalu `AuthProvider.refreshStatus()`, lalu `popUntil` halaman pertama, dan `AuthGate` pindah ke Beranda. Celah: bila aplikasi ditutup setelah `PUT /profile` dan sebelum program dipakai, pengguna masuk Beranda tanpa rencana (Beranda perlu tampilan "belum ada rencana").
- **Program untukmu dan Pilih program**: `WorkoutPlanProvider` (dipasang di dalam halaman; pindahkan ke `app.dart` saat halaman Rencana dibuat) menyimpan template terpilih, `match`, dan daftar template. Durasi sesi adalah perkiraan 2,5 menit per set (tidak ada kolom durasi). Judul sesi ("FULL BODY", "KAKI & INTI") diturunkan dari nama gerakan di `models/program_template.dart`. Dari desain Stitch dibuang: ikon profil, header Langkah 4/4, "Edisi 2025.1", dan klaim kalibrasi AI; kartu "Target 4 minggu pertama" diganti "Target awal" (aturan progresi: skor form >= 80% dan target tercapai 2 sesi berturut-turut). Aset `assets/images/program_hero.jpg` (fallback warna polos).
- **Kerangka tab**: `MainShell` (`IndexedStack` + `AppBottomNav`) menggantikan `HomePage` di `AuthGate` untuk status `authenticated`. Tab Latihan dan Aktivitas (Riwayat) sudah terpasang, Profil masih placeholder (tombol KELUAR sementara ada di sana). `MainShell` menaikkan `refreshKey` tiap tab Aktivitas dibuka supaya `HistoryPage` memuat ulang (`IndexedStack` tidak membangun ulang halaman). `HomePage` menerima `onFreeWorkout` (pindah ke tab Latihan) dan `onOpenProfile` (pindah ke tab Profil).
- **Profil (17)**: `ProfilePage` memakai `ProfileProvider` (`ProfileRepository` dan `HistoryRepository`). Memuat `GET /profile` (wajib), `GET /profile/overview` dan `GET /workout-sessions/calendar` (opsional, gagal diam-diam). Isi: header (inisial, nama, level, "Bergabung"); tiga kartu (sesi bulan ini dan target, streak aktif dan terbaik, skor form bulan ini dengan label Valid atau Perhatian; selalu bulan berjalan walau kalender dipindah); kalender `table_calendar` dengan header buatan sendiri (panah atau geser untuk pindah bulan; status hari dihitung di `CalendarDay.statusAt`: lime penuh = latihan selesai, abu terang = selesai dengan skor < 0,8 pada hari terjadwal, ring lime = terjadwal, ring abu bercoret = terjadwal yang terlewat, titik lime = sesi di hari tak terjadwal); daftar sesi pada tanggal terpilih (ketuk membuka Detail sesi); kartu sesi terakhir (skor form di kanan, sejajar judul); tile Perbarui program latihan, Data diri, dan Keluar (dengan konfirmasi). Dimuat ulang lewat `refreshKey` saat tab Profil dibuka. `workout_calendar.dart` semula file kosong; kontrak kalender mengikuti aturan di atas (`terjadwal`, `jumlah_sesi`, `skor_form`) ditambah `sessions`. Dari Stitch dibuang: ID `#LFL-...`, "Engine status / latency", "Tentang aplikasi", dan kata "terverifikasi".
- **Data diri (18)**: `DataDiriPage` menerima `Profile` dan callback `onSave` (`ProfileProvider.saveBody`, `PUT /profile` hanya data tubuh; `ProfileController` memakai `sometimes` sehingga pembaruan parsial aman). Field: berat (20-300), tinggi (100-250), usia (13-100), jenis kelamin, tingkat aktivitas (sedentari, ringan, sedang, tinggi; label sama dengan onboarding). "Hari tersedia" hanya menampilkan `training_days_count` dan membuka Rencana (hari diubah di sana). Kebutuhan harian dihitung langsung dengan `BodyCalculator` (TDEE, BMR, protein 1,6 g/kg; perkiraan, bukan saran medis). `Profile` kini memuat `trainingDaysCount` dan `activityLevel` (dibalik dari `activity_factor`). Beranda tidak ikut memuat ulang otomatis setelah data diri diubah (tarik layar ke bawah).
- **Rencana latihan (7) dan Edit item (8)**: `WorkoutPlanPage` dengan `PlanEditProvider` (rencana aktif dimuat lewat `/workout-plans/today` lalu `/workout-plans/{id}`). Isi: nama, chip 7 hari (hari terjadwal berwarna), Ubah hari (bottom sheet, harus tepat `days_per_week` hari), tab Hari 1..N, ringkasan hari (judul dari `planDayTitle`, perkiraan menit dari `ProgramTemplate.minutesForSets`, jumlah gerakan, nama hari), daftar gerakan yang bisa digeser (`ReorderableListView` dengan pegangan; urutan langsung berubah lalu disimpan lewat `PUT .../days/{day}/order`, kembali ke urutan server bila gagal), baris "Istirahat antar gerakan" di antara dua gerakan (mengubah `rest_after_seconds` gerakan di atasnya dan ikut berpindah bersama gerakan itu), Tambah gerakan (pilih dari katalog, gerakan yang sudah ada di hari itu disembunyikan; setelah ditambah halaman Edit terbuka), Ganti dan Buat ulang rekomendasi. Ganti program dan Buat ulang rekomendasi membuka `ProgramRecommendationPage(weekdays: hari rencana sekarang)` setelah dialog konfirmasi (rencana lama beserta ubahannya diganti, riwayat sesi tetap; alur onboarding memakai `popUntil(isFirst)` sehingga halaman Rencana ikut tertutup, lalu Profil dimuat ulang). Edit item: set 1-10, repetisi 1-100 atau durasi 5-600 detik (kelipatan 5), beban hanya dumbbell (bodyweight terkunci), istirahat antar set (30, 60, 90, 120, 180 detik), petunjuk kamera, hapus (item terakhir sebuah hari tidak bisa dihapus). Dari Stitch dibuang: badge "Fase beban", "Kalibrasi AI form realtime", Tempo, Kesulitan, dan kartu "Kalibrasi sensor AI".
- **Riwayat (15)**: `HistoryPage` memakai `HistoryProvider` dan `SessionHistoryRepository` (`history_repository.dart` yang lama tetap dipakai Beranda; keduanya bisa digabung nanti). `list` wajib, `charts` opsional (gagal diam-diam). Isi: kartu ringkasan bulan berjalan; tab Daftar dikelompokkan per minggu ("Minggu ini", "Minggu lalu", lalu rentang tanggal) dengan kartu tanggal, judul ("Rencana · Hari N", nama gerakan, atau "Latihan bebas"), skor form, rep valid, nama gerakan, dan menit; tab Grafik. Grafik mengikuti Stitch, bukan rencana awal "per gerakan, personal record": tren skor form per sesi (satu batang = satu sesi, maksimal 12 sesi terakhir dalam 30 hari; garis dasar lime bila skor >= 0,8, merah bila di bawahnya; tanggal hanya awal dan akhir; ketuk batang memunculkan panel sesi, ketuk panel membuka Detail sesi) dan distribusi beban otot. Dari Stitch dibuang: "Log biomekanik · Terkalibrasi AI" dan chip "PR ..." di kartu daftar (rekor sudah tampil di Ringkasan sesi dan Beranda; menghitungnya untuk banyak sesi sekaligus boros query). Grafik sengaja dibatasi 12 sesi terakhir (lebih rapi dan angka skor tetap terbaca); judul "Tren skor form (sesi terakhir)" dan angka AVG dihitung dari sesi yang tampil. Backend tetap mengirim seluruh sesi 30 hari.
- **Detail sesi (16)**: `SessionDetailPage.open(context, id)` mengembalikan `true` bila sesi diubah atau dihapus (Riwayat memuat ulang). Isi: tanggal, rencana dan hari, chip total rep, skor form, status; telemetri (volume, skor form, rata-rata istirahat); blok per gerakan yang bisa dibuka (set, rep, skor, istirahat sebelum set, beban); koreksi beban per gerakan dumbbell (stepper 1 kg, ditulis ke semua set gerakan itu lewat `PUT /workout-sets/{id}`); catatan sesi (`PUT /workout-sessions/{id}`); kartu "% sesuai rencana" (`target_percent`); simpan perubahan; hapus sesi dengan konfirmasi. Hasil kamera (rep dan skor) tidak bisa diedit. Dari Stitch dibuang: badge "Arsip sesi", banner foto "Telemetri harian / 120 FPS", "Akurasi AI" (diganti skor form), dan kartu "Status disiplin" berfoto (diganti persentase sesuai rencana).
- **Beranda** (`HomeProvider` dipasang di `HomePage`): `today` wajib, sedangkan profil (untuk kebutuhan harian), `stats/weekly`, dan `personal-records` bersifat opsional (gagal diam-diam, bagian itu kosong). Tiga kondisi kartu atas: sesi selesai (bila `today.session` ada), terjadwal, istirahat. Bagian dari "Ringkasan minggu ini" ke bawah sama untuk semua kondisi: ringkasan (SESI, REP VALID, SKOR FORM; "–" bila belum ada data), kartu rekor (tersembunyi bila tidak ada atau lebih dari 7 hari), kebutuhan harian. Dari desain Stitch diubah: label "Siklus 2 · W4" jadi rentang tanggal minggu ini; judul kebutuhan harian tidak memerintah; "Target energi" jadi "Energi (TDEE)"; "Intensitas sedang", "+3% vs rata-rata", dan klaim kalibrasi AI dibuang. Tombol Mulai sesi membuka Sesi latihan (`WorkoutSessionPage.openToday`) lalu memuat ulang `HomeProvider`; Lihat detail sesi sementara menampilkan snackbar. Aset `assets/images/home_rest.jpg` (fallback warna polos). Ikon profil dan chip streak di header selalu tampil.
- **Kebutuhan harian dihitung di Flutter** (`core/utils/body_calculator.dart`): Mifflin-St Jeor, TDEE = BMR x `activity_factor`, protein 1,6 g per kg. Data dari `GET /profile` lewat `Profile.needs` (null bila data tubuh belum lengkap).
- **Katalog dan Detail gerakan** (`ExerciseProvider` dipasang di `ExerciseCatalogPage`, dimuat sekali dan dijaga `IndexedStack`): `GET /exercises` sudah membawa semua kolom, jadi `ExerciseDetailPage` menerima objek `Exercise` langsung tanpa panggilan API kedua. Katalog: header LIFTLOG dengan ikon profil (membuka tab Profil), judul, filter Semua, Bodyweight, Dumbbell dengan hitungan, dan grid dua kolom (`mainAxisExtent` 244). Detail: tanpa ikon profil (sub-halaman); video, nama, badge tipe dan kamera, kotak Target otot, Jenis, Alat, petunjuk sudut kamera (teks dari `camera_position`; angka jarak 2-2,5 meter berasal dari mock Stitch), langkah, kesalahan umum, dan tombol tetap "Mulai dengan kamera". Dari desain Stitch dibuang: klaim "terkalibrasi AI", bar "60 FPS / HD", label di atas video, kotak Tempo dan Level, dan gerakan contoh yang bukan bagian dari 8 gerakan.
- **Mesin pose** (`pose/engine`, Dart murni): `AngleCalculator.degrees` (sudut 2D di titik tengah, NaN bila degenerate) dan `leftIsBetter` (pilih sisi dari rata-rata `likelihood`); `computeFormScore` dan `formLevel` (>= 0,8 valid); `RepCounterEngine` dengan `EngineConfig`. Tiga mode: `zone` (dua zona sudut; zona awal = zona pertama yang tercapai; rep valid bila zona lawan tercapai lalu kembali, "kurang" bila kembali tanpa mencapainya), `baselineDelta` (crunch: baseline dari 15 frame pertama; valid bila sudut turun >= `lower_angle`, kembali bila selisih <= `upper_angle`) dan `durationRange` (plank: timer hanya saat sudut di rentang; selisih waktu antar frame dibatasi 1 detik). Penghalus EMA (`smoothingAlpha` 0,5) dan abaikan getaran: gerak keluar zona awal baru dihitung "kurang" bila menempuh >= 25% lebar rentang. `EngineConfig.fromExercise` memilih mode dari `kind` dan nama; crunch dikenali dari namanya karena tabel `exercises` belum punya kolom mode. Semua ambang adalah tebakan awal yang dikalibrasi di HP nyata. Estimasi pose memakai model pretrained ML Kit (BlazePose); penghitungan rep dan skor form berbasis aturan sudut, bukan model belajar.

- **Panduan kamera, Kamera live, Sesi latihan (halaman 11-13)**:
  - Pintu masuk: `WorkoutSessionPage.openToday(context, TodayWorkout)` (terjadwal, dari Beranda) dan `openFree(context, Exercise)` (latihan bebas dari tombol Mulai dengan kamera di Detail gerakan: satu gerakan, 3 set, istirahat 60 detik bodyweight atau 90 dumbbell, `workout_plan_id` kosong). `PlanItem` sekarang membawa `exerciseId` dan objek `exercise` penuh; `SessionStep` membungkus satu gerakan di sesi.
  - `WorkoutSessionProvider` dibuat di dalam halaman. Progres (gerakan dan set keberapa) dihitung dari set tersimpan, jadi sesi yang dilanjutkan (server mengembalikan sesi belum selesai hari ini) kembali ke posisi terakhir. `RestTimerProvider` menyimpan waktu selesai dan menghitung sisa tiap tick.
  - Alur set: Panduan kamera (sekali per gerakan selama aplikasi terbuka) mengembalikan `true` bila MULAI REKAM ditekan, lalu `LiveCameraPage` mengembalikan `SetResult` lewat `Navigator.pop` tanpa memanggil API (hanya bila SIMPAN SET ditekan; tombol tutup membuang set, dengan konfirmasi bila sudah ada rep), lalu halaman Sesi menyimpan lewat repository dan memulai timer istirahat. Set terakhir menutup sesi lewat `PUT .../finish`; sesi tanpa set dibuang lewat `DELETE` saat keluar.
  - Pose: `CameraService` memakai **kamera depan** secara bawaan (cadangan: kamera lain), format NV21. `PoseDetectorService` mengubah `CameraImage` menjadi `InputImage` ML Kit; `JointTracker` membaca tiga sendi generik (`joint_a/b/c`, sisi kiri atau kanan dipilih dari likelihood) menjadi satu sudut dari koordinat piksel. Overlay dicerminkan (`mirror`) untuk kamera depan. Bila likelihood sendi < 0,5, rep tidak dihitung. Deteksi dijeda saat bottom sheet "Lihat contoh" terbuka.
  - Pemeriksaan form: `Exercise.formChecks` (`FormCheckSpec`) dibaca dari `form_checks`; `JointTracker.angleOf` menghitung sudut tiap pemeriksaan; `RepCounterEngine.update(angle, checkAngles: ...)` menurunkan rep valid menjadi kurang bila dilanggar dan mengisi `lastFaultCue`. Kamera live menampilkan cue di chip dan mengucapkannya, plus teks sudut debug di build debug.
  - Catatan uji: rep yang benar tetapi tidak terhitung terjadi saat kamera menghadap cahaya dari belakang (backlight), karena sendi tidak terbaca (likelihood < 0,5); uji ulang dengan cahaya dari depan atau samping. Dari desain Stitch dibuang: BPM, "Kedalaman paralel/98%", "Tempo", poin "PTS", dan tombol "Catat manual (tanpa kamera)" (scope: tidak ada gerakan manual). Judul app bar "Panduan kamera squat" di halaman Sesi diganti "SESI LATIHAN".
  - Suara: `VoiceCoach` (singleton, `ChangeNotifier`) di `workout_session/voice_coach.dart` membungkus `flutter_tts`. Tombol speaker di header Sesi latihan menjadi mute (status bertahan selama aplikasi terbuka, belum disimpan permanen). Kamera live memanggil `_speak` tiap rep; Sesi latihan memanggil `restStart` setelah set disimpan, `sessionDone` saat sesi ditutup, dan `RestTimerProvider.onFinished` memanggil `restEnd`.
  - Ringkasan sesi (14): `SessionSummaryPage` dibuka dari `_finish` di halaman Sesi (menggantikan dialog sementara) dengan `WorkoutSession` hasil `finish`; tombol X atau SELESAI menutupnya, lalu halaman Sesi ikut menutup (hasil `true`, Beranda memuat ulang). Isi: rep valid dan persentase target, skor form (Valid >= 0,8, Perhatian), kartu PR BARU (maks. 3, dibuat lokal dari `summary.records`), ringkasan per gerakan (`ExerciseSummary`; skor form per gerakan bila ada), telemetri (durasi, total set, rata-rata istirahat), baris "Tersimpan · Sesi #id". Model `ExerciseSummary` dan `SessionRecord` ada di `models/workout_session.dart`. Dari desain Stitch dibuang: kalori (scope: tanpa pelacak kalori), akurasi, deviasi biomekanik, label form per gerakan, "AI terverifikasi", Bagikan, dan "Sync otomatis". LIHAT RIWAYAT sementara menampilkan snackbar sampai halaman 15 dibuat.
  - Notifikasi lokal istirahat belum dibuat.

### Acuan UI: desain Stitch

Setiap layar dibangun mengikuti **screenshot desain Stitch** milik pemilik proyek (gaya Nike Training Club). Sebelum menulis UI sebuah halaman, minta screenshot desain halaman itu dan sesuaikan tata letak, warna, dan teks. Isi desain yang bertentangan dengan scope atau PRD (misalnya barbel, kabel, atau satuan kg untuk gerakan bodyweight) **diganti mengikuti dokumen ini**, bukan desainnya. Pemisahan lapisan tetap: UI di `pages/` dan `widgets/`, logika di `*_provider.dart`.

## 10. Di luar scope (pengembangan lanjutan, jangan dikerjakan sekarang)

- Evaluasi berkala tiap 4 minggu atau 12 sesi (naik level, deload, ganti gerakan stagnan, tabel `program_evaluations`).
- Riwayat jadwal per rencana beserta rentang tanggal (agar kalender tanggal lampau akurat setelah rencana diganti).
- Tambahan gerakan kamera: lunge, glute bridge, dumbbell shoulder press.
- Tes level lewat kamera (push-up dan squat 60 detik).
- Lupa kata sandi (reset sandi lewat email), halaman Ketentuan & Privasi, dan kartu "Sesi terakhir" di Login (ada di desain Stitch, dibuang karena belum ada data sebelum login).

## 11. Kriteria sukses (untuk pengujian dan artikel)

- Akurasi hitung rep >= 90% dibanding hitung manual (20 rep per gerakan x 8 gerakan). Bila lateral raise atau front raise di bawah target, dibahas sebagai keterbatasan atau diganti. Untuk uji akurasi, lakukan rep dengan form benar sehingga `valid_reps` sebanding dengan hitungan manual; `total_reps` mengukur deteksi siklus.
- Deteksi kesalahan form: dari rep yang sengaja salah (mis. pinggul turun saat push-up), catat berapa yang ditandai "kurang", dilaporkan per gerakan.
- Skor SUS >= 68 dari 10-20 responden.
- Semua fitur wajib berfungsi end-to-end (Flutter, API, database).

## 12. Timeline 6 minggu

| Minggu | Target |
|---|---|
| 1 | Setup, auth, onboarding, seeder gerakan, kumpulkan 8 video YouTube, wireframe |
| 2 | API dan UI katalog, detail gerakan, rencana latihan, sesi, set, riwayat |
| 3 | Profil, kalkulator kebutuhan tubuh, level, saran progresi, template program, jadwal, timer istirahat |
| 4 | Pose detection: mesin hitung rep dan squat, panduan kamera |
| 5 | Gerakan lain, skor form, simpan ke API, kalender, grafik |
| 6 | Pengujian (akurasi dan SUS), polishing, laporan artikel JSI, latihan demo |

## 13. Aturan untuk AI yang membaca dokumen ini

- Jangan menambah fitur, gerakan, atau alat di luar scope bagian 2.
- Ikuti konvensi bagian 3: nama Inggris di kode dan database, UI bahasa Indonesia.
- Jangan mengubah nama tabel atau kolom tanpa meminta persetujuan pemilik proyek.
- Hasil kamera (`valid_reps`, `total_reps`, `form_score`) tidak boleh bisa diedit lewat API.
- Jangan mengusulkan paket besar (get_it, go_router, bloc) atau lapisan domain tanpa diminta.
- Bila instruksi pemilik proyek berbeda dari dokumen ini, ikuti instruksi pemilik dan sarankan memperbarui dokumen.
- Tulis kode lengkap yang bisa langsung dijalankan, ringkas, dan beri tahu file mana yang diubah.
- Bila ragu soal scope, tanyakan dulu.
- `youtube_id` sudah ditetapkan di seeder. Jangan mengganti video atau paket pemutar tanpa diminta.

## 14. Status pengerjaan

Backend (`liftlog-api`):

- [x] Proyek Laravel dibuat, database `liftlog` terhubung (TablePlus)
- [x] Migration seluruh tabel dan `php artisan migrate` berhasil (catatan: migration `profiles` sempat berupa stub tanpa `user_id` dan sudah diisi lengkap; kolom tabel lain belum diverifikasi, jalankan `migrate:fresh --seed` bila skema berubah)
- [x] Model dan relasi (`$guarded`, `$casts`, hasMany, belongsTo)
- [x] `GET /api/exercises` dan `GET /api/exercises/{id}` (katalog, filter `type`)
- [x] Seeder `ExerciseSeeder` (8 gerakan, konfigurasi sendi, `youtube_id` dan `video_source` terisi semua)
- [x] Seeder `ProgramTemplateSeeder` (9 template, idempoten; goal stamina belum ada template)
- [x] Auth: register, login, logout (Sanctum), buat `profiles` kosong saat register dibungkus `DB::transaction` (register diuji end-to-end lewat aplikasi)
- [x] Profil (`GET/PUT /api/profile`), `level` dihitung server dari `experience + frequency`, `activity_level` menjadi `activity_factor`, `training_weekdays` menjadi `training_days_count` (diuji lewat onboarding)
- [x] Template, rekomendasi (`TemplateRecommender`), dan `POST /workout-plans/generate` (diuji dari aplikasi)
- [x] Rencana: `GET /workout-plans`, `GET /workout-plans/{id}`, `GET /workout-plans/today`
- [x] Rencana: ubah jadwal, CRUD item, urutan gerakan (`reorder`), dan kolom `plan_items.rest_after_seconds` (migration); `PUT` dan `DELETE /workout-plans/{id}` sengaja tidak dibuat
- [x] Sesi dan set: `/workout-sessions` (index, show, store, update catatan, finish, destroy), `/workout-sessions/{id}/sets`, `PUT /workout-sets/{id}` (hanya `weight_kg`); `today` membawa `session`
- [x] Personal record (`GET /personal-records`) dan `summary` sesi diperluas (`PersonalRecordService`, `SessionSummaryService`, `PersonalRecordController`)
- [x] Migration `form_checks` pada `exercises` dan `ExerciseFormChecksSeeder` (ambang tebakan awal, belum dikalibrasi)
- [x] `GET /stats/weekly` (`StatsController`), `GET /history/charts` (`HistoryController`), dan `GET /workout-sessions` diperluas untuk Riwayat
- [x] Kalender (`GET /workout-sessions/calendar`), `GET /profile/overview`, dan `StreakService`
- [x] `GET /workout-plans/{id}/progression` dan `ProgressionService` (`ProgressionController`); 16 tes PHPUnit lulus di sandbox, `php artisan test` di proyek belum dikonfirmasi; controller belum punya tes otomatis
- [ ] `GET /exercises/{id}/progress` (belum dibuat; belum ada halaman yang memakainya)

Frontend (`liftlog_app`):

- [x] Struktur folder dan file kosong dibuat (bagian 9)
- [x] Dependensi di `pubspec.yaml`, izin kamera dan internet di `AndroidManifest.xml`, `minSdk` dicek
- [x] Tema (`core/theme`), font aset (Oswald, Inter), `api_client.dart`, `token_storage.dart`, `router.dart`
- [x] Auth Flutter: model, repository, provider, `AuthGate`, login, register (UI sudah sesuai desain Stitch, termasuk checkbox persetujuan; register sudah diuji dengan API)
- [x] Katalog dan detail gerakan (tab Latihan terpasang di `MainShell`; tombol Mulai dengan kamera membuka Sesi latihan untuk latihan bebas)
- [x] Onboarding 4 langkah, tersimpan lewat `PUT /api/profile`
- [x] Program untukmu dan Pilih program (rekomendasi, pilih template, buat rencana)
- [x] Beranda (UI tiga kondisi dan kerangka tab; `/stats/weekly`, rekor, dan kondisi sudah latihan sudah punya endpoint)
- [x] `pose/engine` (Dart murni) dan unit test ditulis; hasil `flutter test test/pose` belum dikonfirmasi
- [x] Panduan kamera, Kamera live (kamera depan bawaan), Sesi latihan beserta mode istirahat; app sudah terpasang dan diuji di HP Android (alur kamera, hitung rep, simpan set, dan suara berjalan baik; angka akurasi rep belum dicatat; notifikasi lokal istirahat belum)
- [x] Voice coach (`flutter_tts`): hitung rep, semangat di tengah dan akhir, ucapan istirahat; tombol mute di header Sesi latihan
- [x] Ringkasan sesi (14) diuji di HP (setelah perbaikan `IntrinsicHeight` pada baris kartu atas)
- [x] Pemeriksaan form tambahan di engine, `Exercise.formChecks`, dan Kamera live (cue di chip dan suara, teks debug); `form_checks_test.dart` ditulis, hasilnya belum dikonfirmasi; ambang belum dikalibrasi di HP
- [x] Riwayat (15) dan Detail sesi (16), diuji di HP (tab Grafik bisa diketuk ke detail sesi)
- [x] Profil (17) dengan kalender, Data diri (18), Rencana latihan (7), dan Edit item (8): diuji di HP
- [x] Urutan gerakan (geser), istirahat antar gerakan, mulai set otomatis setelah istirahat, dan Ganti program dari Rencana: ditulis, belum dikonfirmasi diuji
- [x] Kartu "Saran progresi" di Ringkasan sesi (model, `ProgressionProvider`, `ProgressionCard`, `WorkoutPlanRepository.progression`): kartu sudah tampil di HP dengan status "data belum cukup"; tombol Terapkan belum diuji (butuh 2 sesi pada hari rencana yang sama); filter `day_number` (agar gerakan yang sama di hari lain tidak tampil dobel) ditulis, belum dikonfirmasi
- [x] Perbaikan UI, ditulis dan belum dikonfirmasi diuji: Data diri (kartu Usia dan Jenis kelamin sama tinggi), Detail sesi (telemetri 5 kartu bisa digeser dan sama tinggi, judul gerakan 2 baris), Aktivitas (susunan kartu sesi), Profil (overflow kartu Skor form), Beranda (Lihat detail sesi membuka Detail sesi), Ringkasan sesi (angka Skor form `FittedBox`, tombol Lihat riwayat pindah ke tab Aktivitas lewat `tabRequest` di `core/navigation.dart`)
- [ ] Notifikasi lokal istirahat

Dokumen lain:

- [x] PRD (Claude Doc "PRD Ringan LiftLog (Revisi 3)", sudah memuat peta halaman, jadwal, dan pemetaan nama Inggris)
- [x] ERD (kode Mermaid di bagian 4)
- [ ] Wireframe Stitch (gaya Nike Training Club)
- [ ] Draft artikel ilmiah JSI (8-12 halaman, menunggu template; dilanjutkan di percakapan baru)

Berikutnya (serah terima ke percakapan baru):

- Artikel ilmiah JSI: belum dimulai. Bahan yang sudah ada: kriteria sukses (bagian 11), arsitektur dan alur data (bagian 3 sampai 9), pemeriksaan form tambahan dan keterbatasan kamera 2D (bagian 5), rumus kebutuhan harian, serta hasil uji di HP.
- Data yang masih perlu diambil untuk artikel: akurasi hitung rep per gerakan (20 rep x 8 gerakan, bandingkan hitungan manual), uji deteksi kesalahan form (rep sengaja salah), kalibrasi ambang `form_checks` dan `lower_angle` atau `upper_angle` di HP, dan skor SUS dari 10-20 responden. Angka-angka ini belum tercatat.
- Saran progresi: uji tombol Terapkan setelah ada 2 sesi pada hari rencana yang sama. Tahap B (level naik otomatis) belum diputuskan; disarankan tidak dikerjakan karena di luar scope (bagian 10) dan butuh penanda tambahan di skema.
- Teknis yang tertunda: `GET /exercises/{id}/progress` (cocok untuk Detail gerakan), notifikasi lokal saat istirahat habis, Beranda belum memuat ulang otomatis setelah rencana atau data diri diubah, wireframe Stitch.

> Perbarui bagian 14 setiap satu fitur selesai.