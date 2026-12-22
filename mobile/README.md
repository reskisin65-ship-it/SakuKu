# sakuku

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## A11 - Pencatatan dari notifikasi

Fitur A11 menyediakan preset bank dan e-wallet serta pemilih aplikasi
terpasang bebas pada Android. Untuk aplikasi bebas, pengguna memilih jenis
aplikasi (bank, e-wallet, atau umum) dan dompet tujuan agar arah top up dapat
ditentukan dengan tepat. Fitur ini memerlukan izin Akses Notifikasi dan
`QUERY_ALL_PACKAGES` untuk menampilkan nama serta ikon aplikasi yang dapat
dipilih. Sebelum distribusi melalui Google Play, deklarasikan penggunaan
package visibility sesuai kebijakan Google Play.

Notifikasi hanya diteruskan untuk aplikasi sumber yang dipilih. Isi notifikasi
diproses sementara untuk mengekstrak transaksi; antrean lokal menyimpan data
transaksi terstruktur, bukan teks notifikasi mentah.
