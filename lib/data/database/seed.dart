import 'package:drift/drift.dart';

import 'app_database.dart';

const defaultWallets = <String>[
  'Tunai (Cash)',
  "Livin' Mandiri",
  'GoPay',
  'wondr BNI',
];

Future<void> seedDefaultWallets(AppDatabase db) async {
  await db.transaction(() async {
    final wallets = await db.select(db.wallets).get();
    final existing = wallets.map((w) => w.name).toSet();
    await db.batch((batch) {
      for (var i = 0; i < defaultWallets.length; i++) {
        final name = defaultWallets[i];
        if (!existing.contains(name)) {
          batch.insert(
            db.wallets,
            WalletsCompanion.insert(
              name: name,
              isDefault: Value(i == 0),
            ),
          );
        }
      }
    });
  });
}

const defaultCategories = <(String name, String icon, String type, bool locked)>[
  // Pengeluaran (out)
  ('Makan & minum', 'utensils', 'out', false),
  ('Belanja', 'shopping-bag', 'out', false),
  ('Transportasi', 'car', 'out', false),
  ('Hiburan', 'clapperboard', 'out', false),
  ('Tagihan', 'bell', 'out', false),
  ('Lainnya', 'layout-grid', 'out', true),
  // Pemasukan (in)
  ('Gaji', 'banknote', 'in', false),
  ('Freelance / Usaha', 'briefcase', 'in', false),
  ('Hadiah / Bonus', 'gift', 'in', false),
  ('Transfer masuk', 'wallet', 'in', false),
  ('Lainnya', 'layout-grid', 'in', true),
  // Tagihan (bill)
  ('Subscription', 'clapperboard', 'bill', false),
  ('Shopping', 'shopping-bag', 'bill', false),
  ('Utilitas', 'home', 'bill', false),
  ('Cicilan', 'wallet', 'bill', false),
  ('Lainnya', 'layout-grid', 'bill', true),
];

const defaultCategoryRules = <String, List<String>>{
  'Makan & minum': [
    'kopi',
    'kenangan',
    'starbucks',
    'warung',
    'resto',
    'kafe',
    'gofood',
    'grabfood',
    'bakso',
    'mie',
  ],
  'Belanja': [
    'indomaret',
    'alfamart',
    'tokopedia',
    'shopee',
    'superindo',
    'uniqlo',
    'hypermart',
  ],
  'Transportasi': [
    'gojek',
    'grab',
    'pertamina',
    'shell',
    'kai',
    'transjakarta',
    'parkir',
    'tol',
    'bluebird',
  ],
  'Hiburan': [
    'netflix',
    'spotify',
    'cgv',
    'xxi',
    'steam',
    'bioskop',
    'youtube',
  ],
  'Tagihan': [
    'pln',
    'listrik',
    'pdam',
    'indihome',
    'biznet',
    'bpjs',
    'telkomsel',
    'pulsa',
    'internet',
  ],
};

Future<void> seedDefaultCategories(AppDatabase db) async {
  await db.transaction(() async {
    final categories = await db.select(db.categories).get();
    final existing = categories
        .map((c) => '${c.type}::${c.name.toLowerCase()}')
        .toSet();
    await db.batch((batch) {
      batch.insertAll(db.categories, [
        for (final (name, icon, type, locked) in defaultCategories)
          if (!existing.contains('$type::${name.toLowerCase()}'))
            CategoriesCompanion.insert(
              name: name,
              icon: icon,
              type: Value(type),
              isDefault: const Value(true),
              isLocked: Value(locked),
            ),
      ]);
    });
  });
  await seedDefaultCategoryRules(db);
}

Future<void> seedDefaultCategoryRules(AppDatabase db) async {
  await db.transaction(() async {
    final categories = await db.select(db.categories).get();
    final catByName = {
      for (final c in categories)
        if (c.type == 'out') c.name: c.id,
    };
    final existingRules = await db.select(db.categoryRules).get();
    final existingKeywords = existingRules
        .map((r) => r.keyword.toLowerCase())
        .toSet();

    await db.batch((batch) {
      for (final entry in defaultCategoryRules.entries) {
        final catId = catByName[entry.key];
        if (catId == null) continue;
        for (final keyword in entry.value) {
          if (!existingKeywords.contains(keyword.toLowerCase())) {
            batch.insert(
              db.categoryRules,
              CategoryRulesCompanion.insert(
                keyword: keyword,
                categoryId: catId,
              ),
            );
          }
        }
      }
    });
  });
}
