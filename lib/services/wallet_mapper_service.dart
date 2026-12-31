import '../data/database/app_database.dart';

class WalletMapperService {
  final AppDatabase db;

  WalletMapperService(this.db);

  static const _packageKeywords = <String, List<String>>{
    'com.gojek.gopay': ['gopay', 'gojek'],
    'id.bmri.livin': ['livin', 'mandiri'],
    'id.bni.wondr': ['wondr', 'bni'],
    'com.jago.digitalBanking': ['jago'],
    'com.bca': ['bca'],
    'com.bca.mybca.omni.android': ['mybca', 'bca'],
    'id.co.bri.brimo': ['brimo', 'bri'],
    'id.co.bankbkemobile.digitalbank': ['seabank', 'sea bank'],
    'com.bsm.activity2': ['bsi'],
    'com.bcadigital.blu': ['blu'],
    'id.co.ovo': ['ovo'],
    'id.dana': ['dana'],
  };

  /// Resolves the best matching wallet ID for a notification source package
  /// and text (including Gmail bank emails). Falls back to default wallet.
  Future<int?> matchWalletId({
    required String packageName,
    String? title,
    String? sourceText,
  }) async {
    final wallets = await db.select(db.wallets).get();
    if (wallets.isEmpty) return null;

    // 1. Direct match by packageName keywords
    final pkgKws = _packageKeywords[packageName];
    if (pkgKws != null) {
      for (final w in wallets) {
        final wLower = w.name.toLowerCase();
        if (pkgKws.any((kw) => wLower.contains(kw))) {
          return w.id;
        }
      }
    }

    // 2. For Gmail or unknown packages, match wallet name in title/body
    final combined = '${title ?? ''} ${sourceText ?? ''}'.toLowerCase();
    if (combined.trim().isNotEmpty) {
      for (final w in wallets) {
        if (w.isDefault) continue;
        final tokens = w.name
            .toLowerCase()
            .split(RegExp(r'[^a-z0-9]+'))
            .where((t) => t.length >= 3);
        if (tokens.any((t) => combined.contains(t))) {
          return w.id;
        }
      }
    }

    return wallets.where((w) => w.isDefault).firstOrNull?.id ?? wallets.first.id;
  }
}
