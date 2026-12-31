import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database/seed.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  final container = ProviderContainer();
  await seedDefaultCategories(container.read(databaseProvider));
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const CatatUangApp(),
    ),
  );
}
