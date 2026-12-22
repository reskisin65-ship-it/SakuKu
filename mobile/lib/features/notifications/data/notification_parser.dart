import 'bank_notification_models.dart';

class NotificationParser {
  const NotificationParser._();

  static BankNotificationCandidate? parse(
    BankNotificationSource source,
    NotificationEvent event,
  ) {
    final text = event.combinedText;
    final normalized = text.toLowerCase();
    if (_isIgnored(normalized)) {
      return null;
    }

    final amount = _extractAmount(text);
    if (amount == null || amount <= 0) {
      return null;
    }

    final merchant = _extractMerchant(text);
    return BankNotificationCandidate(
      sourceId: source.id,
      postTime: event.postTime,
      amount: amount,
      merchant: merchant,
      suggestedCategoryName: _suggestCategory(merchant),
      walletId: null,
    );
  }

  static bool _isIgnored(String text) {
    final otp = RegExp(r'\b(otp|kode verifikasi|verification code)\b')
        .hasMatch(text);
    final promo = RegExp(r'\b(promo|cashback|hadiah|poin|reward)\b')
        .hasMatch(text);
    final transactionKeyword = RegExp(
      r'\b(debit|transaksi|pembayaran|bayar|dibayar|transfer|tarik|'
      r'belanja|purchase|payment)\b',
    ).hasMatch(text);
    final balanceOnly =
        RegExp(r'\bsaldo\b').hasMatch(text) && !transactionKeyword;
    return otp || promo || balanceOnly;
  }

  static double? _extractAmount(String text) {
    final match = RegExp(
      r'Rp\s*([0-9][0-9.,]*)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) {
      return null;
    }
    var value = match.group(1)!;
    if (value.contains(',')) {
      value = value.replaceAll('.', '').replaceAll(',', '.');
    } else if (value.contains('.')) {
      final segments = value.split('.');
      if (segments.length == 2 && segments.last.length <= 2) {
        value = value.replaceAll('.', '.');
      } else {
        value = value.replaceAll('.', '');
      }
    }
    return double.tryParse(value);
  }

  static String? _extractMerchant(String text) {
    final match = RegExp(
      r"(?:ke|di|pada|merchant|tujuan)\s+"
      r"([A-Za-z0-9][A-Za-z0-9 .&'/ -]{1,60}?)"
      r"(?:\s+(?:berhasil|pada|tanggal|sisa|sebesar)|[.!]|$)",
      caseSensitive: false,
    ).firstMatch(text);
    final merchant = match?.group(1)?.trim();
    if (merchant == null || merchant.isEmpty) {
      return null;
    }
    return merchant;
  }

  static String _suggestCategory(String? merchant) {
    final value = merchant?.toLowerCase() ?? '';
    if (RegExp(
      r'(indomaret|alfamart|superindo|makan|resto|cafe|coffee|'
      r'gofood|grabfood|warung)',
    ).hasMatch(value)) {
      return 'Makan dan Minum';
    }
    if (RegExp(r'(gojek|grab|taksi|tol|parkir|bensin|spbu|transport)')
        .hasMatch(value)) {
      return 'Transportasi';
    }
    if (RegExp(r'(tokopedia|shopee|lazada|blibli|mall|belanja)')
        .hasMatch(value)) {
      return 'Belanja';
    }
    return 'Lainnya';
  }
}
