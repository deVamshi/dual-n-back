import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../history/domain/session_record.dart';
import '../engine/models.dart';

const _cellNames = [
  'top left',
  'top',
  'top right',
  'left',
  'centre',
  'right',
  'bottom left',
  'bottom',
  'bottom right',
];

class TimelineReview extends StatelessWidget {
  const TimelineReview({super.key, required this.timeline});

  final List<TimelineEntry> timeline;

  @override
  Widget build(BuildContext context) {
    final errors = [
      for (var i = 0; i < timeline.length; i++)
        if (timeline[i].hasError) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Session timeline',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(context, 'Position', (e) => e.position),
              _row(context, 'Sound', (e) => e.audio),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 16,
          children: [
            _Legend(GameColors.correct, 'Hit'),
            _Legend(GameColors.missed, 'Missed'),
            _Legend(GameColors.wrong, 'False alarm'),
          ],
        ),
        const SizedBox(height: 8),
        if (errors.isEmpty) const Text('No mistakes this round.'),
        for (final i in errors)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
            title: Text(_describe(timeline[i])),
            subtitle: Text(
              'Showed ${_cellNames[timeline[i].cell]}, '
              'said ${kLetters[timeline[i].letter]}',
            ),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    Outcome? Function(TimelineEntry) pick,
  ) {
    final empty = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Row(
      children: [
        SizedBox(width: 68, child: Text(label)),
        for (var i = 0; i < timeline.length; i++)
          Semantics(
            label: '$label trial ${i + 1}: ${pick(timeline[i])?.name ?? ''}',
            child: Container(
              width: 12,
              height: 20,
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: switch (pick(timeline[i])) {
                  Outcome.hit => GameColors.correct,
                  Outcome.miss => GameColors.missed,
                  Outcome.falseAlarm => GameColors.wrong,
                  _ => empty,
                },
              ),
            ),
          ),
      ],
    );
  }

  String _describe(TimelineEntry e) {
    String? part(Outcome? o, String name, bool lure) => switch (o) {
          Outcome.miss => 'Missed $name match',
          Outcome.falseAlarm =>
            'False $name alarm${lure ? ' (lure: off by one)' : ''}',
          _ => null,
        };
    return [
      part(e.position, 'position', e.positionLure),
      part(e.audio, 'sound', e.audioLure),
    ].nonNulls.join('. ');
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.square_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label),
        ],
      );
}
