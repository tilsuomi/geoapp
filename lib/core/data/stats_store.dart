import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quiz/mode_spec.dart';
import 'atlas.dart';

/// The last quiz started, for Home's "Continue" card.
typedef LastPlayed = ({QuizMode mode, String? continent, AtlasId atlas});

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

  double get ratio => total == 0 ? 0 : score / total;

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'continent': continent,
        'score': score,
        'total': total,
        'ms': elapsed.inMilliseconds,
        'at': at.millisecondsSinceEpoch,
        'missed': missed,
        'asked': ?asked,
        if (atlas != AtlasId.world) 'atlas': atlas.name,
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
        final j = jsonDecode(last) as Map<String, dynamic>;
        lastPlayed.value = (
          mode: QuizMode.values.byName(j['mode'] as String),
          continent: j['continent'] as String?,
          atlas: AtlasId.values.asNameMap()[j['atlas']] ?? AtlasId.world,
        );
      }
    } on Object catch (e) {
      // A renamed mode or corrupt value must not stop the app from starting.
      debugPrint('stats: ignoring stored data ($e)');
    }
    lastPlayed.addListener(() {
      final l = lastPlayed.value;
      if (l != null) {
        prefs.setString(_lastKey, jsonEncode({'mode': l.mode.name, 'continent': l.continent, 'atlas': l.atlas.name}));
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

  /// Best earlier result for the same mode and region, by score ratio then time.
  QuizRecord? best(QuizMode mode, String? continent, [AtlasId atlas = AtlasId.world]) {
    QuizRecord? best;
    for (final r in records) {
      if (r.mode != mode || r.continent != continent || r.atlas != atlas) continue;
      if (best == null || r.ratio > best.ratio || r.ratio == best.ratio && r.elapsed < best.elapsed) best = r;
    }
    return best;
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
