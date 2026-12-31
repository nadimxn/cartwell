import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/startup.dart';
import 'core/database/app_database.dart';
import 'core/preferences/preferences_store.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/data/local_auth_repository.dart';
import 'features/auth/presentation/session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Startup(load: _loadApp));
}

/// Opens storage and restores the last session before the first real frame.
Future<Widget> _loadApp() async {
  final database = await AppDatabase.open(
    factory: databaseFactory,
    path: p.join(await getDatabasesPath(), 'cartwell.db'),
    loadAsset: rootBundle.loadString,
  );
  final preferences = SharedPreferencesStore();
  final userId = await preferences.signedInUserId();
  final user = userId == null
      ? null
      : await LocalAuthRepository(database).byId(userId);
  final themeMode =
      ThemeMode.values.asNameMap()[await preferences.themeMode()] ??
      ThemeMode.system;

  return ProviderScope(
    // Failures show a "Try again" button instead of retrying silently.
    retry: (_, _) => null,
    overrides: [
      databaseProvider.overrideWithValue(database),
      preferencesProvider.overrideWithValue(preferences),
      initialUserProvider.overrideWithValue(user),
      initialThemeModeProvider.overrideWithValue(themeMode),
    ],
    child: const CartwellApp(),
  );
}
