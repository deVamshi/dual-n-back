import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/history/domain/session_record.dart';
import '../features/settings/app_settings.dart';
import 'audio/audio_service.dart';
import 'notifications/reminder_service.dart';
import 'storage/storage_service.dart';

/// Overridden in main() once Hive is open.
final storageProvider = Provider<StorageService>(
  (ref) => throw UnimplementedError('storageProvider must be overridden'),
);

final reminderProvider = Provider<ReminderService>((ref) => ReminderService());

final audioProvider = Provider<AudioService>((ref) {
  final service = AudioService(() => ref.read(settingsProvider))..init();
  ref.onDispose(service.dispose);
  return service;
});

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(storageProvider).loadSettings();

  void change(AppSettings Function(AppSettings) update) {
    state = update(state);
    ref.read(storageProvider).saveSettings(state);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class HistoryNotifier extends Notifier<List<SessionRecord>> {
  @override
  List<SessionRecord> build() => ref.read(storageProvider).loadSessions();

  /// Also used to update a record that is already stored.
  Future<void> save(SessionRecord record) async {
    state = [...state.where((r) => r.id != record.id), record];
    await ref.read(storageProvider).saveSession(record);
  }

  Future<void> clear() async {
    state = [];
    await ref.read(storageProvider).clearSessions();
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, List<SessionRecord>>(
  HistoryNotifier.new,
);
