# Instruksi Copilot Agent — Fondasi dan F01 SakuKu

Dokumen ini adalah instruksi kerja untuk Copilot Agent di VS Code. Letakkan file ini di root repo `D:\SakuKu\SakuKu`, buka root tersebut sebagai workspace, lalu gunakan prompt siap salin di bawah.

Tujuan dokumen ini adalah menyelesaikan fondasi SakuKu dan F01 Registrasi & Login secara bertahap dan terverifikasi, tanpa melompat ke fitur lain sebelum gerbang tiap stage lolos.

---

## Prompt Siap Salin untuk Copilot Agent

```text
Baca file INSTRUKSI_COPILOT_FONDASI_DAN_F01_SAKUKU.md sampai selesai, lalu kerjakan HANYA Stage 1.

Aturan wajib:
1. Kerjakan langsung di workspace, bukan hanya memberi saran atau contoh kode.
2. Jangan melompat ke stage berikutnya sebelum gerbang stage ini terbukti lolos.
3. Jangan mengerjakan Firebase, F01-F15, A01-A12, atau mengubah aplikasi Flutter pada Stage 1.
4. Jangan membaca untuk menampilkan, mengubah nilai, atau meng-commit backend/.env dan kredensial apa pun.
5. Jangan menimpa perubahan pengguna atau anggota lain. Periksa git status sebelum mengubah file.
6. Jalankan seluruh perintah verifikasi stage ini dan laporkan hasilnya apa adanya.
7. Jika seluruh gerbang stage terbukti terpenuhi, buat commit sendiri dan push branch `feature/fondasi-sakuku` ke GitHub. Jika gerbang belum terpenuhi, jangan commit/push. Berhenti setelah laporan stage selesai dan jangan lanjut stage berikutnya sebelum Reski menyetujui.
8. Jika kondisi repo tidak sesuai dokumen, laporkan perbedaannya dan jangan membongkar proyek atau menebak keputusan baru.
```

Untuk stage berikutnya, ganti `Stage 1` pada prompt dengan nomor stage yang akan dikerjakan, hanya setelah Reski menyatakan gerbang stage sebelumnya lolos.

---

## 1. Kondisi Awal yang Sudah Terbukti

Kondisi berikut sudah diverifikasi Reski pada 21 Desember 2026:

- Root proyek lokal adalah `D:\SakuKu\SakuKu`.
- Repo GitHub adalah `reskisin65-ship-it/SakuKu`.
- Branch `main` sudah ter-push dan working tree bersih sebelum instruksi ini dijalankan.
- Folder `backend/` berisi Laravel Framework 13.48.0.
- PHP terminal adalah PHP 8.4.29 dari Laragon.
- Backend sudah tersambung ke MySQL lokal database `sakuku`.
- Migrasi bawaan Laravel untuk `users`, `cache`, dan `jobs` sudah berstatus `Ran` di MySQL.
- Folder `mobile/` berisi proyek Flutter `sakuku` dengan org `com.sakuku`.
- `flutter analyze` bersih dengan hasil `No issues found`.
- `backend/.env` berisi password MySQL lokal dan tidak ikut ter-commit.
- Hanya `backend/.env.example` yang boleh masuk repo sebagai contoh konfigurasi.

Jika salah satu kondisi di atas tidak ditemukan, catat perbedaan tersebut pada laporan Stage 1. Jangan membuat ulang Laravel atau Flutter dan jangan mengganti database.

---

## 2. Keputusan Teknis yang Dikunci

| Bagian | Keputusan |
|---|---|
| Nama aplikasi | SakuKu |
| Backend | Laravel 13, PHP 8.3 atau lebih baru |
| Database server | MySQL |
| Nama database lokal | `sakuku` |
| Aplikasi mobile | Flutter di `mobile/` |
| Basis endpoint | `/api/v1` |
| Token sesi API | Laravel Sanctum |
| Autentikasi pengguna nanti | Firebase Authentication email/password dan Google Sign-In |
| Format field JSON | `snake_case` |
| Format tanggal/waktu API | ISO 8601 |
| Nominal uang API | Angka, bukan teks berformat mata uang |

Keputusan yang tidak boleh diubah sepihak:

- Jangan mengganti MySQL ke database lain.
- Jangan mengganti Sanctum dengan JWT atau token buatan sendiri.
- Jangan membuat login password lokal sebagai pengganti Firebase.
- Jangan mengubah nama tabel dan field inti pada dokumen ini.
- Jangan memindahkan backend atau Flutter dari struktur `backend/` dan `mobile/`.

---

## 3. Ruang Lingkup Seluruh Dokumen

Dokumen ini dibagi menjadi enam stage:

1. **Stage 1 — API, Health Check, dan Kontrak Respons**
2. **Stage 2 — Skema Database Inti dan Seeder**
3. **Stage 3 — Middleware Akses dan Pengujian Keamanan Dasar**
4. **Stage 4 — Backend F01: Firebase Authentication**
5. **Stage 5 — Fondasi Flutter dan Layar F01**
6. **Stage 6 — Dokumentasi, Verifikasi Akhir, dan Serah Terima**

Yang dikerjakan:

- Mengaktifkan API Laravel dan Sanctum.
- Membuat endpoint `GET /api/v1/health`.
- Mengunci format respons sukses dan error.
- Membuat migration, model, relasi, factory/seeder yang diperlukan untuk tabel inti.
- Menyiapkan middleware pengguna aktif dan Admin.
- Membuat pengujian otomatis fondasi.
- Menulis dokumentasi API dan README.
- Membuktikan database dapat dibuat ulang dari kosong pada lingkungan pengembangan lokal.
- Memverifikasi Firebase ID Token di backend dan memetakan pengguna ke MySQL.
- Menerbitkan token sesi Sanctum, menyediakan endpoint pengguna saat ini, dan logout.
- Menyiapkan fondasi Flutter, API client, penyimpanan sesi aman, serta layar registrasi/login email-password dan Google Sign-In.

Yang belum dikerjakan:

- F02–F15.
- A01–A12.
- Firebase Cloud Messaging.
- SQLite offline dan sinkronisasi.
- Upload foto struk.
- Dashboard, dompet, transaksi, anggaran, ekspor, dan fitur Admin.

Migration tabel inti boleh dibuat sekarang sebagai fondasi bersama, tetapi endpoint dan layar fiturnya belum boleh dibuat.

---

## 4. Aturan Kerja Wajib

