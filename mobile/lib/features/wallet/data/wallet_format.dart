const hiddenBalance = 'Rp ••••••';

// Mata uang pilihan pengguna, diisi dari data profil
String activeCurrency = 'IDR';

const currencySymbols = {'IDR': 'Rp', 'USD': r'$', 'SGD': r'S$', 'MYR': 'RM'};

String formatRupiah(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    final remaining = digits.length - index;
    buffer.write(digits[index]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write('.');
    }
  }
  final symbol = currencySymbols[activeCurrency] ?? activeCurrency;
  return activeCurrency == 'IDR' ? '$symbol$buffer' : '$symbol $buffer';
}