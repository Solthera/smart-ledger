import 'package:drift/drift.dart';

import '../database/app_database.dart';

class CategoryRepository {
  final AppDatabase db;

  CategoryRepository(this.db);

  Stream<List<Category>> watchAll() {
    return (db.select(
      db.categories,
    )..orderBy([(c) => OrderingTerm.asc(c.isLocked), (c) => OrderingTerm.asc(c.id)]))
        .watch();
  }

  Stream<List<Category>> watchByType(String type) {
    return (db.select(db.categories)
          ..where((c) => c.type.equals(type))
          ..orderBy([
            (c) => OrderingTerm.asc(c.isLocked),
            (c) => OrderingTerm.asc(c.id),
          ]))
        .watch();
  }

  Future<List<String>> getKeywords(int categoryId) async {
    final rows = await (db.select(
      db.categoryRules,
    )..where((r) => r.categoryId.equals(categoryId))).get();
    return rows.map((r) => r.keyword).toList();
  }

  Future<int> add({
    required String name,
    required String type,
    required String icon,
    List<String> keywords = const [],
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    final id = await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: trimmed,
            type: Value(type),
            icon: icon,
            isDefault: const Value(false),
            isLocked: const Value(false),
          ),
        );
    await _replaceKeywords(id, keywords);
    return id;
  }

  Future<void> update(
    int id, {
    String? name,
    String? icon,
    List<String>? keywords,
  }) async {
    await (db.update(db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        icon: icon == null ? const Value.absent() : Value(icon),
      ),
    );
    if (keywords != null) {
      await _replaceKeywords(id, keywords);
    }
  }

  Future<int> countTransactions(int categoryId) async {
    final rows = await (db.select(
      db.transactions,
    )..where((t) => t.categoryId.equals(categoryId))).get();
    return rows.length;
  }

  Future<bool> deleteSafe(int id) async {
    final target = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    if (target == null || target.isLocked) return false;

    final fallback = await (db.select(db.categories)
          ..where(
            (c) => c.type.equals(target.type) & c.isLocked.equals(true),
          ))
        .getSingleOrNull();

    await db.transaction(() async {
      await (db.update(
        db.transactions,
      )..where((t) => t.categoryId.equals(id))).write(
        TransactionsCompanion(categoryId: Value(fallback?.id)),
      );
      await (db.delete(
        db.categoryRules,
      )..where((r) => r.categoryId.equals(id))).go();
      await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
    });
    return true;
  }

  Future<void> _replaceKeywords(int categoryId, List<String> keywords) async {
    final cleaned = keywords
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toSet()
        .toList();
    await db.transaction(() async {
      await (db.delete(
        db.categoryRules,
      )..where((r) => r.categoryId.equals(categoryId))).go();
      if (cleaned.isNotEmpty) {
        await db.batch((batch) {
          batch.insertAll(db.categoryRules, [
            for (final kw in cleaned)
              CategoryRulesCompanion.insert(
                keyword: kw,
                categoryId: categoryId,
              ),
          ]);
        });
      }
    });
  }
}