1. Kerjakan satu stage dalam satu sesi Copilot.
2. Periksa `git status --short` dan branch aktif sebelum mengubah file.
3. Gunakan branch `feature/fondasi-sakuku`. Jika belum ada, buat dari `main`. Jika sudah ada, pindah ke branch tersebut setelah memastikan tidak ada perubahan pengguna yang tertimpa.
4. Jika working tree tidak bersih, identifikasi file yang berubah. Jangan menghapus, menimpa, atau ikut mengubah file yang bukan bagian stage.
5. Copilot wajib membuat commit sendiri setelah satu stage dinyatakan `LOLOS` berdasarkan bukti verifikasi, lalu push branch `feature/fondasi-sakuku` ke GitHub. Reski tidak perlu membuat commit manual.
6. Commit hanya boleh dibuat bila seluruh gerbang stage terpenuhi. Status `BELUM LOLOS` tidak boleh di-commit/push. Status `LOLOS DENGAN CATATAN` hanya boleh di-commit/push bila catatan tidak menghalangi gerbang stage dan alasannya ditulis jelas pada laporan.
7. Satu stage menghasilkan satu commit utama dengan pesan yang menyebut stage dan hasil pekerjaannya. Jangan menggabungkan beberapa stage dalam satu commit.
8. Sebelum commit, periksa `git status --short`, `git diff --stat`, dan daftar file staged. Pastikan `backend/.env`, password, token, private key, dan service account tidak ikut.
9. File instruksi ini boleh ikut commit Stage 1 agar aturan pengerjaan tersimpan di repo.
10. Push hanya branch `feature/fondasi-sakuku`. Jangan push langsung ke `main`, jangan merge, dan jangan menghapus branch tanpa persetujuan Reski.
11. Setelah commit dan push, cantumkan hash commit, pesan commit, branch, dan hasil `git status --short` pada laporan stage. Working tree harus bersih kecuali ada file milik Reski/anggota lain yang memang tidak boleh disentuh; file seperti itu harus disebutkan dan tidak boleh ikut commit.
12. Jangan membaca untuk menampilkan isi `backend/.env`. Copilot boleh memeriksa keberadaan file dan apakah file terabaikan Git, tetapi tidak boleh menyalin nilainya ke kode, dokumentasi, terminal output, atau laporan.
13. Jangan menulis password, token, private key, service account, atau kredensial asli ke file mana pun.
14. `.env.example` hanya berisi nama variabel dan nilai contoh aman.
15. Jangan menjalankan `migrate:fresh` pada database selain database pengembangan lokal `sakuku`.
16. Jangan menyatakan stage lolos hanya karena kode selesai ditulis. Harus ada hasil perintah dan pengujian.
17. Jika perintah gagal, perbaiki penyebabnya dalam ruang lingkup stage. Jangan menandai checklist selesai sebelum perintah yang sama berhasil.
18. Jika kegagalan membutuhkan keputusan Reski atau kredensial yang belum tersedia, berhenti dan laporkan penghalangnya secara spesifik.
19. Gunakan pola Laravel yang idiomatik dan sederhana. Jangan menambah package selain Sanctum dan package yang benar-benar dibutuhkan stage.
20. Perubahan `mobile/` hanya boleh dilakukan pada Stage 5 untuk fondasi Flutter dan F01. Stage lain hanya boleh menjalankan verifikasi Flutter yang ditentukan.
21. Setiap stage diakhiri laporan dengan format pada Bagian 10.

---

## 5. Kontrak API Bersama

### 5.1 Format respons sukses

```json
{
  "success": true,
  "message": "Permintaan berhasil.",
  "data": {}
}
```

### 5.2 Format respons error

```json
{
  "success": false,
  "message": "Permintaan tidak dapat diproses.",
  "errors": {}
}
```

### 5.3 Aturan kontrak

- `success` selalu boolean.
- `message` selalu string.
- `data` dapat berupa objek, daftar, atau `null`.
- `errors` berupa objek. Pada error validasi, kuncinya adalah nama field dan nilainya daftar pesan.
- Endpoint API tidak boleh mengembalikan redirect HTML untuk error autentikasi.
- Status HTTP:
  - `200` berhasil membaca atau memperbarui data.
  - `201` data baru berhasil dibuat.
  - `400` permintaan tidak valid secara umum.
  - `401` belum terautentikasi atau token tidak valid.
  - `403` terautentikasi tetapi tidak berhak, termasuk pengguna nonaktif dan bukan Admin.
  - `404` data atau route API tidak ditemukan.
  - `422` validasi gagal.
  - `500` kesalahan server yang tidak terduga.
  - `503` layanan pendukung, misalnya database pada health check, tidak tersedia.
- Respons error tidak boleh membocorkan stack trace, query SQL, path file server, password, atau token.
- Header permintaan terproteksi nanti:

```text
Authorization: Bearer TOKEN_SESI_API
Accept: application/json
Content-Type: application/json
```

### 5.4 Endpoint pada dokumen ini

| Method | Endpoint | Akses | Kegunaan |
|---|---|---|---|
| GET | `/api/v1/health` | Publik | Memastikan aplikasi dan koneksi database hidup |
| POST | `/api/v1/auth/firebase` | Publik dengan Firebase ID Token | Memverifikasi token, membuat/memuat pengguna, menerbitkan token sesi Sanctum |
| GET | `/api/v1/me` | Pengguna/Admin aktif dengan token Sanctum | Mengambil pengguna yang sedang login beserta role |
| POST | `/api/v1/auth/logout` | Pengguna/Admin aktif dengan token Sanctum | Mencabut token sesi yang sedang dipakai |

Endpoint autentikasi F01 dibuat pada Stage 4. Endpoint fitur lain belum dibuat pada dokumen ini.

Contoh respons health yang diharapkan:

```json
{
  "success": true,
  "message": "Backend SakuKu berjalan.",
  "data": {
    "application": "SakuKu",
    "status": "ok",
    "database": "connected",
    "timestamp": "2026-12-21T12:00:00+07:00"
  }
}
```

Nilai timestamp mengikuti waktu server saat permintaan diterima.

---

## Stage 1 — API, Health Check, dan Kontrak Respons

### Tujuan

Mengaktifkan API Laravel dan Sanctum, membuat health check `/api/v1/health`, serta mengunci pola respons yang akan dipakai seluruh anggota kelompok.

### Checklist

