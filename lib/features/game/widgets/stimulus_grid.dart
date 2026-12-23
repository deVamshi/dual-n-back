import 'package:material_ui/material_ui.dart';

import '../engine/models.dart';

class StimulusGrid extends StatelessWidget {
  const StimulusGrid({
    super.key,
    required this.activeCell,
    required this.nineCells,
    required this.showFixation,
    required this.animate,
  });

  final int? activeCell;
  final bool nineCells;
  final bool showFixation;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 3; col++)
                    Expanded(child: _cell(scheme, row * 3 + col)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(ColorScheme scheme, int index) {
    final centre = index == kCentreCell;
    final active = activeCell == index;
    final cross = centre && showFixation && !active
        ? Center(child: Icon(Icons.add, color: scheme.outline, size: 28))
        : null;
    if (centre && !nineCells) return cross ?? const SizedBox.shrink();
    final duration =
        animate ? const Duration(milliseconds: 110) : Duration.zero;
    return Padding(
      padding: const EdgeInsets.all(5),
      child: AnimatedScale(
        scale: active && animate ? 1.04 : 1,
        duration: duration,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          key: ValueKey('cell-$index'),
          duration: duration,
          decoration: BoxDecoration(
            color: active ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: active ? 0.6 : 0),
                blurRadius: active ? 24 : 0,
                spreadRadius: active ? 2 : 0,
              ),
            ],
          ),
          child: cross,
        ),
      ),
    );
  }
}
