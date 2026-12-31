import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';
import '../data/database/seed.dart';

class DataExportService {
  static const _channel = MethodChannel('com.catatuang/data_io');

  final AppDatabase db;

  DataExportService(this.db);

  static String escapeCsv(String? value) {
    final s = value ?? '';
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  Future<String> buildTransactionsCsv() async {
    final txs = await (db.select(
      db.transactions,
    )..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])).get();
    final cats = await db.select(db.categories).get();
    final wallets = await db.select(db.wallets).get();

    final catMap = {for (final c in cats) c.id: c.name};
    final walletMap = {for (final w in wallets) w.id: w.name};

    final buf = StringBuffer();
    buf.writeln('Tanggal,Arah,Nominal,Kategori,Dompet,Merchant,Catatan,Sumber');
    for (final tx in txs) {
      final dateStr = tx.occurredAt.toIso8601String();
      final dirStr = tx.direction == 'in' ? 'Pemasukan' : 'Pengeluaran';
      final catStr = catMap[tx.categoryId] ?? 'Lainnya';
      final walletStr = walletMap[tx.walletId] ?? 'Tunai (Cash)';
      buf.writeln(
        [
          escapeCsv(dateStr),
          escapeCsv(dirStr),
          tx.amount.toString(),
          escapeCsv(catStr),
          escapeCsv(walletStr),
          escapeCsv(tx.merchant),
          escapeCsv(tx.note),
          escapeCsv(tx.sourcePackage ?? tx.parserUsed),
        ].join(','),
      );
    }
    return buf.toString();
  }

  Future<String> exportCsvAndShare() async {
    final csv = await buildTransactionsCsv();
    final dir = await getTemporaryDirectory();
    final exportDir = Directory('${dir.path}/exports');
    if (!exportDir.existsSync()) exportDir.createSync(recursive: true);
    final stamp = _dateStamp(DateTime.now());
    final file = File('${exportDir.path}/smart-ledger-transaksi-$stamp.csv');
    await file.writeAsString(csv);
    await _shareFile(file.path, 'text/csv', 'Ekspor transaksi (CSV)');
    return file.path;
  }

  Future<String> buildBackupJson() async {
    final wallets = await db.select(db.wallets).get();
    final cats = await db.select(db.categories).get();
    final rules = await db.select(db.categoryRules).get();
    final txs = await db.select(db.transactions).get();
    final bills = await db.select(db.billReminders).get();

    final payload = {
      'app': 'smart_ledger',
      'schemaVersion': 5,
      'exportedAt': DateTime.now().toIso8601String(),
      'wallets': wallets
          .map(
            (w) => {
              'id': w.id,
              'name': w.name,
              'initialBalance': w.initialBalance,
              'isDefault': w.isDefault,
            },
          )
          .toList(),
      'categories': cats
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'icon': c.icon,
              'type': c.type,
              'isDefault': c.isDefault,
              'isLocked': c.isLocked,
            },
          )
          .toList(),
      'categoryRules': rules
          .map(
            (r) => {
              'keyword': r.keyword,
              'categoryId': r.categoryId,
            },
          )
          .toList(),
      'transactions': txs
          .map(
            (t) => {
              'amount': t.amount,
              'direction': t.direction,
              'categoryId': t.categoryId,
              'walletId': t.walletId,
              'merchant': t.merchant,
              'note': t.note,
              'occurredAt': t.occurredAt.millisecondsSinceEpoch,
              'sourcePackage': t.sourcePackage,
              'sourceText': t.sourceText,
              'parserUsed': t.parserUsed,
              'confidence': t.confidence,
              'isEdited': t.isEdited,
            },
          )
          .toList(),
      'billReminders': bills
          .map(
            (b) => {
              'title': b.title,
              'billType': b.billType,
              'amount': b.amount,
              'tenorMonths': b.tenorMonths,
              'paidMonths': b.paidMonths,
              'dueDate': b.dueDate.millisecondsSinceEpoch,
              'frequency': b.frequency,
              'isPaid': b.isPaid,
            },
          )
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<String> exportBackupAndShare() async {
    final jsonStr = await buildBackupJson();
    final dir = await getTemporaryDirectory();
    final exportDir = Directory('${dir.path}/exports');
    if (!exportDir.existsSync()) exportDir.createSync(recursive: true);
    final stamp = _dateStamp(DateTime.now());
    final file = File('${exportDir.path}/smart-ledger-backup-$stamp.json');
    await file.writeAsString(jsonStr);
    await _shareFile(file.path, 'application/json', 'Backup Smart Ledger');
    return file.path;
  }

  Future<String?> pickBackupFileContents() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } catch (_) {
      return null;
    }
  }

  Future<int> restoreBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'smart_ledger') {
      throw const FormatException('Format file backup tidak valid.');
    }

    var restoredTxCount = 0;
    await db.transaction(() async {
      await db.delete(db.transactions).go();
      await db.delete(db.billReminders).go();
      await db.delete(db.categoryRules).go();
      await db.delete(db.categories).go();
      await db.delete(db.wallets).go();

      final walletIdMap = <int, int>{};
      final wallets = (decoded['wallets'] as List?) ?? const [];
      for (final item in wallets) {
        if (item is! Map) continue;
        final oldId = item['id'] as int?;
        final newId = await db
            .into(db.wallets)
            .insert(
              WalletsCompanion.insert(
                name: (item['name'] as String?) ?? 'Dompet',
                initialBalance: Value((item['initialBalance'] as int?) ?? 0),
                isDefault: Value((item['isDefault'] as bool?) ?? false),
              ),
            );
        if (oldId != null) walletIdMap[oldId] = newId;
      }

      final catIdMap = <int, int>{};
      final cats = (decoded['categories'] as List?) ?? const [];
      for (final item in cats) {
        if (item is! Map) continue;
        final oldId = item['id'] as int?;
        final newId = await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                name: (item['name'] as String?) ?? 'Lainnya',
                icon: (item['icon'] as String?) ?? 'layout-grid',
                type: Value((item['type'] as String?) ?? 'out'),
                isDefault: Value((item['isDefault'] as bool?) ?? false),
                isLocked: Value((item['isLocked'] as bool?) ?? false),
              ),
            );
        if (oldId != null) catIdMap[oldId] = newId;
      }

      final rules = (decoded['categoryRules'] as List?) ?? const [];
      for (final item in rules) {
        if (item is! Map) continue;
        final kw = item['keyword'] as String?;
        final oldCat = item['categoryId'] as int?;
        final mappedCat = oldCat != null ? catIdMap[oldCat] : null;
        if (kw != null && kw.trim().isNotEmpty && mappedCat != null) {
          await db
              .into(db.categoryRules)
              .insert(
                CategoryRulesCompanion.insert(
                  keyword: kw.trim(),
                  categoryId: mappedCat,
                ),
              );
        }
      }

      final txs = (decoded['transactions'] as List?) ?? const [];
      for (final item in txs) {
        if (item is! Map) continue;
        final amount = item['amount'] as int?;
        final direction = item['direction'] as String?;
        final occurredMs = item['occurredAt'] as int?;
        if (amount == null || direction == null || occurredMs == null) continue;
        final oldCat = item['categoryId'] as int?;
        final oldWallet = item['walletId'] as int?;
        await db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                amount: amount,
                direction: direction,
                categoryId: Value(oldCat != null ? catIdMap[oldCat] : null),
                walletId: Value(
                  oldWallet != null ? walletIdMap[oldWallet] : null,
                ),
                merchant: Value(item['merchant'] as String?),
                note: Value(item['note'] as String?),
                occurredAt: DateTime.fromMillisecondsSinceEpoch(occurredMs),
                sourcePackage: Value(item['sourcePackage'] as String?),
                sourceText: Value(item['sourceText'] as String?),
                parserUsed: Value((item['parserUsed'] as String?) ?? 'manual'),
                confidence: Value((item['confidence'] as num?)?.toDouble()),
                isEdited: Value((item['isEdited'] as bool?) ?? false),
              ),
            );
        restoredTxCount++;
      }

      final bills = (decoded['billReminders'] as List?) ?? const [];
      for (final item in bills) {
        if (item is! Map) continue;
        final title = item['title'] as String?;
        final amount = item['amount'] as int?;
        final dueMs = item['dueDate'] as int?;
        if (title == null || amount == null || dueMs == null) continue;
        await db
            .into(db.billReminders)
            .insert(
              BillRemindersCompanion.insert(
                title: title,
                billType: Value((item['billType'] as String?) ?? 'utilitas'),
                amount: amount,
                tenorMonths: Value(item['tenorMonths'] as int?),
                paidMonths: Value((item['paidMonths'] as int?) ?? 0),
                dueDate: DateTime.fromMillisecondsSinceEpoch(dueMs),
                frequency: Value((item['frequency'] as String?) ?? 'monthly'),
                isPaid: Value((item['isPaid'] as bool?) ?? false),
              ),
            );
      }

      await seedDefaultCategories(db);
      await seedDefaultWallets(db);
    });
    return restoredTxCount;
  }

  Future<void> resetAllData() async {
    await db.transaction(() async {
      await db.delete(db.transactions).go();
      await db.delete(db.rawNotifications).go();
      await db.delete(db.billReminders).go();
      await db.delete(db.categoryRules).go();
      await db.delete(db.categories).go();
      await db.delete(db.wallets).go();
      await seedDefaultCategories(db);
      await seedDefaultWallets(db);
    });
  }

  Future<void> _shareFile(String path, String mimeType, String title) async {
    try {
      await _channel.invokeMethod<void>('shareFile', {
        'path': path,
        'mimeType': mimeType,
        'title': title,
      });
    } catch (_) {}
  }

  String _dateStamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
}
