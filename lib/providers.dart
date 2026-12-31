import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/database/app_database.dart';
import 'data/repositories/bill_reminder_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/raw_notification_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'data/repositories/wallet_repository.dart';
import 'services/app_update_service.dart';
import 'services/book_query_service.dart';
import 'services/bill_notification_service.dart';
import 'services/category_rule_service.dart';
import 'services/data_export_service.dart';
import 'services/dedup_service.dart';
import 'services/receipt_ocr_service.dart';
import 'services/wallet_mapper_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(databaseProvider)),
);

final rawNotificationRepositoryProvider = Provider<RawNotificationRepository>(
  (ref) => RawNotificationRepository(ref.watch(databaseProvider)),
);

final billReminderRepositoryProvider = Provider<BillReminderRepository>(
  (ref) => BillReminderRepository(ref.watch(databaseProvider)),
);

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

final dedupServiceProvider = Provider<DedupService>((ref) => DedupService());

final categoryRuleServiceProvider = Provider<CategoryRuleService>(
  (ref) => CategoryRuleService(ref.watch(databaseProvider)),
);

final receiptOcrServiceProvider = Provider<ReceiptOcrService>(
  (ref) => ReceiptOcrService(),
);

final billNotificationServiceProvider = Provider<BillNotificationService>(
  (ref) => BillNotificationService(),
);

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (ref) => AppUpdateService(),
);

final bookQueryEngineProvider = Provider<BookQueryEngine>(
  (ref) => LocalBookQueryEngine(ref.watch(databaseProvider)),
);

final walletMapperServiceProvider = Provider<WalletMapperService>(
  (ref) => WalletMapperService(ref.watch(databaseProvider)),
);

final dataExportServiceProvider = Provider<DataExportService>(
  (ref) => DataExportService(ref.watch(databaseProvider)),
);

final availableUpdateProvider = FutureProvider<AppUpdateInfo?>((ref) async {
  return ref
      .read(appUpdateServiceProvider)
      .checkForUpdate(AppUpdateService.defaultUpdateRepo);
});

final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

final historyCategoryFilterProvider = StateProvider<int?>((ref) => null);

final historyDirectionFilterProvider = StateProvider<String>((ref) => 'all');

final transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchAll();
});

final rawNotificationsStreamProvider = StreamProvider<List<RawNotification>>((
  ref,
) {
  return ref.watch(rawNotificationRepositoryProvider).watchAll();
});

final needsReviewNotificationsProvider = StreamProvider<List<RawNotification>>((
  ref,
) {
  return ref.watch(rawNotificationRepositoryProvider).watchNeedsReview();
});

final refundFailedNotificationsProvider = StreamProvider<List<RawNotification>>(
  (ref) {
    return ref.watch(rawNotificationRepositoryProvider).watchRefundAndFailed();
  },
);

final unpaidBillsStreamProvider = StreamProvider<List<BillReminder>>((ref) {
  return ref.watch(billReminderRepositoryProvider).watchUnpaid();
});

final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchAll();
});

final categoryRulesStreamProvider = StreamProvider<List<CategoryRule>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.categoryRules).watch();
});

final walletsStreamProvider = StreamProvider<List<Wallet>>((ref) {
  return ref.watch(walletRepositoryProvider).watchAll();
});
