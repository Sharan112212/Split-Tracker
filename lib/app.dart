import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/backup_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/trip_repository.dart';
import 'presentation/controllers/app_settings_controller.dart';
import 'presentation/screens/my_trips/my_trips_screen.dart';
import 'presentation/widgets/app_snackbar.dart';
import 'services/backup_service.dart';

class TripSplitApp extends StatefulWidget {
  const TripSplitApp({
    super.key,
    this.database,
    this.initialThemeMode,
  });

  /// Optional injected database (used by tests with `NativeDatabase.memory()`).
  final AppDatabase? database;
  final ThemeMode? initialThemeMode;

  @override
  State<TripSplitApp> createState() => _TripSplitAppState();
}

class _TripSplitAppState extends State<TripSplitApp> {
  late final AppDatabase _database;
  late final bool _ownsDatabase;
  late final SettingsRepository _settingsRepository;
  late final TripRepository _tripRepository;
  late final BackupRepository _backupRepository;
  late final BackupService _backupService;
  late final AppSettingsController _settingsController;

  @override
  void initState() {
    super.initState();
    _ownsDatabase = widget.database == null;
    _database = widget.database ?? AppDatabase();
    _settingsRepository = SettingsRepository(_database);
    _tripRepository = TripRepository(_database);
    _backupRepository = BackupRepository(_database);
    _backupService = BackupService(_backupRepository);
    _settingsController = AppSettingsController(_settingsRepository);
  }

  @override
  void dispose() {
    _settingsController.dispose();
    if (_ownsDatabase) {
      _database.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        final mode = widget.initialThemeMode != null && !_settingsController.loaded
            ? widget.initialThemeMode!
            : _settingsController.themeMode;
        return MaterialApp(
          title: 'TripSplit',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: appScaffoldMessengerKey,
          navigatorObservers: <NavigatorObserver>[SnackBarDismissObserver()],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: MyTripsScreen(
            tripRepository: _tripRepository,
            settingsController: _settingsController,
            backupRepository: _backupRepository,
            backupService: _backupService,
          ),
        );
      },
    );
  }
}
