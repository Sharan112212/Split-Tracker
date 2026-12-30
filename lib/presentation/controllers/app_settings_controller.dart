import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/money/currency.dart';
import '../../data/repositories/settings_repository.dart';

/// App-wide controller backed by Drift's `AppSettings` table.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController(this._repository) {
    _sub = _repository.watch().listen((settings) {
      final changed = _isDark != settings.isDark ||
          _defaultCurrency != settings.defaultCurrency;
      _isDark = settings.isDark;
      _defaultCurrency = settings.defaultCurrency;
      _loaded = true;
      if (changed || !_notifiedOnce) {
        _notifiedOnce = true;
        notifyListeners();
      }
    });
  }

  final SettingsRepository _repository;
  StreamSubscription<PersistedSettings>? _sub;

  bool _isDark = true;
  AppCurrency _defaultCurrency = AppCurrency.inr;
  bool _loaded = false;
  bool _notifiedOnce = false;

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
  AppCurrency get defaultCurrency => _defaultCurrency;
  bool get loaded => _loaded;

  Future<void> setDarkMode(bool isDark) async {
    _isDark = isDark;
    notifyListeners();
    await _repository.setDarkMode(isDark);
  }

  Future<void> toggleTheme() => setDarkMode(!_isDark);

  Future<void> setDefaultCurrency(AppCurrency currency) async {
    _defaultCurrency = currency;
    notifyListeners();
    await _repository.setDefaultCurrency(currency);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
