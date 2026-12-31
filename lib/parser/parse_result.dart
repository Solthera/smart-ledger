class RawNotificationInput {
  final String packageName;
  final String title;
  final String body;
  final DateTime timestamp;

  const RawNotificationInput({
    required this.packageName,
    required this.title,
    required this.body,
    required this.timestamp,
  });

  String get combinedText => '$title $body'.trim();
}

sealed class ParseResult {
  const ParseResult();
}

class TransactionDraft extends ParseResult {
  final int amount;
  final String direction; // 'in' | 'out'
  final String? merchant;
  final DateTime occurredAt;
  final double confidence;

  const TransactionDraft({
    required this.amount,
    required this.direction,
    this.merchant,
    required this.occurredAt,
    this.confidence = 0.9,
  });
}

class NoiseResult extends ParseResult {
  final String reason;

  const NoiseResult({required this.reason});
}

class NeedsReviewResult extends ParseResult {
  final String reason;

  const NeedsReviewResult({required this.reason});
}
