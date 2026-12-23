import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class MatchButton extends StatefulWidget {
  const MatchButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.animate,
    this.highlight,
  });

  final String label;
  final IconData icon;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool animate;

  /// Feedback or "registered" colour.
  final Color? highlight;

  @override
  State<MatchButton> createState() => _MatchButtonState();
}

class _MatchButtonState extends State<MatchButton> {
  bool _down = false;

  void _setDown(bool value) {
    if (mounted) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final duration =
        widget.animate ? const Duration(milliseconds: 90) : Duration.zero;
    final highlight = widget.highlight;
    final background = highlight ?? scheme.surfaceContainerHighest;
    final foreground = highlight == null
        ? scheme.onSurface
        : highlight == scheme.primary
            ? scheme.onPrimary
            : Colors.black;
    // A shape as well as a colour, for colour-blind players.
    final icon = highlight == GameColors.correct
        ? Icons.check_rounded
        : highlight == GameColors.wrong
            ? Icons.close_rounded
            : highlight == GameColors.missed
                ? Icons.priority_high_rounded
                : widget.icon;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      onTap: widget.onPressed,
      excludeSemantics: true,
      // A raw pointer listener reacts on touch-down and lets both buttons be
      // pressed at the same moment for a dual match.
      child: Listener(
        onPointerDown: (_) {
          if (!enabled) return;
          _setDown(true);
          widget.onPressed!();
        },
        onPointerUp: (_) => _setDown(false),
        onPointerCancel: (_) => _setDown(false),
        child: AnimatedScale(
          scale: _down && widget.animate ? 0.95 : 1,
          duration: duration,
          child: AnimatedOpacity(
            opacity: enabled ? 1 : 0.45,
            duration: duration,
            child: AnimatedContainer(
              duration: duration,
              height: 108,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: highlight ?? scheme.primary.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: background.withValues(
                      alpha: highlight == null ? 0 : 0.45,
                    ),
                    blurRadius: highlight == null ? 0 : 20,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: foreground, size: 34),
                  const SizedBox(height: 4),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Position / Sound pair, optionally mirrored.
class MatchButtons extends StatelessWidget {
  const MatchButtons({
    super.key,
    required this.swap,
    required this.animate,
    required this.onPosition,
    required this.onAudio,
    this.positionHighlight,
    this.audioHighlight,
  });

  final bool swap;
  final bool animate;
  final VoidCallback? onPosition;
  final VoidCallback? onAudio;
  final Color? positionHighlight;
  final Color? audioHighlight;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      Expanded(
        child: MatchButton(
          label: 'Position',
          icon: Icons.grid_view_rounded,
          onPressed: onPosition,
          highlight: positionHighlight,
          animate: animate,
        ),
      ),
      Expanded(
        child: MatchButton(
          label: 'Sound',
          icon: Icons.volume_up_rounded,
          onPressed: onAudio,
          highlight: audioHighlight,
          animate: animate,
        ),
      ),
    ];
    final ordered = swap ? buttons.reversed.toList() : buttons;
    return Row(
      children: [ordered.first, const SizedBox(width: 16), ordered.last],
    );
  }
}