- [ ] Periksa `git status --short` dan branch aktif dari root proyek.
- [ ] Buat atau pindah ke branch `feature/fondasi-sakuku` tanpa menimpa perubahan pengguna.
- [ ] Periksa struktur `backend/` dan `mobile/` tanpa mengubah Flutter.
- [ ] Periksa `php -v` dan pastikan PHP 8.3 atau lebih baru.
- [ ] Periksa `php artisan --version` dari `backend/` dan pastikan Laravel 13.x.
- [ ] Periksa koneksi database melalui perintah Artisan yang aman tanpa menampilkan isi `.env`.
- [ ] Jalankan `php artisan install:api` dari `backend/`.
- [ ] Terima pemasangan Laravel Sanctum dan migration `personal_access_tokens` bila diminta.
- [ ] Pastikan `routes/api.php` tersedia.
- [ ] Atur route proyek agar memakai awalan `/api/v1` tanpa menghasilkan awalan ganda seperti `/api/api/v1`.
- [ ] Buat controller khusus health check, misalnya `App\Http\Controllers\Api\V1\HealthController`.
- [ ] Buat helper atau trait respons API bersama, misalnya `App\Http\Responses\ApiResponse` atau pola setara yang konsisten.
- [ ] Helper menyediakan respons sukses dengan `success`, `message`, dan `data`.
- [ ] Helper menyediakan respons error dengan `success`, `message`, dan `errors`.
- [ ] Buat route `GET /api/v1/health` yang dapat diakses publik.
- [ ] Health check memeriksa koneksi database dengan query ringan yang aman.
- [ ] Health check mengembalikan HTTP `200`, `success: true`, status aplikasi `ok`, dan status database `connected` bila database hidup.
- [ ] Health check mengembalikan HTTP `503` dan `success: false` bila database tidak dapat diakses.
- [ ] Health check tidak menampilkan nama host, username, password, nama database mentah dari konfigurasi, query SQL, atau stack trace.
- [ ] Atur penanganan exception API agar route API tidak ditemukan mengembalikan JSON `404` dengan format bersama.
- [ ] Atur penanganan validasi API agar mengembalikan JSON `422` dengan rincian `errors` per field.
- [ ] Atur penanganan autentikasi API agar permintaan tanpa token pada route terproteksi mengembalikan JSON `401`, bukan redirect HTML.
- [ ] Pastikan penanganan exception tidak mengubah respons halaman web non-API secara tidak perlu.
- [ ] Pastikan `backend/.env.example` memakai konfigurasi MySQL aman berikut tanpa password asli:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=sakuku
DB_USERNAME=root
DB_PASSWORD=
```

- [ ] Tambahkan `ADMIN_EMAIL=` pada `backend/.env.example` dengan nilai kosong.
- [ ] Pastikan `backend/.env` terabaikan Git melalui `git check-ignore -v backend/.env`.
- [ ] Buat pengujian otomatis health check berhasil.
- [ ] Buat pengujian otomatis format respons sukses.
- [ ] Buat pengujian otomatis route API tidak ditemukan menghasilkan `404` JSON dengan format bersama.
- [ ] Buat pengujian otomatis validasi menghasilkan `422` JSON dengan format bersama, memakai route test sementara di dalam test bila diperlukan.
- [ ] Jangan membuat endpoint fitur hanya untuk kebutuhan pengujian.
- [ ] Jalankan seluruh pengujian backend.
- [ ] Periksa daftar route API.
- [ ] Periksa `git status --short` dan pastikan `backend/.env` tidak muncul.
- [ ] Jika seluruh gerbang Stage 1 terpenuhi, stage file hasil Stage 1, periksa daftar staged, buat satu commit Stage 1, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang Stage 1 belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 1 termasuk hash commit bila commit dibuat. Jangan lanjut Stage 2 sebelum Reski menyetujui.

### Perintah verifikasi Stage 1

Jalankan satu per satu dan catat hasilnya:

```powershell
git status --short
git branch --show-current
php -v
```

Dari folder `backend/`:

```powershell
php artisan --version
php artisan route:list --path=api
php artisan migrate:status
php artisan test
```

Dari root proyek:

```powershell
git check-ignore -v backend/.env
git status --short
```

Bila server lokal dijalankan untuk uji HTTP nyata, gunakan terminal terpisah:

```powershell
php artisan serve
```

Lalu uji:

```powershell
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health
```

Hentikan server setelah pengujian. Jangan membiarkan proses server menggantung tanpa dilaporkan.

### Gerbang lulus Stage 1

Stage 1 hanya lolos jika semua terbukti:

- Branch aktif adalah `feature/fondasi-sakuku`.
- Laravel menunjukkan versi 13.x.
- Sanctum terpasang dan migration token tersedia.
- `GET /api/v1/health` muncul pada daftar route.
- Health check mengembalikan HTTP `200`, `success: true`, dan database `connected`.
- Format sukses dan error sesuai Bagian 5.
- Route API tidak ditemukan menghasilkan `404` JSON.
- Validasi menghasilkan `422` JSON.
- Seluruh `php artisan test` lolos.
- `backend/.env` terabaikan Git dan tidak muncul pada status.
- Tidak ada endpoint Firebase/F01 atau fitur lain yang dibuat sebelum stage-nya.
- Tidak ada perubahan pada `mobile/`.

Jika satu gerbang gagal, status laporan adalah `BELUM LOLOS` dan Stage 2 tidak boleh dimulai.

---

## Stage 2 — Skema Database Inti dan Seeder

### Tujuan

Membuat seluruh tabel inti SakuKu agar database dapat dibangun ulang dari kosong dan dipakai bersama oleh seluruh anggota kelompok.

Stage ini hanya boleh dimulai setelah Reski menyatakan Stage 1 lolos.

### 6.1 Skema tabel yang dikunci

#### `roles`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `name` | String unik; nilai awal `admin` dan `pengguna` |
| `created_at`, `updated_at` | Timestamp |

#### `users`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `role_id` | Foreign key ke `roles` |
| `firebase_uid` | String unik |
| `name` | String |
| `email` | String unik |
| `photo_url` | String nullable |
| `currency` | String, default `IDR` |
| `is_active` | Boolean, default `true` |
| `last_login_at` | Timestamp nullable |
| `created_at`, `updated_at` | Timestamp |

Ketentuan `users`:

- Sesuaikan migration bawaan Laravel; jangan membuat tabel `users` kedua.
- Password tidak dipakai untuk login aplikasi karena autentikasi memakai Firebase.
- Jika kolom password bawaan dipertahankan untuk kompatibilitas framework, kolom tersebut harus nullable dan tidak boleh dipakai sebagai jalur login lokal.
- Factory pengguna untuk pengujian harus dapat membuat Admin dan Pengguna aktif/nonaktif tanpa kredensial asli.
- Email dan `firebase_uid` masing-masing unik.
- Penghapusan role yang masih dipakai pengguna harus ditolak oleh foreign key.

#### `wallets`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `user_id` | Foreign key pemilik dompet |
| `name` | String |
| `type` | `tunai`, `bank`, atau `e_wallet` |
| `initial_balance` | `decimal(15,2)`, tidak negatif |
| `icon` | String nullable |
| `color` | String nullable |
| `is_archived` | Boolean, default `false` |
| `created_at`, `updated_at` | Timestamp |

Saldo akhir tidak disimpan sebagai kolom manual. Saldo dihitung dari saldo awal dan transaksi pada fitur berikutnya.

#### `categories`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `user_id` | Foreign key nullable; `null` berarti kategori default |
| `name` | String |
| `type` | `pendapatan` atau `pengeluaran` |
| `icon` | String nullable |
| `color` | String nullable |
| `is_default` | Boolean |
| `is_archived` | Boolean, default `false` |
| `created_at`, `updated_at` | Timestamp |

Kategori default tidak dimiliki pengguna tertentu. Kategori pribadi dimiliki satu pengguna.

#### `transactions`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `user_id` | Foreign key pemilik transaksi |
| `wallet_id` | Foreign key dompet |
| `category_id` | Foreign key nullable, terutama untuk transfer |
| `type` | `pendapatan`, `pengeluaran`, `transfer_masuk`, atau `transfer_keluar` |
| `amount` | `decimal(15,2)`, lebih besar dari nol |
| `transaction_date` | Date atau datetime yang konsisten dengan kebutuhan riwayat; pilihan harus didokumentasikan |
| `note` | Text/string nullable |
| `receipt_path` | String nullable |
| `client_uuid` | String/UUID nullable |
| `transfer_group_id` | String/UUID nullable |
| `created_at`, `updated_at` | Timestamp |

Ketentuan `transactions`:

- Kombinasi `user_id` dan `client_uuid` unik untuk mencegah sinkronisasi dobel.
- Transfer tidak boleh dihitung sebagai pendapatan atau pengeluaran pada fitur dashboard nanti.
- Kategori pendapatan hanya untuk transaksi pendapatan dan kategori pengeluaran hanya untuk transaksi pengeluaran; penegakan aturan bisnis dilakukan pada fitur transaksi, bukan migration ini.
- Foreign key tidak boleh menghapus riwayat transaksi secara diam-diam ketika dompet atau kategori dihapus.

#### `budgets`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `user_id` | Foreign key pemilik anggaran |
| `category_id` | Foreign key kategori pengeluaran |
| `month` | Integer 1–12 |
| `year` | Integer tahun |
| `amount_limit` | `decimal(15,2)`, lebih besar dari nol |
| `created_at`, `updated_at` | Timestamp |

Kombinasi `user_id`, `category_id`, `month`, dan `year` harus unik.

#### `device_tokens`

| Field | Ketentuan |
|---|---|
| `id` | Primary key |
| `user_id` | Foreign key pemilik perangkat |
| `token` | String unik |
| `platform` | String, misalnya `android` atau `ios` |
| `last_seen_at` | Timestamp nullable |
| `created_at`, `updated_at` | Timestamp |

Tabel ini disiapkan untuk notifikasi nanti. Pengiriman FCM belum dikerjakan.

### Checklist Stage 2

- [ ] Periksa `git status --short` dan pastikan commit Stage 1 sudah ada dan perubahan lokal lain tidak tertimpa.
- [ ] Pastikan branch aktif tetap `feature/fondasi-sakuku`.
- [ ] Buat migration `roles` sebelum migration yang bergantung padanya.
- [ ] Sesuaikan migration `users` bawaan Laravel dengan skema Bagian 6.1.
- [ ] Buat migration `wallets`.
- [ ] Buat migration `categories`.
- [ ] Buat migration `transactions`.
- [ ] Buat migration `budgets`.
- [ ] Buat migration `device_tokens`.
- [ ] Pastikan migration Sanctum `personal_access_tokens` tetap tersedia.
- [ ] Tambahkan foreign key dengan perilaku hapus yang aman dan terdokumentasi.
- [ ] Tambahkan unique constraint untuk `roles.name`.
- [ ] Tambahkan unique constraint untuk `users.firebase_uid` dan `users.email`.
- [ ] Tambahkan unique gabungan `transactions.user_id` dan `transactions.client_uuid`.
- [ ] Tambahkan unique gabungan `budgets.user_id`, `category_id`, `month`, dan `year`.
- [ ] Tambahkan unique constraint untuk `device_tokens.token`.
- [ ] Tambahkan indeks pencarian yang wajar untuk kepemilikan pengguna, tanggal transaksi, kategori, dompet, dan periode anggaran.
- [ ] Terapkan batas nilai database yang dapat didukung MySQL untuk saldo awal tidak negatif, nominal transaksi positif, batas anggaran positif, dan bulan 1–12; bila check constraint tidak dipakai, buktikan validasi model/test dan catat alasannya.
- [ ] Buat model `Role`, `Wallet`, `Category`, `Transaction`, `Budget`, dan `DeviceToken`.
- [ ] Sesuaikan model `User` agar dapat memakai Sanctum token.
- [ ] Tentukan `$fillable` secara eksplisit dan aman pada setiap model.
- [ ] Tentukan cast boolean, decimal, tanggal, dan timestamp yang sesuai.
- [ ] Buat relasi `Role` ke banyak `User`.
- [ ] Buat relasi `User` ke role, wallets, categories, transactions, budgets, dan device tokens.
- [ ] Buat relasi `Wallet` ke user dan transactions.
- [ ] Buat relasi `Category` ke user nullable, transactions, dan budgets.
- [ ] Buat relasi `Transaction` ke user, wallet, dan category nullable.
- [ ] Buat relasi `Budget` ke user dan category.
- [ ] Buat relasi `DeviceToken` ke user.
- [ ] Buat factory yang dibutuhkan pengujian untuk role, user, wallet, category, transaction, budget, dan device token tanpa data pribadi asli.
- [ ] Buat seeder role `admin` dan `pengguna` yang idempoten.
- [ ] Buat seeder kategori default pendapatan: Gaji, Uang Saku, Bonus, Penjualan, Lainnya.
- [ ] Buat seeder kategori default pengeluaran: Makan dan Minum, Transportasi, Belanja, Tagihan, Kesehatan, Pendidikan, Hiburan, Lainnya.
- [ ] Kategori default memiliki `user_id = null` dan `is_default = true`.
- [ ] Seeder aman dijalankan ulang dan tidak membuat role atau kategori default dobel.
- [ ] Daftarkan seeder pada `DatabaseSeeder` dengan urutan yang benar.
- [ ] Pastikan `ADMIN_EMAIL` hanya menjadi variabel konfigurasi kosong pada `.env.example`; jangan membuat akun Admin dengan password lokal.
- [ ] Buat pengujian migration/seeder untuk keberadaan role dan kategori default.
- [ ] Buat pengujian seeder idempoten.
- [ ] Buat pengujian unique constraint penting.
- [ ] Buat pengujian relasi dasar model.
- [ ] Jalankan `php artisan migrate:fresh --seed` hanya pada database pengembangan lokal `sakuku`.
- [ ] Jalankan `php artisan db:seed` sekali lagi untuk membuktikan tidak ada data dobel.
- [ ] Jalankan `php artisan migrate:status`.
- [ ] Jalankan seluruh `php artisan test`.
- [ ] Periksa `git status --short` dan pastikan tidak ada kredensial pada diff.
- [ ] Jika seluruh gerbang Stage 2 terpenuhi, stage file hasil Stage 2, periksa daftar staged, buat satu commit Stage 2, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang Stage 2 belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 2 termasuk hash commit bila commit dibuat. Jangan lanjut Stage 3 sebelum Reski menyetujui.

### Perintah verifikasi Stage 2

Dari folder `backend/`:

```powershell
php artisan migrate:fresh --seed
php artisan db:seed
php artisan migrate:status
php artisan test
```

Dari root proyek:

```powershell
git status --short
git diff --stat
```

### Gerbang lulus Stage 2

- `migrate:fresh --seed` berhasil pada MySQL lokal `sakuku`.
- Tabel `roles`, `users`, `wallets`, `categories`, `transactions`, `budgets`, `device_tokens`, dan `personal_access_tokens` terbentuk.
- Role `admin` dan `pengguna` tersedia tepat satu kali.
- Lima kategori default pendapatan dan delapan kategori default pengeluaran tersedia tepat satu kali.
- Menjalankan seeder ulang tidak membuat data dobel.
- Foreign key dan unique constraint penting terbukti melalui migration/test.
- Relasi model dasar terbukti melalui test.
- Seluruh `php artisan test` lolos.
- Tidak ada endpoint atau layar fitur yang dibuat.
- Tidak ada kredensial rahasia pada diff.

Jika satu gerbang gagal, status laporan adalah `BELUM LOLOS` dan Stage 3 tidak boleh dimulai.

---

## Stage 3 — Middleware Akses dan Pengujian Keamanan Dasar

### Tujuan

Menyiapkan perlindungan token Sanctum, pengguna aktif, dan role Admin sebelum endpoint F01 dibuat.

Stage ini hanya boleh dimulai setelah Reski menyatakan Stage 2 lolos.

### Checklist

- [ ] Periksa `git status --short` dan branch aktif.
- [ ] Pastikan commit Stage 1–2 sudah ada dan perubahan lokal lain tidak tertimpa.
- [ ] Buat middleware pengguna aktif dengan nama/alias yang jelas, misalnya `active.user`.
- [ ] Middleware pengguna aktif hanya berjalan setelah autentikasi Sanctum.
- [ ] Middleware pengguna aktif menolak `is_active = false` dengan HTTP `403` dan format error bersama.
- [ ] Middleware pengguna aktif tidak membocorkan data pengguna lain atau alasan internal yang sensitif.
- [ ] Buat middleware Admin dengan nama/alias yang jelas, misalnya `admin`.
- [ ] Middleware Admin hanya mengizinkan role `admin`.
- [ ] Middleware Admin menolak role `pengguna` dengan HTTP `403` dan format error bersama.
- [ ] Daftarkan alias middleware pada konfigurasi bootstrap Laravel 13 dengan cara yang idiomatik.
- [ ] Pastikan route terproteksi tanpa token mengembalikan HTTP `401` JSON.
- [ ] Pastikan token tidak valid mengembalikan HTTP `401` JSON.
- [ ] Pastikan pengguna aktif dengan token valid dapat melewati middleware pengguna aktif.
- [ ] Pastikan pengguna nonaktif dengan token valid ditolak `403`.
- [ ] Pastikan Admin aktif dapat melewati middleware Admin.
- [ ] Pastikan Pengguna aktif ditolak middleware Admin dengan `403`.
- [ ] Gunakan route test sementara di dalam pengujian untuk membuktikan middleware; jangan membuat endpoint fitur atau endpoint Admin sungguhan.
- [ ] Buat factory/state pengujian untuk Admin aktif, Pengguna aktif, dan Pengguna nonaktif.
- [ ] Pastikan token pengujian dibuat melalui Sanctum dan tidak ditulis sebagai token asli di file.
- [ ] Pastikan respons `401` dan `403` mengikuti format error bersama.
- [ ] Jalankan pengujian middleware secara khusus.
- [ ] Jalankan seluruh `php artisan test`.
- [ ] Jalankan `php artisan route:list --path=api` dan pastikan belum ada endpoint fitur.
- [ ] Periksa `git status --short` dan diff untuk kredensial.
- [ ] Jika seluruh gerbang Stage 3 terpenuhi, stage file hasil Stage 3, periksa daftar staged, buat satu commit Stage 3, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang Stage 3 belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 3 termasuk hash commit bila commit dibuat. Jangan lanjut Stage 4 sebelum Reski menyetujui.

### Perintah verifikasi Stage 3

Dari folder `backend/`:

```powershell
php artisan test
php artisan route:list --path=api
```

Dari root proyek:

```powershell
git status --short
git diff --stat
```

### Gerbang lulus Stage 3

- Route terproteksi tanpa token menghasilkan `401` JSON.
- Token tidak valid menghasilkan `401` JSON.
- Pengguna aktif lolos middleware pengguna aktif.
- Pengguna nonaktif ditolak `403` JSON.
- Admin aktif lolos middleware Admin.
- Pengguna aktif ditolak middleware Admin dengan `403` JSON.
- Seluruh pengujian backend lolos.
- Belum ada endpoint Firebase/F01 atau fitur lain.
- Tidak ada kredensial rahasia pada diff.

Jika satu gerbang gagal, status laporan adalah `BELUM LOLOS` dan Stage 4 tidak boleh dimulai.

---

## Stage 4 — Backend F01: Firebase Authentication

### Tujuan

Backend dapat menerima Firebase ID Token dari Flutter, memverifikasinya, membuat atau memuat pengguna di MySQL, menerbitkan token sesi Sanctum, menyediakan data pengguna saat ini, dan logout.

Stage ini hanya boleh dimulai setelah Reski menyatakan Stage 3 lolos dan proyek Firebase kelompok tersedia.

### 7.1 Persiapan Firebase yang membutuhkan Reski

Copilot tidak boleh menebak atau membuat proyek Firebase atas nama kelompok. Sebelum implementasi sungguhan, Reski harus menyediakan atau mengonfirmasi:

- Proyek Firebase SakuKu yang dipakai bersama.
- Firebase Authentication metode Email/Password sudah aktif.
- Firebase Authentication metode Google sudah aktif.
- Aplikasi Android Flutter sudah didaftarkan pada proyek Firebase dengan package/application ID yang benar.
- File konfigurasi Flutter dari Firebase tersedia untuk Stage 5.
- Kredensial verifikasi backend tersedia melalui mekanisme aman yang disepakati.
- Email Admin yang akan menerima role `admin`.

Jika salah satu belum tersedia, Copilot boleh menyiapkan struktur layanan dan pengujian mock yang tidak bergantung pada kredensial asli, tetapi Stage 4 tidak boleh disebut lolos sebelum token Firebase sungguhan berhasil diverifikasi.

### 7.2 Kontrak endpoint F01

#### `POST /api/v1/auth/firebase`

Permintaan:

```json
{
  "id_token": "FIREBASE_ID_TOKEN_DARI_FLUTTER"
}
```

Respons sukses:

```json
{
  "success": true,
  "message": "Login berhasil.",
  "data": {
    "access_token": "TOKEN_SESI_SANCTUM",
    "token_type": "Bearer",
    "user": {
      "id": 1,
      "name": "Nama Pengguna",
      "email": "pengguna@example.com",
      "photo_url": null,
      "currency": "IDR",
      "role": "pengguna",
      "is_active": true
    }
  }
}
```

Aturan:

- `id_token` wajib berupa string tidak kosong.
- Token tidak valid, kedaluwarsa, atau berasal dari proyek Firebase lain ditolak `401`.
- Pengguna baru dibuat dengan role `pengguna`, mata uang `IDR`, dan `is_active = true`, kecuali emailnya sama dengan `ADMIN_EMAIL` yang dikonfigurasi.
- Email Admin hanya dibaca dari konfigurasi server. Pengguna tidak boleh memilih role melalui body permintaan.
- Login ulang dengan `firebase_uid` yang sama tidak membuat pengguna dobel.
- Nama, email, dan foto dapat diperbarui dari klaim Firebase yang tepercaya tanpa mengubah role pengguna lama secara sembarangan.
- `last_login_at` diperbarui setelah login berhasil.
- Pengguna nonaktif ditolak `403` dan tidak menerima token Sanctum baru.
- Token Sanctum hanya diterbitkan setelah verifikasi Firebase dan pemeriksaan status aktif berhasil.
- Respons tidak boleh mengembalikan Firebase ID Token, private key, atau data kredensial server.

#### `GET /api/v1/me`

- Membutuhkan token Sanctum dan pengguna aktif.
- Mengembalikan data pengguna yang sedang login beserta role.
- Tanpa token atau token tidak valid menghasilkan `401`.
- Pengguna nonaktif menghasilkan `403`.

#### `POST /api/v1/auth/logout`

- Membutuhkan token Sanctum dan pengguna aktif.
- Mencabut hanya token yang sedang dipakai, bukan seluruh token pengguna, kecuali Reski mengubah keputusan ini.
- Setelah logout, token lama menghasilkan `401` bila dipakai lagi.
- Respons mengikuti format sukses bersama.

### Checklist Stage 4

- [ ] Periksa `git status --short`, branch aktif, dan perubahan stage sebelumnya.
- [ ] Konfirmasi proyek Firebase dan kredensial verifikasi backend tersedia tanpa menampilkan nilainya.
- [ ] Catat `FIREBASE_PROJECT_ID`, `FIREBASE_CREDENTIALS`, dan `ADMIN_EMAIL` pada `backend/.env.example` dengan nilai kosong.
- [ ] Pastikan file service account/private key masuk `.gitignore` bila mekanisme kredensial file dipakai.
- [ ] Pasang pustaka verifikasi Firebase resmi/terpercaya yang kompatibel dengan Laravel 13 dan PHP 8.4.
- [ ] Buat layanan khusus verifikasi Firebase ID Token agar controller tidak bergantung langsung pada detail pustaka.
- [ ] Layanan verifikasi dapat diganti mock/fake pada pengujian otomatis.
- [ ] Verifikasi tanda tangan, masa berlaku, issuer, audience/proyek, dan klaim wajib token sesuai pustaka Firebase.
- [ ] Ambil `firebase_uid`, email, nama, dan foto dari token terverifikasi.
- [ ] Tolak token tanpa identitas pengguna atau email yang dibutuhkan dengan respons aman.
- [ ] Buat form request/validasi untuk `id_token`.
- [ ] Buat controller autentikasi F01 pada namespace API V1.
- [ ] Buat `POST /api/v1/auth/firebase`.
- [ ] Cari pengguna berdasarkan `firebase_uid` terlebih dahulu.
- [ ] Tangani kemungkinan email sudah ada dengan `firebase_uid` berbeda secara aman dan terdokumentasi; jangan menggabungkan akun secara diam-diam tanpa aturan yang jelas.
- [ ] Buat pengguna baru dengan role yang benar.
- [ ] Terapkan mekanisme `ADMIN_EMAIL` dari konfigurasi server.
- [ ] Perbarui profil dasar dan `last_login_at` pengguna lama.
- [ ] Tolak pengguna nonaktif sebelum menerbitkan token.
- [ ] Terbitkan token Sanctum setelah seluruh pemeriksaan lolos.
- [ ] Buat resource/transformer pengguna agar format `/auth/firebase` dan `/me` konsisten.
- [ ] Buat `GET /api/v1/me` dengan middleware `auth:sanctum` dan pengguna aktif.
- [ ] Buat `POST /api/v1/auth/logout` dengan middleware `auth:sanctum` dan pengguna aktif.
- [ ] Logout mencabut token saat ini.
- [ ] Tambahkan rate limit yang wajar pada endpoint login Firebase tanpa menghalangi pengujian normal.
- [ ] Pastikan error Firebase tidak membocorkan stack trace atau kredensial.
- [ ] Buat test validasi `id_token` kosong menghasilkan `422`.
- [ ] Buat test token tidak valid menghasilkan `401`.
- [ ] Buat test pengguna baru dibuat dengan role `pengguna`.
- [ ] Buat test email Admin menghasilkan role `admin`.
- [ ] Buat test login ulang tidak membuat pengguna dobel.
- [ ] Buat test pengguna nonaktif ditolak `403` dan tidak menerima token baru.
- [ ] Buat test `/me` tanpa token menghasilkan `401`.
- [ ] Buat test `/me` dengan token valid mengembalikan pengguna dan role yang benar.
- [ ] Buat test logout mencabut token saat ini.
- [ ] Buat test token lama setelah logout menghasilkan `401`.
- [ ] Uji token Firebase sungguhan dari akun percobaan email/password.
- [ ] Uji token Firebase sungguhan dari akun percobaan Google.
- [ ] Periksa baris pengguna hasil login sungguhan di MySQL tanpa menampilkan token/kredensial.
- [ ] Jalankan seluruh `php artisan test`.
- [ ] Jalankan `php artisan route:list --path=api`.
- [ ] Periksa `git status --short` dan pastikan tidak ada kredensial pada diff.
- [ ] Jika seluruh gerbang Stage 4 terpenuhi, stage file hasil Stage 4, periksa daftar staged, buat satu commit Stage 4, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang Stage 4 belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 4 termasuk hash commit bila commit dibuat. Jangan lanjut Stage 5 sebelum Reski menyetujui.

### Perintah verifikasi Stage 4

Dari folder `backend/`:

```powershell
php artisan route:list --path=api
php artisan test
```

Dari root proyek:

```powershell
git status --short
git diff --stat
```

Pengujian token sungguhan dilakukan melalui aplikasi Flutter tahap berikutnya atau alat HTTP lokal dengan token percobaan yang tidak ditulis ke file/laporan.

### Gerbang lulus Stage 4

- Token Firebase email/password sungguhan berhasil diverifikasi.
- Token Firebase Google sungguhan berhasil diverifikasi.
- Pengguna baru tersimpan di MySQL dengan role yang benar.
- Login ulang tidak membuat pengguna dobel.
- Pengguna nonaktif ditolak dan tidak menerima token baru.
- Token tidak valid ditolak `401`.
- `GET /api/v1/me` mengembalikan pengguna dan role yang benar.
- Logout mencabut token saat ini dan token lama ditolak.
- Seluruh pengujian backend lolos.
- Tidak ada kredensial Firebase atau password pada diff.

Jika proyek/kredensial Firebase belum tersedia atau token sungguhan belum diuji, status maksimum adalah `LOLOS DENGAN CATATAN` untuk struktur/mock, bukan `LOLOS`, dan Stage 5 integrasi sungguhan belum boleh dinyatakan selesai.

---

## Stage 5 — Fondasi Flutter dan Layar F01

### Tujuan

Menyiapkan fondasi Flutter yang akan dipakai seluruh anggota dan menyelesaikan F01 dari sisi aplikasi: registrasi email/password, login email/password, Google Sign-In, penyimpanan sesi, pemeriksaan sesi, dan logout.

Stage ini hanya boleh dimulai setelah Reski menyatakan Stage 4 lolos, termasuk token Firebase sungguhan.

### 8.1 Fondasi Flutter yang harus disiapkan

Struktur folder boleh disesuaikan dengan pola Flutter yang sederhana, tetapi harus jelas memisahkan:

- Konfigurasi aplikasi dan alamat API.
- Tema dan komponen bersama.
- Routing/navigasi.
- API client.
- Model pengguna/sesi.
- Layanan autentikasi Firebase.
- Penyimpanan token sesi aman.
- Fitur autentikasi F01.

Contoh arah struktur:

```text
mobile/lib/
├── app/
├── core/
│   ├── config/
│   ├── network/
│   ├── storage/
│   └── theme/
├── features/
│   └── auth/
│       ├── data/
│       ├── domain/
│       └── presentation/
└── main.dart
```

Jangan membuat arsitektur berlebihan. Struktur harus mudah dipahami Denis, Gloria, dan Gracia ketika melanjutkan fitur mereka.

### 8.2 Alamat API

- Alamat API tidak boleh ditulis menyebar di banyak file.
- Sediakan satu konfigurasi pusat yang dapat diganti untuk emulator Android, HP fisik, dan jaringan lokal.
- Dokumentasikan perbedaan alamat localhost emulator dan IP laptop untuk HP fisik.
- Jangan menulis IP pribadi Reski sebagai satu-satunya alamat bawaan yang mengunci anggota lain.
- API client menambahkan `Accept: application/json`.
- API client menambahkan `Authorization: Bearer ...` hanya bila token sesi tersedia.
- API client membaca format `success`, `message`, `data`, dan `errors` dari kontrak backend.
- Error jaringan, timeout, `401`, `403`, `422`, dan `500` ditangani dengan pesan yang dapat ditampilkan pengguna.

### Checklist Stage 5

- [ ] Periksa `git status --short`, branch aktif, dan perubahan stage sebelumnya.
- [ ] Pastikan proyek Flutter tetap berada di `mobile/` dengan nama paket `sakuku`.
- [ ] Hubungkan Flutter ke proyek Firebase SakuKu yang sama dengan backend.
- [ ] Pasang package Firebase Core dan Firebase Auth versi kompatibel.
- [ ] Pasang package Google Sign-In versi kompatibel.
- [ ] Pasang package penyimpanan aman untuk token sesi Sanctum.
- [ ] Pasang package HTTP/API client yang dipilih secara konsisten.
- [ ] Inisialisasi Firebase sebelum aplikasi berjalan.
- [ ] Siapkan struktur folder fondasi Flutter.
- [ ] Siapkan tema aplikasi SakuKu yang sederhana dan konsisten.
- [ ] Siapkan routing untuk splash/pemeriksaan sesi, login, registrasi, dan halaman utama sementara.
- [ ] Halaman utama sementara hanya membuktikan login berhasil dan menampilkan identitas/role dasar; jangan membuat dashboard F10/F11.
- [ ] Siapkan konfigurasi pusat alamat API.
- [ ] Siapkan API client mengikuti kontrak respons bersama.
- [ ] Siapkan model pengguna dan sesi berdasarkan respons backend.
- [ ] Simpan token Sanctum hanya di penyimpanan aman perangkat, bukan teks biasa pada SharedPreferences.
- [ ] Buat layar registrasi email/password.
- [ ] Buat layar login email/password.
- [ ] Buat tombol Google Sign-In pada layar login/registrasi sesuai desain.
- [ ] Validasi nama bila diminta, email, kata sandi, dan konfirmasi kata sandi sebelum permintaan dikirim.
- [ ] Tampilkan indikator loading dan cegah pengiriman dobel saat proses autentikasi berjalan.
- [ ] Setelah registrasi Firebase berhasil, ambil Firebase ID Token.
- [ ] Setelah login email/password berhasil, ambil Firebase ID Token.
- [ ] Setelah Google Sign-In berhasil, ambil Firebase ID Token.
- [ ] Kirim ID Token ke `POST /api/v1/auth/firebase`.
- [ ] Simpan token Sanctum dari respons backend secara aman.
- [ ] Arahkan pengguna ke halaman utama sementara setelah backend menerima login.
- [ ] Tampilkan role Admin/Pengguna dari respons backend tanpa membuat fitur Admin.
- [ ] Saat aplikasi dibuka kembali, baca token tersimpan dan validasi melalui `GET /api/v1/me`.
- [ ] Jika token tidak ada, tidak valid, atau pengguna nonaktif, hapus sesi lokal dan arahkan ke login.
- [ ] Buat logout yang memanggil `POST /api/v1/auth/logout`, menghapus token lokal, keluar dari Google bila perlu, dan keluar dari Firebase.
- [ ] Logout tetap membersihkan sesi lokal bila jaringan gagal, dengan pesan yang jelas.
- [ ] Tampilkan error yang jelas untuk email tidak valid, kata sandi salah, email sudah terdaftar, Google Sign-In dibatalkan, jaringan gagal, backend tidak terjangkau, token tidak valid, dan akun nonaktif.
- [ ] Jangan menampilkan Firebase ID Token, token Sanctum, password, atau stack trace pada UI/log produksi.
- [ ] Buat widget/unit test dasar untuk validasi form dan pemetaan respons API yang dapat diuji tanpa kredensial asli.
- [ ] Jalankan `flutter analyze`.
- [ ] Jalankan `flutter test`.
- [ ] Jalankan aplikasi pada emulator atau HP fisik yang tersedia.
- [ ] Uji registrasi akun percobaan baru.
- [ ] Uji login email/password.
- [ ] Uji Google Sign-In.
- [ ] Uji tutup dan buka kembali aplikasi saat sesi masih valid.
- [ ] Uji logout dan login kembali.
- [ ] Uji kata sandi salah dan email sudah terdaftar.
- [ ] Periksa pengguna hasil login tersimpan di MySQL tanpa menampilkan token.
- [ ] Periksa `git status --short` dan pastikan tidak ada kredensial server pada diff.
- [ ] Jika seluruh gerbang Stage 5 terpenuhi, stage file hasil Stage 5, periksa daftar staged, buat satu commit Stage 5, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang Stage 5 belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 5 termasuk hash commit bila commit dibuat. Jangan lanjut Stage 6 sebelum Reski menyetujui.

### Perintah verifikasi Stage 5

Dari folder `mobile/`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Dari folder `backend/` pada terminal terpisah bila backend lokal dibutuhkan:

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

Gunakan alamat API yang sesuai perangkat uji. Jangan membuka backend ke jaringan publik dan jangan mengubah firewall tanpa persetujuan Reski.

Dari root proyek:

```powershell
git status --short
git diff --stat
```

### Gerbang lulus Stage 5

- Aplikasi Flutter berjalan tanpa error.
- `flutter analyze` bersih.
- `flutter test` lolos.
- Registrasi email/password berhasil.
- Login email/password berhasil.
- Google Sign-In berhasil.
- Firebase ID Token diterima backend dan pengguna tersimpan/terbaca di MySQL.
- Token Sanctum tersimpan aman dan sesi dikenali saat aplikasi dibuka kembali.
- Logout mencabut/membersihkan sesi dan kembali ke layar login.
- Error autentikasi tampil jelas dan aplikasi tidak berhenti.
- Belum ada fitur F02–F15 atau A01–A12 yang dibuat.
- Tidak ada kredensial server pada diff.

Jika perangkat/emulator atau konfigurasi Firebase belum tersedia, status tidak boleh `LOLOS` penuh. Laporkan bukti yang sudah ada dan penghalang persisnya.

---

## Stage 6 — Dokumentasi, Verifikasi Akhir, dan Serah Terima

### Tujuan

Membuktikan fondasi dan F01 siap dipakai Denis, Gloria, dan Gracia untuk melanjutkan fitur masing-masing.

Stage ini hanya boleh dimulai setelah Reski menyatakan Stage 5 lolos.

### Checklist

- [ ] Periksa `git status --short`, branch aktif, dan seluruh diff sejak `main`.
- [ ] Tulis `docs/API.md` berisi basis endpoint, format respons, status HTTP, header autentikasi, health check, login Firebase, `/me`, dan logout.
- [ ] Dokumentasikan contoh permintaan/respons tanpa token atau kredensial asli.
- [ ] Tulis `README.md` root berisi gambaran SakuKu dan struktur `backend/`, `mobile/`, `docs/`.
- [ ] Dokumentasikan syarat PHP 8.3+, Composer, MySQL, Flutter, dan Firebase.
- [ ] Dokumentasikan cara membuat database MySQL `sakuku`.
- [ ] Dokumentasikan cara menyalin `backend/.env.example` menjadi `.env` dan mengisi password lokal masing-masing.
- [ ] Dokumentasikan `composer install`, `php artisan key:generate` bila diperlukan, `php artisan migrate:fresh --seed`, dan `php artisan serve`.
- [ ] Dokumentasikan variabel Firebase backend dan `ADMIN_EMAIL` tanpa nilai asli.
- [ ] Dokumentasikan cara memasang konfigurasi Firebase Flutter yang benar tanpa service account server.
- [ ] Dokumentasikan `flutter pub get`, konfigurasi alamat API, `flutter analyze`, `flutter test`, dan `flutter run`.
- [ ] Dokumentasikan perbedaan alamat API emulator dan HP fisik.
- [ ] Dokumentasikan larangan commit `.env`, password, service account, private key, dan token.
- [ ] Jalankan ulang `php artisan migrate:fresh --seed` pada database pengembangan lokal.
- [ ] Jalankan seeder ulang dan buktikan tidak ada data dobel.
- [ ] Jalankan seluruh `php artisan test`.
- [ ] Uji `GET /api/v1/health` secara nyata.
- [ ] Uji registrasi email/password dari Flutter.
- [ ] Uji login email/password dari Flutter.
- [ ] Uji Google Sign-In dari Flutter.
- [ ] Uji login ulang tanpa pengguna dobel.
- [ ] Uji token tidak valid menghasilkan `401`.
- [ ] Uji pengguna nonaktif menghasilkan `403`.
- [ ] Uji Pengguna ditolak middleware Admin.
- [ ] Uji logout dan token lama ditolak.
- [ ] Jalankan `flutter analyze`.
- [ ] Jalankan `flutter test`.
- [ ] Jalankan aplikasi Flutter dan buktikan alur sesi dari buka aplikasi sampai logout.
- [ ] Periksa `backend/.env.example` cukup untuk anggota lain menjalankan backend.
- [ ] Periksa tidak ada file rahasia pada `git status` dan diff.
- [ ] Buat daftar file yang berubah sejak `main`.
- [ ] Buat ringkasan kontrak yang harus dipakai Denis, Gloria, dan Gracia.
- [ ] Catat penghalang atau utang verifikasi yang masih terbuka secara jujur.
- [ ] Jika seluruh gerbang akhir terpenuhi, stage file hasil Stage 6, periksa daftar staged, buat satu commit Stage 6, lalu push branch `feature/fondasi-sakuku`.
- [ ] Jika gerbang akhir belum terpenuhi, jangan commit/push.
- [ ] Berhenti dan buat Laporan Stage 6 termasuk hash commit bila commit dibuat. Jangan merge ke `main` sebelum Reski menyetujui.

### Perintah verifikasi Stage 6

Dari folder `backend/`:

```powershell
php artisan --version
php artisan migrate:fresh --seed
php artisan db:seed
php artisan migrate:status
php artisan route:list --path=api
php artisan test
```

Dari folder `mobile/`:

```powershell
flutter pub get
flutter analyze
flutter test
```

Dari root proyek:

```powershell
git status --short
git diff --stat
git check-ignore -v backend/.env
```

### Gerbang lulus akhir fondasi dan F01

Dokumen ini selesai hanya jika semua terbukti:

- Backend Laravel 13 berjalan dan tersambung MySQL.
- Database dapat dibuat ulang dari kosong dengan migration dan seeder.
- API `/api/v1` dan Sanctum aktif.
- Health check berhasil.
- Format respons API konsisten.
- Middleware pengguna aktif dan Admin bekerja.
- Registrasi email/password bekerja.
- Login email/password bekerja.
- Google Sign-In bekerja.
- Pengguna terpetakan ke MySQL dengan role yang benar.
- Login ulang tidak membuat pengguna dobel.
- Pengguna nonaktif dan token tidak valid ditolak.
- Sesi Flutter tersimpan aman dan dikenali saat aplikasi dibuka kembali.
- Logout bekerja dan token lama ditolak.
- Seluruh pengujian backend dan Flutter lolos.
- `flutter analyze` bersih.
- README dan dokumentasi API cukup untuk anggota lain.
- Tidak ada kredensial rahasia pada repo/diff.
- Belum ada fitur F02–F15 atau A01–A12 yang dikerjakan dalam dokumen ini.

Setelah gerbang akhir lolos, commit Stage 6 ter-push pada branch `feature/fondasi-sakuku`, dan Reski menyetujui merge, fondasi siap diserahkan kepada kelompok. Pekerjaan Reski berikutnya adalah **F05 Dompet & Transfer** melalui instruksi terpisah. Gloria dapat mulai F04/F02, Gracia dapat mulai F03/F15, dan Denis mulai F06/F07 setelah dompet serta kategori yang dibutuhkan siap.

---

## 9. Batas Akhir Dokumen Ini

Dokumen ini berhenti pada fondasi dan F01. Copilot tidak boleh melanjutkan sendiri ke:

- F05 Dompet & Transfer.
- F12 Kelola Anggaran.
- F13 Notifikasi & Pengingat.
- F08 Offline & Sinkronisasi.
- A05 Sembunyikan Saldo dan Kunci Aplikasi.
- A11 Pencatatan Otomatis dari Notifikasi Bank/E-Wallet.
- Fitur Denis, Gloria, atau Gracia.

Fitur-fitur tersebut dibuat melalui instruksi lanjutan setelah fondasi dan F01 dinyatakan lolos oleh Reski.

---

## 10. Format Laporan Setiap Stage

Gunakan format berikut pada akhir setiap stage:

```text
Laporan Stage [nomor] — [nama stage]
Status: LOLOS / LOLOS DENGAN CATATAN / BELUM LOLOS
Branch: feature/fondasi-sakuku
Commit: [hash dan pesan commit / belum dibuat karena gerbang belum terpenuhi]
Push: [berhasil ke origin/feature/fondasi-sakuku / belum dilakukan beserta alasannya]

Yang dikerjakan:
- ...

File yang diubah:
- ...

Perintah verifikasi dan hasilnya:
- [perintah] — [hasil]

Checklist:
- [x] Item yang terbukti selesai
- [ ] Item yang belum selesai

Gerbang lulus:
- [bukti gerbang terpenuhi atau alasan belum terpenuhi]

Penghalang atau keputusan yang dibutuhkan:
- ...

Langkah berikutnya yang diusulkan:
- ...
```

Aturan laporan:

- Jangan menulis `LOLOS` bila bukti verifikasi belum ada.
- Jangan menyembunyikan test yang gagal atau perintah yang belum dijalankan.
- Jangan menampilkan isi `.env`, password, token, private key, atau service account.
- Sebutkan file yang berubah secara spesifik.
- Bila gerbang stage terpenuhi, buat commit dan push branch sebelum laporan akhir stage.
- Berhenti setelah laporan dan tunggu persetujuan Reski sebelum stage berikutnya atau merge ke `main`.
