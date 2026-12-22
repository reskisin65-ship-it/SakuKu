import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/notifications/data/bank_notification_models.dart';
import 'package:sakuku/features/notifications/data/notification_parser.dart';

void main() {
  test('maps current bank app packages and rejects removed package IDs', () {
    expect(bankNotificationSourceForPackage('id.bni.wondr')?.id, 'bni');
    expect(bankNotificationSourceForPackage('src.com.bni')?.id, 'bni');
    expect(bankNotificationSourceForPackage('id.bmri.livin')?.id, 'mandiri');
    expect(
      bankNotificationSourceForPackage('id.co.bankbkemobile.digitalbank')?.id,
      'seabank',
    );

    expect(bankNotificationSourceForPackage('com.bni'), isNull);
    expect(
      bankNotificationSourceForPackage('com.bankmandiri.mandirionline'),
      isNull,
    );
    expect(bankNotificationSourceForPackage('com.seabank.seabank'), isNull);
  });

  test('extracts BNI debit amount and merchant', () {
    final candidate = NotificationParser.parse(
      bankNotificationSources[0],
      NotificationEvent(
        packageName: 'id.bni.wondr',
        postTime: 1766372400000,
        title: null,
        text:
            'Debit Rp1.250.500,00 ke PT TOKO FIKTIF. '
            'Sisa saldo Rp2.000.000.',
        subText: null,
        bigText: null,
      ),
    );

    expect(candidate?.amount, 1250500);
    expect(candidate?.merchant, 'PT TOKO FIKTIF');
    expect(candidate?.suggestedCategoryName, 'Lainnya');
  });

  test('extracts Mandiri transaction amount and merchant', () {
    final candidate = NotificationParser.parse(
      bankNotificationSources[1],
      NotificationEvent(
        packageName: 'id.bmri.livin',
        postTime: 1766372400000,
        title: null,
        text:
            'Transaksi Rp 875.000 berhasil di TOKO FIKTIF '
            'pada 22/12/2026.',
        subText: null,
        bigText: null,
      ),
    );

    expect(candidate?.amount, 875000);
    expect(candidate?.merchant, 'TOKO FIKTIF');
  });

  test('extracts SeaBank payment amount and merchant', () {
    final candidate = NotificationParser.parse(
      bankNotificationSources[2],
      NotificationEvent(
        packageName: 'id.co.bankbkemobile.digitalbank',
        postTime: 1766372400000,
        title: null,
        text: 'Pembayaran Rp99.999 ke MERCHANT FIKTIF berhasil.',
        subText: null,
        bigText: null,
      ),
    );

    expect(candidate?.amount, 99999);
    expect(candidate?.merchant, 'MERCHANT FIKTIF');
  });

  test('ignores OTP, promo, and balance-only notifications', () {
    final source = bankNotificationSources[0];
    final otp = NotificationEvent(
      packageName: 'src.com.bni',
      postTime: 1766372400000,
      title: null,
      text: 'Kode OTP 123456 untuk transaksi fiktif.',
      subText: null,
      bigText: null,
    );
    final promo = NotificationEvent(
      packageName: 'src.com.bni',
      postTime: 1766372400000,
      title: null,
      text: 'Promo cashback Rp50.000 untuk pengguna fiktif.',
      subText: null,
      bigText: null,
    );
    final balance = NotificationEvent(
      packageName: 'src.com.bni',
      postTime: 1766372400000,
      title: null,
      text: 'Saldo rekening Anda Rp2.000.000.',
      subText: null,
      bigText: null,
    );

    expect(NotificationParser.parse(source, otp), isNull);
    expect(NotificationParser.parse(source, promo), isNull);
    expect(NotificationParser.parse(source, balance), isNull);
  });
}
