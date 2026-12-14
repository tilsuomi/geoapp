import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../../quiz/mode_spec.dart';

/// User preferences, kept on device. Without [_prefs] (tests) in memory only.
class AppSettings extends ChangeNotifier {
  AppSettings([this._prefs]) {
    final prefs = _prefs;
    if (prefs == null) return;
    _theme = ThemeMode.values.asNameMap()[prefs.getString('theme')] ?? ThemeMode.system;
    _unMembersOnly = prefs.getBool('unMembersOnly') ?? false;
    _reduceMotion = prefs.getBool('reduceMotion') ?? false;
    _difficulty = Difficulty.values.asNameMap()[prefs.getString('flagDifficulty')] ?? Difficulty.medium;
    _borders = prefs.getBool('mapBorders') ?? true;
  }

  static Future<AppSettings> load() async => AppSettings(await SharedPreferences.getInstance());

  final SharedPreferences? _prefs;

  ThemeMode _theme = ThemeMode.system;
  ThemeMode get theme => _theme;
  set theme(ThemeMode v) {
    _theme = v;
    _prefs?.setString('theme', v.name);
    notifyListeners();
  }

  /// Leave out Kosovo, Taiwan (partly recognised) and Palestine, Vatican City
  /// (UN observers).
  bool _unMembersOnly = false;
  bool get unMembersOnly => _unMembersOnly;
  set unMembersOnly(bool v) {
    _unMembersOnly = v;
    _prefs?.setBool('unMembersOnly', v);
    notifyListeners();
  }

  /// Crossfades instead of movement, on top of the system setting.
  bool _reduceMotion = false;
  bool get reduceMotion => _reduceMotion;
  set reduceMotion(bool v) {
    _reduceMotion = v;
    _prefs?.setBool('reduceMotion', v);
    notifyListeners();
  }

  /// Flag quizzes: which flags and how alike the options are.
  Difficulty _difficulty = Difficulty.medium;
  Difficulty get difficulty => _difficulty;
  set difficulty(Difficulty v) {
    _difficulty = v;
    _prefs?.setString('flagDifficulty', v.name);
    notifyListeners();
  }

  /// Map quizzes: draw the borders between countries, or only the land.
  bool _borders = true;
  bool get borders => _borders;
  set borders(bool v) {
    _borders = v;
    _prefs?.setBool('mapBorders', v);
    notifyListeners();
  }
}
