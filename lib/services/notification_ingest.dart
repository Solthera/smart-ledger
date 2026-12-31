import 'dart:async';

import '../data/repositories/bill_reminder_repository.dart';
import '../data/repositories/raw_notification_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../parser/parse_result.dart';
import '../parser/parser_engine.dart';
import '../parser/special_event_detector.dart';
import 'category_rule_service.dart';
import 'dedup_service.dart';
import 'notification_bridge.dart';
import 'wallet_mapper_service.dart';

class NotificationIngest {
  static Future<void> handle(
    RawNotificationRepository repo,
    RawNotificationEvent e, {
    TransactionRepository? txRepo,
    DedupService? dedup,
    CategoryRuleService? categoryRules,
    WalletMapperService? walletMapper,
    BillReminderRepository? billRepo,
  }) async {
    final existingDuplicate = await repo.findRecentDuplicate(
      packageName: e.packageName,
      title: e.title,
      body: e.text,
      receivedAt: e.timestamp,
    );
    if (existingDuplicate != null) return;

    final rawId = await repo.insert(
      deliveryId: e.deliveryId,
      packageName: e.packageName,
      title: e.title,
      body: e.text,
      receivedAt: e.timestamp,
    );
    if (txRepo == null) return;

    final input = RawNotificationInput(
      packageName: e.packageName,
      title: e.title,
      body: e.text,
      timestamp: e.timestamp,
    );

    final special = detectSpecialEvent(input);
    if (special != null) {
      switch (special) {
        case FailedPaymentEvent():
          await repo.updateStatus(rawId, 'failed');
          return;
        case RefundEvent():
          if (special.amount != null) {
            final matches = await txRepo.findInWindow(
              amount: special.amount!,
              direction: 'out',
              occurredAt: e.timestamp,
              window: const Duration(days: 7),
            );
            if (matches.isNotEmpty) {
              await txRepo.deleteById(matches.first.id);
            }
          }
          await repo.updateStatus(rawId, 'refund');
          return;
        case BillDueEvent():
          if (billRepo != null) {
            await billRepo.add(
              title: special.title,
              amount: special.amount,
              dueDate: special.dueDate,
              sourceNotificationId: rawId,
            );
          }
          await repo.updateStatus(rawId, 'bill');
          return;
      }
    }

    final result = ParserEngine.parse(input);

    switch (result) {
      case NoiseResult():
        await repo.updateStatus(rawId, 'noise');
      case TransactionDraft():
        final check = await (dedup ?? DedupService()).checkDuplicate(
          txRepo,
          amount: result.amount,
          direction: result.direction,
          occurredAt: result.occurredAt,
          merchant: result.merchant,
        );
        if (!check.isDuplicate) {
          final categoryId = await categoryRules?.matchCategoryId(
            merchant: result.merchant,
            sourceText: e.text.isNotEmpty ? e.text : e.title,
          );
          final walletId = await walletMapper?.matchWalletId(
            packageName: e.packageName,
            title: e.title,
            sourceText: e.text,
          );
          await txRepo.addFromNotification(
            amount: result.amount,
            direction: result.direction,
            occurredAt: result.occurredAt,
            sourcePackage: e.packageName,
            sourceText: e.text.isNotEmpty ? e.text : e.title,
            rawNotificationId: rawId,
            parserUsed: 'regex',
            confidence: result.confidence,
            merchant: result.merchant,
            categoryId: categoryId,
            walletId: walletId,
          );
        }
        await repo.updateStatus(rawId, 'parsed');
      case NeedsReviewResult():
        // Remains 'needs_review' so it surfaces in Inbox Review.
        break;
    }
  }

  static StreamSubscription<void> start(
    RawNotificationRepository repo,
    Stream<RawNotificationEvent> events, {
    TransactionRepository? txRepo,
    DedupService? dedup,
    CategoryRuleService? categoryRules,
    WalletMapperService? walletMapper,
    BillReminderRepository? billRepo,
    required Future<void> Function(String) acknowledge,
  }) {
    return events
        .asyncMap((event) async {
          await handle(
            repo,
            event,
            txRepo: txRepo,
            dedup: dedup,
            categoryRules: categoryRules,
            walletMapper: walletMapper,
            billRepo: billRepo,
          );
          final id = event.deliveryId;
          if (id != null) await acknowledge(id);
        })
        .listen(null);
  }
}
