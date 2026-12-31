import 'amount_parser.dart';
import 'noise_filter.dart';
import 'parse_result.dart';

class ParserEngine {
  static const Map<String, (String name, String monogram)> supportedApps = {
    'com.bca': ('BCA mobile', 'BC'),
    'com.bca.mybca.omni.android': ('myBCA', 'MB'),
    'id.bmri.livin': ("Livin' Mandiri", 'LV'),
    'id.bni.wondr': ('wondr by BNI', 'WN'),
    'com.jago.digitalBanking': ('Bank Jago', 'JG'),
    'id.co.bri.brimo': ('BRImo', 'BR'),
    'id.co.bankbkemobile.digitalbank': ('SeaBank', 'SB'),
    'com.bsm.activity2': ('BSI Mobile', 'BS'),
    'com.bcadigital.blu': ('blu by BCA', 'BL'),
    'com.gojek.gopay': ('GoPay', 'GP'),
    'id.co.ovo': ('OVO', 'OV'),
    'id.dana': ('DANA', 'DN'),
    'com.google.android.gm': ('Email Bank (Gmail)', 'GM'),
  };

  static String appDisplayName(String packageName) =>
      supportedApps[packageName]?.$1 ?? packageName;

  static String appMonogram(String packageName) {
    final known = supportedApps[packageName]?.$2;
    if (known != null) return known;
    final clean = packageName.split('.').last.toUpperCase();
    return clean.length >= 2 ? clean.substring(0, 2) : clean;
  }

  /// Boilerplate phrases that contain words like "terima" or "penerima" but do NOT indicate incoming money.
  static final _boilerplatePattern = RegExp(
    r'\b(terima\s*kasih|thank\s*you|pembayaran\s+diterima\s+oleh|diterima\s+oleh|nama\s+penerima|rekening\s+penerima|penerima)\b',
    caseSensitive: false,
  );

  static final _inPattern = RegExp(
    r'\b(dana masuk|uang masuk|saldo masuk|transfer masuk|saldo bertambah|menerima|telah terima|berhasil diterima|dana diterima|uang diterima|transfer diterima|saldo diterima|kredit|top ?up berhasil|isi saldo berhasil|cashback|pengembalian dana|refund)\b',
    caseSensitive: false,
  );

  static final _strongInPattern = RegExp(
    r'\b(dana masuk|uang masuk|saldo masuk|transfer masuk|saldo bertambah|anda telah menerima|kamu menerima|anda menerima|top ?up berhasil|isi saldo berhasil)\b',
    caseSensitive: false,
  );

  static final _outPattern = RegExp(
    r'\b(pembayaran|bayar|dibayar|membayar|transaksi qris|qris|transaksi berhasil|debit|transfer ke|transfer keluar|transfer berhasil|kirim uang|kirim dana|beli|pembelian|tarik tunai|potongan|berhasil dikirim|uang keluar|dana keluar|saldo berkurang)\b',
    caseSensitive: false,
  );

  static final _strongOutPattern = RegExp(
    r'\b(qris|pembayaran|bayar|dibayar|membayar|transfer ke|transfer keluar|debit|tarik tunai|uang keluar|dana keluar|saldo berkurang)\b',
    caseSensitive: false,
  );

  static String _sanitizeForDirection(String text) =>
      text.replaceAll(_boilerplatePattern, ' ');

  static String? _resolveDirection(String text) {
    final cleaned = _sanitizeForDirection(text);
    final isIn = _inPattern.hasMatch(cleaned);
    final isOut = _outPattern.hasMatch(cleaned);
    if (isIn && !isOut) return 'in';
    if (isOut && !isIn) return 'out';
    if (isIn && isOut) {
      final strongIn = _strongInPattern.hasMatch(cleaned);
      final strongOut = _strongOutPattern.hasMatch(cleaned);
      if (strongOut && !strongIn) return 'out';
      if (strongIn && !strongOut) return 'in';
    }
    return null;
  }

  static final _merchantPattern = RegExp(
    r'(?:\b(?:ke|di|dari|merchant)\b\s+)([A-Za-z0-9][A-Za-z0-9 &.\-/]{1,40}?)(?=\s+(?:via|pada|sebesar|dengan|senilai|tgl|tanggal|rp|idr|berhasil|sukses|gagal)\b|[.,;\n]|$)',
    caseSensitive: false,
  );

  static ParseResult parse(RawNotificationInput input) {
    final noise = checkNoise(input);
    if (noise != null) return noise;

    final combined = input.combinedText;
    final amount = parseRupiahAmount(combined);
    if (amount == null || amount <= 0) {
      return const NeedsReviewResult(reason: 'nominal_not_found');
    }

    final direction = _resolveDirection(combined);
    if (direction == null) {
      return const NeedsReviewResult(reason: 'direction_ambiguous');
    }

    final merchant = extractMerchant(combined);
    return TransactionDraft(
      amount: amount,
      direction: direction,
      merchant: merchant,
      occurredAt: input.timestamp,
      confidence: merchant != null ? 0.92 : 0.82,
    );
  }

  static String? extractMerchant(String text) {
    final match = _merchantPattern.firstMatch(text);
    final raw = match?.group(1)?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (RegExp(r'^(rekening|saldo|dompet|anda)$', caseSensitive: false)
        .hasMatch(raw)) {
      return null;
    }
    return raw;
  }

  /// Best-effort draft for prefilling confirmation sheets on needs_review items.
  static TransactionDraft? tryBestEffortDraft(RawNotificationInput input) {
    final result = parse(input);
    if (result is TransactionDraft) return result;
    final combined = input.combinedText;
    final amount = parseRupiahAmount(combined);
    if (amount == null || amount <= 0) return null;
    final resolved = _resolveDirection(combined);
    final direction = resolved ?? 'out';
    return TransactionDraft(
      amount: amount,
      direction: direction,
      merchant: extractMerchant(combined),
      occurredAt: input.timestamp,
      confidence: 0.5,
    );
  }
}
