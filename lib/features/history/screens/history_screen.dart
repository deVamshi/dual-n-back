import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../game/screens/summary_screen.dart';
import '../../progress/domain/progression.dart';
import '../data/export_service.dart';
import '../domain/session_record.dart';

String formatDate(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)}/${t.year} '
      '${two(t.hour)}:${two(t.minute)}';
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// 0 means no filter.
  int _level = 0;
  int _days = 0;

  bool _matches(SessionRecord r) {
    if (_level != 0 && r.n != _level) return false;
    if (_days == 0) return true;
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - _days + 1);
    return !r.timestamp.isBefore(from);
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(historyProvider);
    final levels = {for (final r in all) r.n}.toList()..sort();
    final shown = all.where(_matches).toList().reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          Builder(
            builder: (context) => PopupMenuButton<ExportFormat>(
              tooltip: 'Export all sessions',
              icon: const Icon(Icons.ios_share),
              onSelected: (f) => exportHistory(context, all, f),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: ExportFormat.json,
                  child: Text('Export JSON (backup)'),
                ),
                PopupMenuItem(
                  value: ExportFormat.csv,
                  child: Text('Export CSV'),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                DropdownButton<int>(
                  value: _level,
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('All levels')),
                    for (final n in levels)
                      DropdownMenuItem(value: n, child: Text('$n-Back')),
                  ],
                  onChanged: (v) => setState(() => _level = v!),
                ),
                const SizedBox(width: 24),
                DropdownButton<int>(
                  value: _days,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('All time')),
                    DropdownMenuItem(value: 7, child: Text('Last 7 days')),
                    DropdownMenuItem(value: 30, child: Text('Last 30 days')),
                  ],
                  onChanged: (v) => setState(() => _days = v!),
                ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('No sessions to show.'))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final r = shown[i];
                      final stars = starsFor(r.accuracy);
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${r.n}')),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  "${percent(r.accuracy)} · "
                                  "d' ${r.dPrime.toStringAsFixed(2)}",
                                ),
                              ),
                              const SizedBox(width: 8),
                              for (var j = 0; j < stars; j++)
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: GameColors.gold,
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${formatDate(r.timestamp)} · +${xpFor(r)} XP\n'
                            'Position ${percent(r.visualAccuracy)}, '
                            'Sound ${percent(r.audioAccuracy)}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => SummaryScreen(record: r),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
