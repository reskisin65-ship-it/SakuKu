import 'bank_notification_models.dart';

class NotificationParser {
  const NotificationParser._();

  static BankNotificationCandidate? parse(
    NotificationSource source,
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
    final transactionType = _transactionType(text, source.kind);
    if (transactionType == null) {
      return null;
    }

    final merchant = _extractMerchant(text);
    return BankNotificationCandidate(
      sourceId: event.packageName,
      sourceLabel: source.label,
      postTime: event.postTime,
      transactionDate: _extractTransactionTime(text, event.postTime),
      amount: amount,
      merchant: merchant,
      suggestedCategoryName: _suggestCategory(merchant, transactionType),
      transactionType: transactionType,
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
      r'belanja|purchase|payment|masuk|diterima|menerima|received|credited|'
      r'top[\s-]?up|qris|pembelian|beli)\b',
    ).hasMatch(text);
    final balanceOnly =
        RegExp(r'\bsaldo\b').hasMatch(text) && !transactionKeyword;
    return otp || promo || balanceOnly;
  }

  static String? _transactionType(String text, NotificationSourceKind kind) {
    final normalized = text.toLowerCase();
    final incoming = RegExp(
      r'\b(dana masuk|uang masuk|transfer masuk|masuk|diterima|menerima|'
      r'received|credited)\b',
    ).hasMatch(normalized);
    if (incoming) {
      return 'pendapatan';
    }

    final topUp = RegExp(r'\btop[\s-]?up\b').hasMatch(normalized);
    final successful = RegExp(r'\b(berhasil|sukses|success|completed)\b')
        .hasMatch(normalized);
    if (kind == NotificationSourceKind.eWallet && topUp && successful) {
      return 'pendapatan';
    }

    final outgoing = RegExp(
      r'\b(pembayaran|bayar|dibayar|transfer|debit|pembelian|beli|qris|'
      r'purchase|payment|paid|sent|withdrawal)\b',
    ).hasMatch(normalized);
    if (outgoing || topUp) {
      return 'pengeluaran';
    }
    return null;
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
      r"\b(?:ke|di|merchant|tujuan|to|at)\s+"
      r"([A-Za-z0-9][A-Za-z0-9 .&'/ -]{1,60}?)"
      r"(?:\s+(?:berhasil|pada|tanggal|sisa|sebesar|senilai|sejumlah)|[.!]|$)",
      caseSensitive: false,
    ).firstMatch(text);
    final merchant = match?.group(1)?.trim();
    if (merchant == null || merchant.isEmpty) {
      return null;
    }
    return merchant;
  }

  static DateTime _extractTransactionTime(String text, int fallbackPostTime) {
    final fallback = DateTime.fromMillisecondsSinceEpoch(fallbackPostTime);
    int? day;
    int? month;
    int? year;

    final namedDate = RegExp(
      r'\b(\d{1,2})\s+([a-z]+)\s+(\d{4})\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (namedDate != null) {
      const months = {
        'jan': 1,
        'january': 1,
        'feb': 2,
        'february': 2,
        'mar': 3,
        'march': 3,
        'apr': 4,
        'april': 4,
        'may': 5,
        'mei': 5,
        'jun': 6,
        'june': 6,
        'jul': 7,
        'july': 7,
        'aug': 8,
        'agu': 8,
        'august': 8,
        'sep': 9,
        'september': 9,
        'oct': 10,
        'okt': 10,
        'october': 10,
        'nov': 11,
        'november': 11,
        'dec': 12,
        'des': 12,
        'december': 12,
      };
      day = int.tryParse(namedDate.group(1)!);
      month = months[namedDate.group(2)!.toLowerCase()];
      year = int.tryParse(namedDate.group(3)!);
    } else {
      final numericDate = RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b')
          .firstMatch(text);
      final isoDate = RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b')
          .firstMatch(text);
      if (numericDate != null) {
        day = int.tryParse(numericDate.group(1)!);
        month = int.tryParse(numericDate.group(2)!);
        year = int.tryParse(numericDate.group(3)!);
      } else if (isoDate != null) {
        year = int.tryParse(isoDate.group(1)!);
        month = int.tryParse(isoDate.group(2)!);
        day = int.tryParse(isoDate.group(3)!);
      }
    }

    if (day == null ||
        month == null ||
        year == null ||
        month < 1 ||
        month > 12) {
      return fallback;
    }
    final time = RegExp(r'\b(\d{1,2}):(\d{2})(?::(\d{2}))?\b').firstMatch(text);
    final hour = time == null ? fallback.hour : int.parse(time.group(1)!);
    final minute = time == null ? fallback.minute : int.parse(time.group(2)!);
    final second = time?.group(3) == null
        ? fallback.second
        : int.parse(time!.group(3)!);
    final result = DateTime(year, month, day, hour, minute, second);
    if (result.year != year || result.month != month || result.day != day) {
      return fallback;
    }
    return result;
  }

  static String _suggestCategory(String? merchant, String transactionType) {
    if (transactionType == 'pendapatan') {
      return 'Lainnya';
    }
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
