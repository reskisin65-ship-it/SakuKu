import '../../wallet/data/wallet_format.dart';
import 'bank_notification_models.dart';

abstract final class NotificationCopy {
  static const notificationsSetting = 'Notifikasi pencatatan';
  static const autoRecordSetting = 'Catat otomatis tanpa konfirmasi';
  static const confirmationChannel = 'Konfirmasi pencatatan';
  static const confirmationChannelDescription =
      'Konfirmasi transaksi dari aplikasi keuangan terhubung';
  static const permissionTitle = 'Izin notifikasi SakuKu';
  static const permissionPromptTitle = 'Izinkan notifikasi pencatatan?';
  static const permissionPromptDescription =
      'SakuKu menggunakan notifikasi untuk konfirmasi transaksi. '
      'Jika ditolak, transaksi tetap tersedia di antrean pencatatan.';
  static const retryFromQueue = 'Buka antrean pencatatan untuk mencoba lagi.';
  static const recordingFailed =
      'Transaksi gagal dicatat. Coba lagi dari antrean pencatatan.';
  static const automaticRecordingFailed =
      'Pencatatan otomatis gagal. Coba lagi dari antrean pencatatan.';
  static const confirmationFailed =
      'Notifikasi konfirmasi gagal ditampilkan. '
      'Transaksi tetap di antrean pencatatan.';

  static String confirmationBody(BankNotificationCandidate candidate) {
    if (candidate.isTransfer) {
      final amount = formatRupiah(candidate.transferAmount ?? candidate.amount);
      final destination = candidate.transferToWalletName ?? 'dompet terhubung';
      final fee = candidate.adminFeeAmount > 0
          ? ' + biaya admin ${formatRupiah(candidate.adminFeeAmount)}'
          : '';
      return 'Transfer $amount ${candidate.sourceName} ke $destination$fee. '
          'Catat?';
    }
    final amount = formatRupiah(candidate.amount);
    return candidate.transactionType == 'pendapatan'
        ? 'Pemasukan $amount ke ${candidate.sourceName}. Catat?'
        : 'Pengeluaran $amount dari ${candidate.sourceName}. Catat?';
  }

  static String automaticRecordingBody(
    BankNotificationCandidate candidate, {
    required bool queuedOffline,
  }) {
    final description = candidate.isTransfer
        ? 'Transfer ${formatRupiah(candidate.transferAmount ?? candidate.amount)} '
              '${candidate.sourceName} ke '
              '${candidate.transferToWalletName ?? 'dompet terhubung'}'
        : candidate.transactionType == 'pendapatan'
        ? 'Pemasukan ${formatRupiah(candidate.amount)} ke ${candidate.sourceName}'
        : 'Pengeluaran ${formatRupiah(candidate.amount)} dari ${candidate.sourceName}';
    final fee = candidate.adminFeeAmount > 0
        ? ' + biaya admin ${formatRupiah(candidate.adminFeeAmount)}'
        : '';
    return queuedOffline
        ? 'Menunggu sinkronisasi: $description$fee.'
        : 'Tercatat: $description$fee.';
  }
}
