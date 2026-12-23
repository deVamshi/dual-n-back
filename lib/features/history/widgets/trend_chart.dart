import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/stats.dart';

class Series {
  const Series(this.label, this.color, this.value);

  final String label;
  final Color color;
  final double Function(DayStats) value;
}

/// A line per series, one point per training day, spaced by calendar date.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.title,
    required this.data,
    required this.series,
    required this.animate,
    this.minY,
    this.maxY,
  });

  final String title;
  final List<DayStats> data;
  final List<Series> series;
  final bool animate;
  final double? minY;
  final double? maxY;

  @override
  Widget build(BuildContext context) {
    // UTC dates, so a daylight-saving day still counts as one.
    DateTime utc(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    final first = data.isEmpty ? DateTime.utc(2000) : utc(data.first.day);
    double x(DayStats d) => utc(d.day).difference(first).inDays.toDouble();
    final last = data.isEmpty ? 0.0 : x(data.last);
    final labelStyle = Theme.of(context).textTheme.bodySmall;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (series.length > 1)
              Wrap(
                spacing: 16,
                children: [
                  for (final s in series)
                    Text('● ${s.label}', style: TextStyle(color: s.color)),
                ],
              ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: data.isEmpty
                  ? const Center(child: Text('No sessions in this range.'))
                  : LineChart(
                      duration: animate
                          ? const Duration(milliseconds: 250)
                          : Duration.zero,
                      LineChartData(
                        minX: last == 0 ? -1 : 0,
                        maxX: last == 0 ? 1 : last,
                        minY: minY,
                        maxY: maxY,
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(drawVerticalLine: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 36,
                              getTitlesWidget: (value, meta) =>
                                  Text(meta.formattedValue, style: labelStyle),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              interval: max(1, (last / 4).ceil()).toDouble(),
                              getTitlesWidget: (value, meta) {
                                if (value != value.roundToDouble()) {
                                  return const SizedBox.shrink();
                                }
                                final d = first.add(
                                  Duration(days: value.toInt()),
                                );
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    '${d.day}/${d.month}',
                                    style: labelStyle,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          for (final s in series)
                            LineChartBarData(
                              color: s.color,
                              barWidth: 3,
                              isCurved: true,
                              preventCurveOverShooting: true,
                              belowBarData: BarAreaData(
                                show: series.length == 1,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    s.color.withValues(alpha: 0.35),
                                    s.color.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                              spots: [
                                for (final d in data) FlSpot(x(d), s.value(d)),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
