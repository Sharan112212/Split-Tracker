import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/utils/date_formatters.dart';
import '../data/repositories/backup_repository.dart';

/// Platform service for exporting and picking offline TripSplit JSON backups.
class BackupService {
  const BackupService(this._repository);

  final BackupRepository _repository;

  /// Writes a formatted `.json` backup file to the cache directory and opens
  /// the OS share sheet so the user can save it anywhere offline.
  Future<String> exportAndShare() async {
    final json = await _repository.exportJson();
    final dir = await getTemporaryDirectory();
    final dateTag = DateFormatters.dayKey(DateTime.now());
    final fileName = 'tripsplit_backup_$dateTag.json';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsString(json, encoding: utf8, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/json')],
        subject: 'TripSplit Backup ($dateTag)',
        text: 'TripSplit offline backup file',
      ),
    );
    return fileName;
  }

  /// Opens the system file picker, reads the chosen file, and validates it
  /// WITHOUT modifying existing SQLite data. Returns `null` if cancelled.
  Future<ValidatedBackup?> pickAndValidateBackup() async {
    final files = await FilePicker.pickFiles(
      dialogTitle: 'Choose TripSplit backup (.json)',
      type: FileType.any,
    );
    if (files.isEmpty) return null;

    final picked = files.first;
    final bytes = await picked.readAsBytes();
    final String jsonText;
    try {
      jsonText = utf8.decode(bytes);
    } catch (_) {
      throw const BackupValidationException(
        'Could not read file as UTF-8 JSON text.',
      );
    }

    return _repository.parseAndValidate(jsonText);
  }
}
