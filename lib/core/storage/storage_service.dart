import 'package:hive_flutter/hive_flutter.dart';

import '../../features/history/domain/session_record.dart';
import '../../features/settings/app_settings.dart';

/// Hive boxes holding plain maps, so no code generation is needed.
class StorageService {
  StorageService._(this._settings, this._sessions);

  final Box<dynamic> _settings;
  final Box<dynamic> _sessions;

  static Future<StorageService> open() async {
    await Hive.initFlutter();
    return StorageService._(
      await Hive.openBox<dynamic>('settings'),
      await Hive.openBox<dynamic>('sessions'),
    );
  }

  AppSettings loadSettings() => AppSettings.fromMap(_settings.toMap());

  Future<void> saveSettings(AppSettings s) => _settings.putAll(s.toMap());

  /// Oldest first. Entries that cannot be read are skipped, not deleted.
  List<SessionRecord> loadSessions() {
    final result = <SessionRecord>[];
    for (final value in _sessions.values) {
      try {
        result.add(SessionRecord.fromMap(value as Map));
      } catch (_) {}
    }
    return result..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  Future<void> saveSession(SessionRecord r) => _sessions.put(r.id, r.toMap());

  Future<void> clearSessions() => _sessions.clear();
}
