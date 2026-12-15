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

/// The pixel grid every shape snaps to. Corners are cut in steps instead of
/// rounded, frames are solid pixel lines, and raised things sit on a hard
/// pixel ledge, like a 16-bit game's menus. See DESIGN.md.
abstract final class Px {
  /// One corner step of a panel or button.
  static const step = 4.0;

  /// Frame thickness of panels, rows and buttons.
  static const frame = 3.0;

  /// The ledge under raised panels and buttons.
  static const lift = 4.0;

  /// Screen size of one map pixel. Big enough to read as pixel art, small
  /// enough that every coastline stays true.
  static const map = 2.0;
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
    required this.frame,
    required this.accent,
    required this.onAccent,
    required this.correct,
    required this.onCorrect,
    required this.wrong,
    required this.onWrong,
    required this.gold,
    required this.onGold,
    required this.sky,
    required this.cloud,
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

  /// Pixel frames around panels, rows and buttons, and the ledge under them.
  final Color frame;
  final Color accent;
  final Color onAccent;

  /// Right answers and known places, here and on every map.
  final Color correct;
  final Color onCorrect;
  final Color wrong;
  final Color onWrong;

  /// Power-up gold, by law only for the Daily, streaks and records.
  final Color gold;
  final Color onGold;

  /// The sky behind page titles, top band first; the last band meets [background].
  final List<Color> sky;

  /// Clouds by day, stars by night.
  final Color cloud;
  final Color mapWater;
  final Color mapLand;

  /// Land that is not part of the quiz (Greenland, Western Sahara...).
  final Color mapMuted;
  final Color mapBorder;

  /// Latitude and longitude lines over the sea.
  final Color grid;

  // Daytime overworld: a stepped blue sky, a bright sea, sandy land that
  // turns green as the player learns it, navy pixel frames, power-up gold.
  static const light = Palette(
    background: Color(0xFFDDEEFF),
    surface: Color(0xFFFFFFFF),
    surfacePressed: Color(0xFFCFE3FF),
    label: Color(0xFF062C68),
    secondaryLabel: Color(0xFF34508A),
    tertiaryLabel: Color(0xFF52699A),
    separator: Color(0xFFB4CBEC),
    frame: Color(0xFF062C68),
    accent: Color(0xFF1F5FD6),
    onAccent: Color(0xFFFFFFFF),
    correct: Color(0xFF168A43),
    onCorrect: Color(0xFFFFFFFF),
    wrong: Color(0xFFD7343A),
    onWrong: Color(0xFFFFFFFF),
    gold: Color(0xFFFEC130),
    onGold: Color(0xFF062C68),
    sky: [Color(0xFF2A6FDB), Color(0xFF3B82E6), Color(0xFF5A9CF0), Color(0xFF7DB7F5), Color(0xFFA6D2FA), Color(0xFFC6E2FD), Color(0xFFDDEEFF)],
    cloud: Color(0xFFFFFFFF),
    mapWater: Color(0xFF2B6CD8),
    mapLand: Color(0xFFF4DD95),
    mapMuted: Color(0xFFC9BC94),
    mapBorder: Color(0xFFA9792F),
    grid: Color(0xFFFFFFFF),
  );

  // Night overworld: the same world under a starry navy sky.
  static const dark = Palette(
    background: Color(0xFF0D1838),
    surface: Color(0xFF16285A),
    surfacePressed: Color(0xFF22397A),
    label: Color(0xFFF1F5FF),
    secondaryLabel: Color(0xFFB8C6E8),
    tertiaryLabel: Color(0xFF93A5CF),
    separator: Color(0xFF2C4584),
    frame: Color(0xFF4F70C8),
    accent: Color(0xFF7DB2FF),
    onAccent: Color(0xFF062C68),
    correct: Color(0xFF42D277),
    onCorrect: Color(0xFF052A14),
    wrong: Color(0xFFFF6E6E),
    onWrong: Color(0xFF3A0608),
    gold: Color(0xFFFEC130),
    onGold: Color(0xFF062C68),
    sky: [Color(0xFF030820), Color(0xFF050D2A), Color(0xFF071232), Color(0xFF091537), Color(0xFF0B1739), Color(0xFF0C1839), Color(0xFF0D1838)],
    cloud: Color(0xFFFFF3C4),
    mapWater: Color(0xFF10307A),
    mapLand: Color(0xFF6C80AE),
    mapMuted: Color(0xFF3E5285),
    mapBorder: Color(0xFFB7C8EE),
    grid: Color(0xFFFFFFFF),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// The fixed type scale. Colour is applied by the caller.
abstract final class TextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  /// Pixel display face: titles, scores, buttons. Bundled OFL fonts.
  static const pixel = 'PixelifySans';

  /// Pixel capitals for labels, like a game's HUD.
  static const hud = 'Silkscreen';

  /// Everything people read at length.
  static const text = 'Rubik';

  static TextStyle _display(double size, double weight) => TextStyle(
        fontFamily: pixel,
        fontSize: size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight)],
      );

  static TextStyle _text(double size, double height, double weight) => TextStyle(
        fontFamily: text,
        fontSize: size,
        height: height / size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight)],
      );

  static final largeTitle = _display(44, 700).copyWith(height: 48 / 44);
  static final title = _display(32, 700).copyWith(height: 36 / 32);
  static final title2 = _display(24, 600).copyWith(height: 28 / 24);

  /// Pixel capitals for group labels and HUD readouts.
  static const legend = TextStyle(fontFamily: hud, fontSize: 12, height: 16 / 12, letterSpacing: 1.2);
  static final body = _text(17, 23, 400);
  static final bodyStrong = _text(17, 23, 600);
  static final callout = _text(15, 20, 400);
  static final footnote = _text(13, 18, 400);
  static final numeric = _text(17, 22, 600).copyWith(height: null, fontFeatures: _tabular);
  static final score = _display(80, 700).copyWith(height: 1, fontFeatures: _tabular);

  /// Big pixel buttons.
  static final button = _display(20, 700).copyWith(height: 24 / 20, letterSpacing: 0.4);
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: brightness,
    fontFamily: TextStyles.text,
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness, primary: p.accent, surface: p.surface),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accent, selectionColor: p.accent.withValues(alpha: 0.25)),
  );
}
