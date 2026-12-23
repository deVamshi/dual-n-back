import 'package:material_ui/material_ui.dart';

/// Meaning colours, kept separate from the accent scheme.
class GameColors {
  static const correct = Color(0xFF3DDC97);
  static const wrong = Color(0xFFFF6B6B);
  static const missed = Color(0xFFFFB84D);
  static const visual = Color(0xFF4EA8FF);
  static const audio = Color(0xFFC084FC);
  static const streak = Color(0xFFFF8A3D);
  static const gold = Color(0xFFFFC94D);
}

/// The two ends of an accent gradient.
class Accent {
  const Accent(this.name, this.start, this.end);

  final String name;
  final Color start;
  final Color end;
}

/// Indexed by `AppSettings.accent`.
const kAccents = [
  Accent('Violet', Color(0xFF7C5CFF), Color(0xFF4EA8FF)),
  Accent('Ocean', Color(0xFF0A84C6), Color(0xFF14B8A6)),
  Accent('Forest', Color(0xFF15935A), Color(0xFF7CB518)),
  Accent('Sunset', Color(0xFFE8475F), Color(0xFFFF8A3D)),
  Accent('Rose', Color(0xFFD9468F), Color(0xFF9B5DE5)),
];

ThemeData buildTheme(
  Brightness brightness, {
  required bool animations,
  int accent = 0,
}) {
  final dark = brightness == Brightness.dark;
  final colors = kAccents[accent.clamp(0, kAccents.length - 1)];
  var scheme = ColorScheme.fromSeed(
    seedColor: colors.start,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );
  // Soft near-black rather than pure black, to limit glare and smearing.
  scheme = scheme.copyWith(
    surface: dark ? const Color(0xFF0F1120) : const Color(0xFFF6F6FC),
    surfaceContainerLow: dark ? const Color(0xFF181B2E) : Colors.white,
    surfaceContainerHighest:
        dark ? const Color(0xFF262A43) : const Color(0xFFE6E7F4),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: dark ? 0 : 1,
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: buttonShape,
      ),
    ),
    splashFactory: animations ? null : NoSplash.splashFactory,
    pageTransitionsTheme: animations
        ? null
        : const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _NoTransition(),
              TargetPlatform.iOS: _NoTransition(),
            },
          ),
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}
