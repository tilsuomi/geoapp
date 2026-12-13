import 'package:material_ui/material_ui.dart';

/// Spacing steps on the 4 pt grid. See DESIGN.md.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class Radii {
  static const control = 10.0;
  static const row = 14.0;
  static const panel = 20.0;
}

class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.surfacePressed,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.separator,
    required this.accent,
    required this.onAccent,
    required this.correct,
    required this.wrong,
    required this.mapWater,
    required this.mapLand,
    required this.mapMuted,
    required this.mapBorder,
  });

  final Color background;
  final Color surface;
  final Color surfacePressed;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color separator;
  final Color accent;
  final Color onAccent;
  final Color correct;
  final Color wrong;
  final Color mapWater;
  final Color mapLand;

  /// Land that is not part of the quiz (Greenland, Western Sahara...).
  final Color mapMuted;
  final Color mapBorder;

  static const light = Palette(
    background: Color(0xFFF6F5F3),
    surface: Color(0xFFFFFFFF),
    surfacePressed: Color(0xFFEDEBE7),
    label: Color(0xFF1C1B19),
    secondaryLabel: Color(0xFF6B6862),
    tertiaryLabel: Color(0xFFA19E97),
    separator: Color(0xFFDCD9D3),
    accent: Color(0xFF1F4FA8),
    onAccent: Color(0xFFFFFFFF),
    correct: Color(0xFF1E8A4C),
    wrong: Color(0xFFC7362B),
    mapWater: Color(0xFFEDF0F2),
    mapLand: Color(0xFFDDD8CE),
    mapMuted: Color(0xFFE8E5DF),
    mapBorder: Color(0xFFF9F8F6),
  );

  static const dark = Palette(
    background: Color(0xFF121110),
    surface: Color(0xFF1E1D1B),
    surfacePressed: Color(0xFF2A2926),
    label: Color(0xFFF2F0EC),
    secondaryLabel: Color(0xFF9E9A93),
    tertiaryLabel: Color(0xFF6B6862),
    separator: Color(0xFF33312E),
    accent: Color(0xFF6E9BEF),
    onAccent: Color(0xFF0B1730),
    correct: Color(0xFF4CC27E),
    wrong: Color(0xFFF0675B),
    mapWater: Color(0xFF0E1013),
    mapLand: Color(0xFF34322E),
    mapMuted: Color(0xFF242320),
    mapBorder: Color(0xFF16171A),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// The fixed type scale. Colour is applied by the caller.
abstract final class TextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  static const largeTitle = TextStyle(fontSize: 34, height: 41 / 34, fontWeight: FontWeight.w600, letterSpacing: -0.4);
  static const title = TextStyle(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w600, letterSpacing: -0.3);
  static const title2 = TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const body = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w400, letterSpacing: -0.2);
  static const bodyStrong = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const callout = TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w400, letterSpacing: -0.1);
  static const footnote = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400);
  static const numeric = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, fontFeatures: _tabular);
  static const score = TextStyle(fontSize: 64, height: 1, fontWeight: FontWeight.w600, letterSpacing: -1.5, fontFeatures: _tabular);
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness, primary: p.accent, surface: p.surface),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accent, selectionColor: p.accent.withValues(alpha: 0.25)),
  );
}
