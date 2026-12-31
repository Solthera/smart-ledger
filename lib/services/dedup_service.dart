import '../data/repositories/transaction_repository.dart';

class DedupResult {
  final bool isDuplicate;
  final int? matchedTransactionId;

  const DedupResult({required this.isDuplicate, this.matchedTransactionId});
}

class DedupService {
  Future<DedupResult> checkDuplicate(
    TransactionRepository repo, {
    required int amount,
    required String direction,
    required DateTime occurredAt,
    String? merchant,
    Duration window = const Duration(minutes: 5),
  }) async {
    final candidates = await repo.findInWindow(
      amount: amount,
      direction: direction,
      occurredAt: occurredAt,
      window: window,
    );
    if (candidates.isEmpty) {
      return const DedupResult(isDuplicate: false);
    }

    final normIncoming = _normalize(merchant);
    for (final existing in candidates) {
      final normExisting = _normalize(existing.merchant);
      if (normIncoming.isEmpty ||
          normExisting.isEmpty ||
          normIncoming == normExisting ||
          normIncoming.contains(normExisting) ||
          normExisting.contains(normIncoming)) {
        return DedupResult(
          isDuplicate: true,
          matchedTransactionId: existing.id,
        );
      }
    }
    return const DedupResult(isDuplicate: false);
  }

  String _normalize(String? value) {
    if (value == null) return '';
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }
}
