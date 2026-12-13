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
    required this.grid,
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

  /// Latitude and longitude lines, and the atlas watermark behind pages.
  final Color grid;

  // Paper atlas: cream paper, blue-black ink, a pale sea, ocean-blue accent.
  static const light = Palette(
    background: Color(0xFFF2ECDF),
    surface: Color(0xFFFBF8F1),
    surfacePressed: Color(0xFFE9E1CF),
    label: Color(0xFF1C2330),
    secondaryLabel: Color(0xFF5A606B),
    tertiaryLabel: Color(0xFF74746C),
    separator: Color(0xFFDCD2BE),
    accent: Color(0xFF1B4F8C),
    onAccent: Color(0xFFFBF8F1),
    correct: Color(0xFF2B7A47),
    wrong: Color(0xFFB4432E),
    mapWater: Color(0xFFD9E4E8),
    mapLand: Color(0xFFF6F1E4),
    mapMuted: Color(0xFFE6DECD),
    mapBorder: Color(0xFFB3A78F),
    grid: Color(0xFF1B4F8C),
  );

  // Night atlas: navy ink with paper-coloured type.
  static const dark = Palette(
    background: Color(0xFF0F151D),
    surface: Color(0xFF17202B),
    surfacePressed: Color(0xFF212C39),
    label: Color(0xFFEDE6D6),
    secondaryLabel: Color(0xFFA2A9B2),
    tertiaryLabel: Color(0xFF858C95),
    separator: Color(0xFF283341),
    accent: Color(0xFF82B4E9),
    onAccent: Color(0xFF0B1A2C),
    correct: Color(0xFF5CC489),
    wrong: Color(0xFFF07C62),
    mapWater: Color(0xFF0A1017),
    mapLand: Color(0xFF34445A),
    mapMuted: Color(0xFF1E2935),
    mapBorder: Color(0xFF7487A0),
    grid: Color(0xFF82B4E9),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// The fixed type scale. Colour is applied by the caller.
abstract final class TextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  /// Atlas serif for display text only; body stays in the system face.
  static const serif = 'Newsreader';
  static TextStyle _display(double size, double weight, double opsz) => TextStyle(
        fontFamily: serif,
        fontSize: size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight), FontVariation('opsz', opsz)],
      );

  static final largeTitle = _display(40, 560, 72).copyWith(height: 44 / 40, letterSpacing: -0.6);
  static final title = _display(30, 560, 48).copyWith(height: 34 / 30, letterSpacing: -0.4);
  static final title2 = _display(24, 560, 24).copyWith(height: 28 / 24, letterSpacing: -0.2);

  /// Small tracked capitals for group labels, like an atlas legend.
  static const legend = TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, letterSpacing: 1.1);
  static const body = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w400, letterSpacing: -0.2);
  static const bodyStrong = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const callout = TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w400, letterSpacing: -0.1);
  static const footnote = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400);
  static const numeric = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, fontFeatures: _tabular);
  static final score = _display(80, 500, 72).copyWith(height: 1, letterSpacing: -2, fontFeatures: _tabular);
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
