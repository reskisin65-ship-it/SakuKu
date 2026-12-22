import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_parser.dart';

void main() {
  test('maps verified preset packages to the correct sources', () {
    const expected = {
      'com.bca': 'bca',
      'id.co.bri.brimo': 'bri',
      'id.bni.wondr': 'bni',
      'src.com.bni': 'bni',
      'id.bmri.livin': 'mandiri',
      'id.co.bankbkemobile.digitalbank': 'seabank',
      'com.jago.digitalBanking': 'jago',
      'com.bcadigital.blu': 'blu',
      'net.myinfosys.PermataMobileX': 'permata',
      'id.co.cimbniaga.mobile.android': 'cimb',
      'com.dbank.mobile': 'danamon',
      'id.co.btn.mobilebanking.android': 'btn',
      'co.id.bankbsi.superapp': 'bsi',
      'id.dana': 'dana',
      'ovo.id': 'ovo',
      'com.gojek.gopay': 'gopay',
      'com.shopeepay.id': 'shopeepay',
      'com.telkom.mwallet': 'linkaja',
    };

    for (final entry in expected.entries) {
      expect(
        notificationSourcePresetForPackage(entry.key)?.id,
        entry.value,
        reason: '${entry.key} should map to ${entry.value}',
      );
    }
    expect(notificationSourcePresets, hasLength(17));
  });

  test('enables only selected preset and custom app packages', () {
    expect(
      notificationPackagesForSelections({'bni': 1, 'org.fictional.wallet': 2})
          .toSet(),
      {'id.bni.wondr', 'src.com.bni', 'org.fictional.wallet'},
    );
  });

  test('extracts SeaBank realtime transfer amount and text date', () {
    final source = notificationSourcePresetForId('seabank')!;
    final candidate = NotificationParser.parse(
      source,
      _event(
        packageName: 'id.co.bankbkemobile.digitalbank',
        title: 'Realtime Transfer',
        text:
            'Simulasi fiktif: Kamu baru melakukan transfer real-time '
            'senilai Rp20.000 pada 22 Dec 2026 10:15 WIB.',
        postTime: DateTime(2026, 12, 22, 10, 16).millisecondsSinceEpoch,
      ),
    );

    expect(candidate?.amount, 20000);
    expect(candidate?.transactionType, 'pengeluaran');
    expect(candidate?.merchant, isNull);
    expect(
      candidate?.postTime,
      DateTime(2026, 12, 22, 10, 16).millisecondsSinceEpoch,
    );
    expect(candidate?.transactionDate, DateTime(2026, 12, 22, 10, 15));
    final storedFields = candidate!.toRow();
    expect(storedFields['source_id'], 'id.co.bankbkemobile.digitalbank');
    expect(storedFields['transaction_type'], 'pengeluaran');
    expect(storedFields, isNot(contains('text')));
    expect(storedFields, isNot(contains('title')));
  });

  test('parses an outgoing transaction from a custom selected app', () {
    const source = NotificationSource(
      id: 'org.fictional.wallet',
      label: 'Dompet Fiktif',
      packages: ['org.fictional.wallet'],
      kind: NotificationSourceKind.custom,
    );
    final candidate = NotificationParser.parse(
      source,
      _event(
        packageName: 'org.fictional.wallet',
        title: 'Payment',
        text: 'Pembayaran simulasi fiktif Rp8.500 to MERCHANT FIKTIF.',
      ),
    );

    expect(candidate?.sourceName, 'Dompet Fiktif');
    expect(candidate?.amount, 8500);
    expect(candidate?.merchant, 'MERCHANT FIKTIF');
    expect(candidate?.transactionType, 'pengeluaran');
  });

  test('extracts a fictional outgoing QRIS payment', () {
    final source = notificationSourcePresetForId('bca')!;
    final candidate = NotificationParser.parse(
      source,
      _event(
        packageName: 'com.bca',
        title: 'Pembayaran QRIS',
        text: 'Pembayaran fiktif Rp35.500 di TOKO FIKTIF berhasil.',
      ),
    );

    expect(candidate?.amount, 35500);
    expect(candidate?.merchant, 'TOKO FIKTIF');
    expect(candidate?.transactionType, 'pengeluaran');
  });

  test('classifies fictional incoming funds as income', () {
    final source = notificationSourcePresetForId('dana')!;
    final candidate = NotificationParser.parse(
      source,
      _event(
        packageName: 'id.dana',
        title: 'Dana masuk',
        text: 'Simulasi fiktif: Kamu menerima Rp125.000 dari PENGIRIM FIKTIF.',
      ),
    );

    expect(candidate?.amount, 125000);
    expect(candidate?.transactionType, 'pendapatan');
  });

  test('classifies bank top-up as expense and wallet top-up as income', () {
    final bankTopUp = NotificationParser.parse(
      notificationSourcePresetForId('bni')!,
      _event(
        packageName: 'id.bni.wondr',
        title: 'Top up e-wallet',
        text: 'Top up simulasi fiktif Rp20.000 berhasil.',
      ),
    );
    final walletTopUp = NotificationParser.parse(
      notificationSourcePresetForId('ovo')!,
      _event(
        packageName: 'ovo.id',
        title: 'Top up berhasil',
        text: 'Top up simulasi fiktif Rp20.000 berhasil.',
      ),
    );

    expect(bankTopUp?.transactionType, 'pengeluaran');
    expect(walletTopUp?.transactionType, 'pendapatan');
  });

  test('classifies custom e-wallet top-up as income', () {
    const source = NotificationSource(
      id: 'org.fictional.wallet',
      label: 'Dompet Fiktif',
      packages: ['org.fictional.wallet'],
      kind: NotificationSourceKind.eWallet,
    );
    final candidate = NotificationParser.parse(
      source,
      _event(
        packageName: 'org.fictional.wallet',
        title: 'Top up berhasil',
        text: 'Top up simulasi fiktif Rp20.000 berhasil.',
      ),
    );

    expect(candidate?.transactionType, 'pendapatan');
  });

  test(
    'ignores fictional OTP, promo, balance-only, and no-amount messages',
    () {
      final source = notificationSourcePresetForId('bni')!;
      final otp = _event(
        packageName: 'src.com.bni',
        title: 'Kode OTP',
        text: 'Kode OTP fiktif 654321 untuk simulasi.',
      );
      final promo = _event(
        packageName: 'src.com.bni',
        title: 'Promo fiktif',
        text: 'Promo cashback fiktif Rp50.000.',
      );
      final balance = _event(
        packageName: 'src.com.bni',
        title: 'Informasi saldo fiktif',
        text: 'Saldo simulasi fiktif Rp2.000.000.',
      );
      final noAmount = _event(
        packageName: 'src.com.bni',
        title: 'Transfer fiktif berhasil',
        text: 'Transfer simulasi fiktif berhasil.',
      );

      expect(NotificationParser.parse(source, otp), isNull);
      expect(NotificationParser.parse(source, promo), isNull);
      expect(NotificationParser.parse(source, balance), isNull);
      expect(NotificationParser.parse(source, noAmount), isNull);
    },
  );
}

NotificationEvent _event({
  required String packageName,
  required String title,
  required String text,
  int? postTime,
}) {
  return NotificationEvent(
    packageName: packageName,
    postTime: postTime ?? DateTime(2026, 12, 22, 9).millisecondsSinceEpoch,
    title: title,
    text: text,
    subText: null,
    bigText: null,
  );
}
