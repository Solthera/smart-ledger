import '../data/database/app_database.dart';

class ParserAnomaly {
  final String packageName;
  final int failedCount;
  final List<String> sampleTexts;

  const ParserAnomaly({
    required this.packageName,
    required this.failedCount,
    required this.sampleTexts,
  });
}

class AnomalyDetector {
  /// Detects per-package parser degradation locally:
  /// >= 5 `needs_review` notifications within 7 days OR >= 3 consecutive `needs_review`.
  static List<ParserAnomaly> detect(
    List<RawNotification> notifications, {
    DateTime? now,
  }) {
    final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 7));
    final byPkg = <String, List<RawNotification>>{};
    for (final n in notifications) {
      byPkg.putIfAbsent(n.packageName, () => []).add(n);
    }

    final anomalies = <ParserAnomaly>[];
    for (final entry in byPkg.entries) {
      final list = List<RawNotification>.from(entry.value)
        ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

      final recentFailed = list
          .where(
            (n) =>
                n.parseStatus == 'needs_review' &&
                !n.receivedAt.isBefore(cutoff),
          )
          .toList();

      var consecutiveFailed = 0;
      for (final n in list) {
        if (n.parseStatus == 'needs_review') {
          consecutiveFailed++;
        } else {
          break;
        }
      }

      if (recentFailed.length >= 5 || consecutiveFailed >= 3) {
        final samples = list
            .where((n) => n.parseStatus == 'needs_review')
            .take(3)
            .map((n) => _maskSensitive(n.body.isNotEmpty ? n.body : n.title))
            .toList();
        anomalies.add(
          ParserAnomaly(
            packageName: entry.key,
            failedCount: recentFailed.length >= 5
                ? recentFailed.length
                : consecutiveFailed,
            sampleTexts: samples,
          ),
        );
      }
    }
    return anomalies;
  }

  static String _maskSensitive(String text) {
    return text.replaceAllMapped(
      RegExp(r'\b\d{8,}\b'),
      (_) => '****',
    );
  }
}
