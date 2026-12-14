import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quiz/mode_spec.dart';
import 'atlas.dart';

/// The last quiz started, for Home's "Continue" card.
typedef LastPlayed = QuizKey;

QuizKey _keyFromJson(Map<String, dynamic> j) => quizKey(
  QuizMode.values.byName(j['mode'] as String),
  j['continent'] as String?,
  atlas: AtlasId.values.asNameMap()[j['atlas']] ?? AtlasId.world,
  difficulty: Difficulty.values.asNameMap()[j['level']] ?? Difficulty.medium,
  borders: j['borders'] as bool? ?? true,
);

Map<String, dynamic> _keyToJson(QuizKey k) => {
  'mode': k.mode.name,
  'continent': k.continent,
  if (k.atlas != AtlasId.world) 'atlas': k.atlas.name,
  if (k.difficulty != Difficulty.medium) 'level': k.difficulty.name,
  if (!k.borders) 'borders': false,
};

/// One finished quiz.
class QuizRecord {
  const QuizRecord({
    required this.mode,
    required this.continent,
    required this.score,
    required this.total,
    required this.elapsed,
    required this.at,
    required this.missed,
    this.asked,
    this.atlas = AtlasId.world,
    this.difficulty = Difficulty.medium,
    this.borders = true,
  });

  factory QuizRecord.fromJson(Map<String, dynamic> j) => QuizRecord(
    mode: QuizMode.values.byName(j['mode'] as String),
    continent: j['continent'] as String?,
    score: j['score'] as int,
    total: j['total'] as int,
    elapsed: Duration(milliseconds: j['ms'] as int),
    at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
    missed: (j['missed'] as List).cast<String>(),
    asked: (j['asked'] as List?)?.cast<String>(),
    atlas: AtlasId.values.asNameMap()[j['atlas']] ?? AtlasId.world,
    difficulty: Difficulty.values.asNameMap()[j['level']] ?? Difficulty.medium,
    borders: j['borders'] as bool? ?? true,
  );

  final QuizMode mode;
  final String? continent;
  final int score;
  final int total;
  final Duration elapsed;
  final DateTime at;

  /// Country ids answered wrong or not named.
  final List<String> missed;

  /// Every country id in the quiz. Null on results saved before this was
  /// recorded; readers fall back to the region's countries.
  final List<String>? asked;

  /// Countries or US states.
  final AtlasId atlas;
  final Difficulty difficulty;
  final bool borders;

  QuizKey get key => quizKey(mode, continent, atlas: atlas, difficulty: difficulty, borders: borders);

  /// Ranks results on one board: the higher score first (for streak games,
  /// the longer streak), then the faster time.
  bool beats(QuizRecord other) {
    final (a, b) = mode.streak ? (score, other.score) : (ratio, other.ratio);
    return a > b || a == b && elapsed < other.elapsed;
  }

  double get ratio => total == 0 ? 0 : score / total;

  Map<String, dynamic> toJson() => {
    ..._keyToJson(key),
    'score': score,
    'total': total,
    'ms': elapsed.inMilliseconds,
    'at': at.millisecondsSinceEpoch,
    'missed': missed,
    'asked': ?asked,
  };
}

/// Quiz history and the "Continue" target, kept on device.
/// Without [_prefs] (tests) it lives in memory only.
class StatsStore extends ChangeNotifier {
  StatsStore([this._prefs]) {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      final raw = prefs.getString(_recordsKey);
      if (raw != null) {
        records.addAll((jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(QuizRecord.fromJson));
      }
      final last = prefs.getString(_lastKey);
      if (last != null) {
        lastPlayed.value = _keyFromJson(jsonDecode(last) as Map<String, dynamic>);
      }
    } on Object catch (e) {
      // A renamed mode or corrupt value must not stop the app from starting.
      debugPrint('stats: ignoring stored data ($e)');
    }
    lastPlayed.addListener(() {
      final l = lastPlayed.value;
      if (l != null) {
        prefs.setString(_lastKey, jsonEncode(_keyToJson(l)));
      }
    });
  }

  static Future<StatsStore> load() async => StatsStore(await SharedPreferences.getInstance());

  static const _recordsKey = 'records.v1';
  static const _lastKey = 'lastPlayed.v1';

  /// Oldest first; capped so storage stays small.
  static const maxRecords = 500;

  final SharedPreferences? _prefs;
  final records = <QuizRecord>[];
  final lastPlayed = ValueNotifier<LastPlayed?>(null);

  void add(QuizRecord r) {
    records.add(r);
    if (records.length > maxRecords) records.removeRange(0, records.length - maxRecords);
    _prefs?.setString(_recordsKey, jsonEncode([for (final r in records) r.toJson()]));
    notifyListeners();
  }

  /// Forget every result and the Continue target.
  void reset() {
    records.clear();
    lastPlayed.value = null;
    _prefs?.remove(_recordsKey);
    _prefs?.remove(_lastKey);
    notifyListeners();
  }

  /// Best result for one quiz variant: score first, then time.
  QuizRecord? best(QuizKey key) {
    QuizRecord? best;
    for (final r in records) {
      if (r.key == key && (best == null || r.beats(best))) best = r;
    }
    return best;
  }

  /// The [limit] best results for one variant, best first: this device's
  /// leaderboard.
  List<QuizRecord> top(QuizKey key, {int limit = 10}) {
    final list = [
      for (final r in records)
        if (r.key == key) r,
    ]..sort((a, b) => a.beats(b) ? -1 : (b.beats(a) ? 1 : 0));
    return list.take(limit).toList();
  }

  /// What the player knows in one skill: for each country ever asked in a
  /// [tab] quiz, true if its latest answer was right. [regionIds] stands in
  /// for [QuizRecord.asked] on older results.
  Map<String, bool> knowledge(QuizTab tab, Iterable<String> Function(String? region) regionIds) {
    final known = <String, bool>{};
    for (final r in records) {
      if (r.mode.tab != tab || r.atlas != AtlasId.world) continue;
      final missed = r.missed.toSet();
      for (final id in r.asked ?? regionIds(r.continent)) {
        known[id] = !missed.contains(id);
      }
    }
    return known;
  }

  /// Country ids missed most often across every quiz, most first.
  List<(String, int)> mostMissed({int limit = 10}) {
    final counts = <String, int>{};
    for (final r in records) {
      for (final id in r.missed) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted.take(limit)) (e.key, e.value)];
  }
}
