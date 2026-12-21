import 'package:flutter_test/flutter_test.dart';
import 'package:sakuku/features/wallet/data/wallet_format.dart';

void main() {
  test('formatRupiah groups thousands', () {
    expect(formatRupiah(1250000), 'Rp 1.250.000');
    expect(formatRupiah(0), 'Rp 0');
  });
}
