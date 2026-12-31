import 'package:drift/drift.dart';

import '../database/app_database.dart';

class WalletRepository {
  final AppDatabase db;

  WalletRepository(this.db);

  Stream<List<Wallet>> watchAll() {
    return (db.select(
      db.wallets,
    )..orderBy([(w) => OrderingTerm.asc(w.id)])).watch();
  }

  Future<List<Wallet>> getAll() {
    return (db.select(
      db.wallets,
    )..orderBy([(w) => OrderingTerm.asc(w.id)])).get();
  }

  Future<Wallet?> findById(int id) {
    return (db.select(
      db.wallets,
    )..where((w) => w.id.equals(id))).getSingleOrNull();
  }

  Future<Wallet?> getDefault() async {
    final all = await getAll();
    if (all.isEmpty) return null;
    return all.where((w) => w.isDefault).firstOrNull ?? all.first;
  }

  /// Computes current balance for every wallet from initialBalance + transactions.
  /// Transactions without a walletId are attributed to the default wallet so
  /// the sum across wallets always matches total net balance.
  static Map<int, int> computeBalances(
    List<Wallet> wallets,
    List<Transaction> transactions,
  ) {
    final balances = <int, int>{
      for (final w in wallets) w.id: w.initialBalance,
    };
    final defaultWalletId =
        wallets.where((w) => w.isDefault).firstOrNull?.id ??
        wallets.firstOrNull?.id;

    for (final tx in transactions) {
      final targetId = tx.walletId ?? defaultWalletId;
      if (targetId == null || !balances.containsKey(targetId)) continue;
      final delta = tx.direction == 'in' ? tx.amount : -tx.amount;
      balances[targetId] = (balances[targetId] ?? 0) + delta;
    }
    return balances;
  }

  Future<int> getBalance(int walletId) async {
    final wallets = await getAll();
    final txs = await db.select(db.transactions).get();
    return computeBalances(wallets, txs)[walletId] ?? 0;
  }

  Future<int> add(String name, {int initialBalance = 0}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    return db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            name: trimmed,
            initialBalance: Value(initialBalance),
          ),
        );
  }

  Future<void> update(int id, {required String name, int? initialBalance}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    return (db.update(db.wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        name: Value(trimmed),
        initialBalance: initialBalance != null
            ? Value(initialBalance)
            : const Value.absent(),
      ),
    );
  }

  /// Deletes a wallet ONLY when its current balance is 0 and at least 1 other
  /// wallet remains. Returns true if deleted, false if blocked by validation.
  Future<bool> deleteIfZeroBalance(int id) async {
    final wallets = await getAll();
    if (wallets.length <= 1) return false;
    final target = wallets.where((w) => w.id == id).firstOrNull;
    if (target == null) return false;

    final txs = await db.select(db.transactions).get();
    final balance = computeBalances(wallets, txs)[id] ?? 0;
    if (balance != 0) return false;

    final fallback = wallets.firstWhere((w) => w.id != id);
    await db.transaction(() async {
      await (db.update(db.transactions)..where((t) => t.walletId.equals(id)))
          .write(TransactionsCompanion(walletId: Value(fallback.id)));
      if (target.isDefault) {
        await (db.update(db.wallets)..where((w) => w.id.equals(fallback.id)))
            .write(const WalletsCompanion(isDefault: Value(true)));
      }
      await (db.delete(db.wallets)..where((w) => w.id.equals(id))).go();
    });
    return true;
  }

  Future<void> deleteById(int id) {
    return (db.delete(db.wallets)..where((w) => w.id.equals(id))).go();
  }
}
