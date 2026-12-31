import '../data/database/app_database.dart';

class CategoryRuleService {
  final AppDatabase db;

  CategoryRuleService(this.db);

  Future<int?> matchCategoryId({String? merchant, String? sourceText}) async {
    final rules = await db.select(db.categoryRules).get()
      ..sort((a, b) => b.keyword.length.compareTo(a.keyword.length));
    final categories = await db.select(db.categories).get();
    if (categories.isEmpty) return null;

    final merchantLower = (merchant ?? '').trim().toLowerCase();
    final sourceLower = (sourceText ?? '').trim().toLowerCase();

    if (merchantLower.isNotEmpty) {
      for (final rule in rules) {
        if (merchantLower.contains(rule.keyword.toLowerCase())) {
          return rule.categoryId;
        }
      }
    }

    if (sourceLower.isNotEmpty) {
      for (final rule in rules) {
        if (sourceLower.contains(rule.keyword.toLowerCase())) {
          return rule.categoryId;
        }
      }
    }

    for (final cat in categories) {
      if (cat.name == 'Lainnya') return cat.id;
    }
    return categories.first.id;
  }

  Future<int> addRule({required String keyword, required int categoryId}) {
    return db
        .into(db.categoryRules)
        .insert(
          CategoryRulesCompanion.insert(
            keyword: keyword.trim(),
            categoryId: categoryId,
          ),
        );
  }

  Future<void> deleteRule(int id) {
    return (db.delete(db.categoryRules)..where((r) => r.id.equals(id))).go();
  }
}
