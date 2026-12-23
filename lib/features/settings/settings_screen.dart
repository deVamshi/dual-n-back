import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../game/engine/adaptive.dart';
import '../game/engine/models.dart';
import '../history/data/export_service.dart';
import 'app_settings.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    void set(AppSettings Function(AppSettings) f) =>
        ref.read(settingsProvider.notifier).change(f);

    Widget toggle(
      String title,
      bool value,
      ValueChanged<bool> onChanged, [
      String? subtitle,
    ]) =>
        SwitchListTile(
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          value: value,
          onChanged: onChanged,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      // A scroll view rather than a lazy list keeps slider state stable.
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header('Quick presets'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final p in _presets)
                    ChoiceChip(
                      label: Text(p.name),
                      selected: s.trialMs == p.trialMs &&
                          s.stimulusMs == p.stimulusMs &&
                          s.lureLevel == p.lures,
                      onSelected: (_) => set(
                        (s) => s.copyWith(
                          trialMs: p.trialMs,
                          stimulusMs: p.stimulusMs,
                          lureLevel: p.lures,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text('Sets pace and lures. Fine-tune under Gameplay.'),
            ),
            const _Header('Audio and feedback'),
            _Section([
              toggle(
                'Master mute',
                s.masterMute,
                (v) => set((s) => s.copyWith(masterMute: v)),
                'Also silences the spoken letters',
              ),
              _SliderTile(
                title: 'Spoken letter volume',
                label: '${(s.letterVolume * 100).round()}%',
                value: s.letterVolume,
                min: 0,
                max: 1,
                divisions: 20,
                onChanged: (v) => set((s) => s.copyWith(letterVolume: v)),
              ),
              toggle(
                'Button click sound',
                s.clickSound,
                (v) => set((s) => s.copyWith(clickSound: v)),
              ),
              toggle(
                'Correct / incorrect sound',
                s.feedbackSound,
                (v) => set((s) => s.copyWith(feedbackSound: v)),
                'Silent when feedback is hidden',
              ),
              toggle(
                'Vibrate on button press',
                s.hapticPress,
                (v) => set((s) => s.copyWith(hapticPress: v)),
              ),
              toggle(
                'Vibrate on error',
                s.hapticError,
                (v) => set((s) => s.copyWith(hapticError: v)),
                'Silent when feedback is hidden',
              ),
              _ChoiceTile<FeedbackMode>(
                title: 'Visual feedback',
                value: s.feedbackMode,
                options: const {
                  FeedbackMode.immediate: 'Immediate',
                  FeedbackMode.endOfTrial: 'End of trial',
                  FeedbackMode.hidden: 'Hidden',
                },
                onChanged: (v) => set((s) => s.copyWith(feedbackMode: v)),
              ),
              toggle(
                'Animations',
                s.animations,
                (v) => set((s) => s.copyWith(animations: v)),
              ),
              toggle(
                'Combo counter',
                s.showCombo,
                (v) => set((s) => s.copyWith(showCombo: v)),
                'Hidden when visual feedback is hidden',
              ),
              toggle(
                'Celebrations',
                s.celebrations,
                (v) => set((s) => s.copyWith(celebrations: v)),
                'Confetti and fanfare for milestones',
              ),
            ]),
            const _Header('Gameplay'),
            _Section([
              _SliderTile(
                title: 'Starting N level',
                label: '${s.level}',
                value: s.level.toDouble(),
                min: kMinN.toDouble(),
                max: kMaxN.toDouble(),
                divisions: kMaxN - kMinN,
                onChanged: (v) => set((s) => s.copyWith(level: v.round())),
              ),
              _SliderTile(
                title: 'Trial duration',
                label: '${(s.trialMs / 1000).toStringAsFixed(2)} s',
                value: s.trialMs.toDouble(),
                min: 1500,
                max: 4000,
                divisions: 10,
                onChanged: (v) => set((s) => s.copyWith(trialMs: v.round())),
              ),
              _SliderTile(
                title: 'Stimulus display time',
                label: '${s.stimulusMs} ms',
                value: s.stimulusMs.toDouble(),
                min: 300,
                max: 1000,
                divisions: 14,
                onChanged: (v) => set((s) => s.copyWith(stimulusMs: v.round())),
              ),
              toggle(
                'Standard length (20 + N trials)',
                s.customTrials == 0,
                (v) => set((s) => s.copyWith(customTrials: v ? 0 : 30)),
              ),
              if (s.customTrials != 0)
                _SliderTile(
                  title: 'Trials per session',
                  label: '${s.sessionConfig.totalTrials}',
                  value: s.customTrials.toDouble(),
                  min: 20,
                  max: 100,
                  divisions: 80,
                  onChanged: (v) =>
                      set((s) => s.copyWith(customTrials: v.round())),
                ),
              _ChoiceTile<LureLevel>(
                title: 'Lure frequency (N±1 near-matches)',
                value: s.lureLevel,
                options: const {
                  LureLevel.off: 'Off',
                  LureLevel.low: 'Low',
                  LureLevel.medium: 'Medium',
                  LureLevel.high: 'High',
                },
                onChanged: (v) => set((s) => s.copyWith(lureLevel: v)),
              ),
              _ChoiceTile<AdaptiveMode>(
                title: 'Adaptive mode',
                value: s.adaptiveMode,
                options: const {
                  AdaptiveMode.auto: 'Auto',
                  AdaptiveMode.confirm: 'Confirm',
                  AdaptiveMode.manual: 'Manual',
                },
                onChanged: (v) => set((s) => s.copyWith(adaptiveMode: v)),
              ),
              if (s.adaptiveMode != AdaptiveMode.manual) ...[
                _SliderTile(
                  title: 'Level up at or above',
                  label: '${s.upPercent}%',
                  value: s.upPercent.toDouble(),
                  min: 65,
                  max: 100,
                  divisions: 7,
                  onChanged: (v) =>
                      set((s) => s.copyWith(upPercent: v.round())),
                ),
                _SliderTile(
                  title: 'Level down at or below',
                  label: '${s.downPercent}%',
                  value: s.downPercent.toDouble(),
                  min: 20,
                  max: 60,
                  divisions: 8,
                  onChanged: (v) =>
                      set((s) => s.copyWith(downPercent: v.round())),
                ),
              ],
            ]),
            const _Header('Interface and controls'),
            _Section([
              ListTile(
                title: const Text('Accent colour'),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < kAccents.length; i++)
                        IconButton(
                          tooltip: kAccents[i].name,
                          isSelected: s.accent == i,
                          style: IconButton.styleFrom(
                            backgroundColor: kAccents[i].start,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => set((s) => s.copyWith(accent: i)),
                          icon: Icon(
                            s.accent == i ? Icons.check_rounded : Icons.circle,
                            color:
                                s.accent == i ? Colors.white : kAccents[i].end,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              toggle(
                'Swap Position and Sound buttons',
                s.swapButtons,
                (v) => set((s) => s.copyWith(swapButtons: v)),
              ),
              toggle(
                'Use all 9 cells',
                s.nineCells,
                (v) => set((s) => s.copyWith(nineCells: v)),
              ),
              toggle(
                'Show fixation cross',
                s.showFixation,
                (v) => set((s) => s.copyWith(showFixation: v)),
              ),
              _ChoiceTile<ThemeChoice>(
                title: 'Theme',
                value: s.theme,
                options: const {
                  ThemeChoice.dark: 'Dark',
                  ThemeChoice.light: 'Light',
                  ThemeChoice.system: 'System',
                },
                onChanged: (v) => set((s) => s.copyWith(theme: v)),
              ),
            ]),
            const _Header('Reminders and data'),
            _Section([
              toggle(
                'Daily training reminder',
                s.reminderEnabled,
                (v) => _setReminder(context, ref, v),
              ),
              ListTile(
                title: const Text('Reminder time'),
                trailing: Text(_time(s).format(context)),
                enabled: s.reminderEnabled,
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _time(s),
                  );
                  if (picked == null) return;
                  final minutes = picked.hour * 60 + picked.minute;
                  set((s) => s.copyWith(reminderMinutes: minutes));
                  try {
                    await ref.read(reminderProvider).schedule(minutes);
                  } catch (e) {
                    debugPrint('Reminder failed: $e');
                  }
                },
              ),
              _ChoiceTile<GoalType>(
                title: 'Daily goal type',
                value: s.goalType,
                options: const {
                  GoalType.sessions: 'Sessions',
                  GoalType.minutes: 'Minutes',
                },
                onChanged: (v) => set((s) => s.copyWith(goalType: v)),
              ),
              if (s.goalType == GoalType.sessions)
                _SliderTile(
                  title: 'Sessions per day',
                  label: '${s.goalSessions}',
                  value: s.goalSessions.toDouble(),
                  min: 1,
                  max: 30,
                  divisions: 29,
                  onChanged: (v) =>
                      set((s) => s.copyWith(goalSessions: v.round())),
                )
              else
                _SliderTile(
                  title: 'Minutes per day',
                  label: '${s.goalMinutes}',
                  value: s.goalMinutes.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  onChanged: (v) =>
                      set((s) => s.copyWith(goalMinutes: v.round())),
                ),
              for (final format in ExportFormat.values)
                Builder(
                  builder: (context) => ListTile(
                    leading: const Icon(Icons.ios_share),
                    title:
                        Text('Export history as ${format.name.toUpperCase()}'),
                    onTap: () => exportHistory(
                        context, ref.read(historyProvider), format),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.delete_forever),
                title: const Text('Reset progress'),
                subtitle: const Text('Deletes all sessions; keeps settings'),
                onTap: () => _reset(context, ref),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  TimeOfDay _time(AppSettings s) =>
      TimeOfDay(hour: s.reminderMinutes ~/ 60, minute: s.reminderMinutes % 60);

  Future<void> _setReminder(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final reminders = ref.read(reminderProvider);
    final settings = ref.read(settingsProvider.notifier);
    final minutes = ref.read(settingsProvider).reminderMinutes;
    try {
      if (!on) {
        await reminders.cancel();
      } else if (await reminders.requestPermission()) {
        await reminders.schedule(minutes);
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Notifications are not allowed on this device.'),
          ),
        );
        return;
      }
      settings.change((s) => s.copyWith(reminderEnabled: on));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not set the reminder: $e')),
      );
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'All saved sessions will be deleted and N returns to 2. '
          'This cannot be undone. Export first if you want a copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(historyProvider.notifier).clear();
    ref.read(settingsProvider.notifier).change((s) => s.copyWith(level: 2));
  }
}

const _presets = [
  (name: 'Relaxed', trialMs: 3500, stimulusMs: 700, lures: LureLevel.low),
  (name: 'Classic', trialMs: 3000, stimulusMs: 500, lures: LureLevel.medium),
  (name: 'Intense', trialMs: 2500, stimulusMs: 500, lures: LureLevel.high),
];

class _Section extends StatelessWidget {
  const _Section(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
      );
}

class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.title,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String title;
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Row(
          children: [
            Expanded(child: Text(title)),
            Text(label),
          ],
        ),
        subtitle: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          label: label,
          onChanged: onChanged,
        ),
      );
}

class _ChoiceTile<T> extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title),
        trailing: DropdownButton<T>(
          value: value,
          underline: const SizedBox.shrink(),
          items: [
            for (final e in options.entries)
              DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
}
