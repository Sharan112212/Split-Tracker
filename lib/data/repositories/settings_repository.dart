import 'package:drift/drift.dart';

import '../../core/money/currency.dart';
import '../database/app_database.dart';

class PersistedSettings {
  const PersistedSettings({
    required this.isDark,
    required this.defaultCurrency,
  });

  final bool isDark;
  final AppCurrency defaultCurrency;
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;
  static const int _singletonId = 1;

  Future<PersistedSettings> load() async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.id.equals(_singletonId)))
        .getSingleOrNull();
    if (row == null) {
      return const PersistedSettings(
        isDark: true,
        defaultCurrency: AppCurrency.inr,
      );
    }
    return PersistedSettings(
      isDark: row.themeMode != 'light',
      defaultCurrency: AppCurrency.fromCode(row.defaultCurrency),
    );
  }

  Stream<PersistedSettings> watch() {
    return (_db.select(_db.appSettings)
          ..where((t) => t.id.equals(_singletonId)))
        .watchSingleOrNull()
        .map((row) {
      if (row == null) {
        return const PersistedSettings(
          isDark: true,
          defaultCurrency: AppCurrency.inr,
        );
      }
      return PersistedSettings(
        isDark: row.themeMode != 'light',
        defaultCurrency: AppCurrency.fromCode(row.defaultCurrency),
      );
    });
  }

  Future<void> setDarkMode(bool isDark) async {
    final current = await load();
    await _save(
      themeMode: isDark ? 'dark' : 'light',
      currencyCode: current.defaultCurrency.code,
    );
  }

  Future<void> setDefaultCurrency(AppCurrency currency) async {
    final current = await load();
    await _save(
      themeMode: current.isDark ? 'dark' : 'light',
      currencyCode: currency.code,
    );
  }

  Future<void> _save({
    required String themeMode,
    required String currencyCode,
  }) async {
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion(
            id: const Value(_singletonId),
            themeMode: Value(themeMode),
            defaultCurrency: Value(currencyCode),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}
