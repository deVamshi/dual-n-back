import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/settings/app_settings.dart';

class DualNBackApp extends ConsumerStatefulWidget {
  const DualNBackApp({super.key});

  @override
  ConsumerState<DualNBackApp> createState() => _DualNBackAppState();
}

class _DualNBackAppState extends ConsumerState<DualNBackApp> {
  @override
  void initState() {
    super.initState();
    // Re-arm the reminder in case the OS dropped it or the time zone changed.
    final s = ref.read(settingsProvider);
    if (s.reminderEnabled) {
      ref
          .read(reminderProvider)
          .schedule(s.reminderMinutes)
          .catchError((Object e) => debugPrint('Reminder failed: $e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'Dual N-Back',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(
        Brightness.light,
        animations: s.animations,
        accent: s.accent,
      ),
      darkTheme: buildTheme(
        Brightness.dark,
        animations: s.animations,
        accent: s.accent,
      ),
      themeMode: switch (s.theme) {
        ThemeChoice.dark => ThemeMode.dark,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.system => ThemeMode.system,
      },
      themeAnimationDuration:
          s.animations ? kThemeAnimationDuration : Duration.zero,
      home: const HomeScreen(),
    );
  }
}
