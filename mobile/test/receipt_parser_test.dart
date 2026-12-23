import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/transactions/data/receipt_parser.dart';

void main() {
  group('ReceiptParser (A12 Scan Struk OCR)', () {
    test('mengekstrak nama merchant, total belanja, tanggal, dan kategori belanja', () {
      const sampleReceipt = '''
INDOMARET BALIGE
JL. SISINGAMANGARAJA NO. 42
Tanggal: 23/12/2026 14:30
ROTI TAWAR SARI ROTI       16.500
SUSU UHT FULL CREAM        18.000
SUBTOTAL                   34.500
TOTAL BAYAR             Rp 34.500
TUNAI                      50.000
KEMBALI                    15.500
''';

      final result = ReceiptParser.parse(sampleReceipt);

      expect(result.hasAnyData, isTrue);
      expect(result.merchantName, 'INDOMARET BALIGE');
      expect(result.amount, 34500);
      expect(result.date, DateTime(2026, 12, 23));
      expect(result.suggestedCategoryKeywords, contains('belanja'));
    });

    test('mengekstrak struk restoran dengan format desimal dan tanggal YYYY-MM-DD', () {
      const cafeReceipt = '''
KOPI KENANGAN TOBA
2026-11-15
1x Kopi Susu Mantan       24.000,00
1x Croissant              21.000,00
Grand Total               45.000,00
''';

      final result = ReceiptParser.parse(cafeReceipt);

      expect(result.merchantName, 'KOPI KENANGAN TOBA');
      expect(result.amount, 45000);
      expect(result.date, DateTime(2026, 11, 15));
      expect(result.suggestedCategoryKeywords, contains('makan'));
    });

    test('mengekstrak nominal ketika angka total berada di baris bawah label TOTAL', () {
      const splitLineReceipt = '''
SPBU PERTAMINA 14.223.101
20 Des 2026
PERTAMAX 5 LITER
TOTAL
Rp 65.000
''';

      final result = ReceiptParser.parse(splitLineReceipt);

      expect(result.merchantName, 'SPBU PERTAMINA 14.223.101');
      expect(result.amount, 65000);
      expect(result.date, DateTime(2026, 12, 20));
      expect(result.suggestedCategoryKeywords, contains('transport'));
    });

    test('mengembalikan hasil kosong untuk teks tanpa informasi valid', () {
      final result = ReceiptParser.parse('--- *** ---');
      expect(result.hasAnyData, isFalse);
      expect(result.amount, isNull);
      expect(result.date, isNull);
      expect(result.merchantName, isNull);
    });
  });
}