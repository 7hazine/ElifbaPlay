import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Oyun kimlikleri — high score haritası için.
abstract final class GameIds {
  static const blockBlast = 'block_blast';
  static const fruitCatch = 'fruit_catch';
  static const memory = 'memory';
  static const balloon = 'balloon';
  static const starPath = 'star_path';
  static const letterSort = 'letter_sort';
  static const syllableBuilder = 'syllable';
  static const letterConnect = 'letter_connect';
  static const echoChain = 'echo_chain';
  static const treasureMap = 'treasure';
  static const vowelTarget = 'vowel_target';
  static const raRush = 'ra_rush';
  static const bubblePop = 'bubble_pop';
  static const letterTrain = 'letter_train';
  static const luckyWheel = 'lucky_wheel';
  static const moleWhack = 'mole_whack';
  static const letterFlappy = 'letter_flappy';
  static const letterMatch3 = 'letter_match3';
  static const letterRunner = 'letter_runner';
  static const letter3dRunner = 'letter_3d_runner';
  static const letterQuest = 'letter_quest';
  static const letterRhythm = 'letter_rhythm';
}

@immutable
class ScoreState {
  const ScoreState({
    this.totalScore = 0,
    this.stars = 0,
    this.level = 1,
    this.bestByGame = const {},
    this.playsByGame = const {},
    this.lettersHeard = const {},
    this.comboRecord = 0,
  });

  final int totalScore;
  final int stars;
  final int level;
  final Map<String, int> bestByGame;
  final Map<String, int> playsByGame;
  final Set<String> lettersHeard;
  final int comboRecord;

  int bestOf(String gameId) => bestByGame[gameId] ?? 0;

  /// Her 500 puanda seviye.
  static int levelFor(int score) => 1 + (score ~/ 500);

  ScoreState copyWith({
    int? totalScore,
    int? stars,
    int? level,
    Map<String, int>? bestByGame,
    Map<String, int>? playsByGame,
    Set<String>? lettersHeard,
    int? comboRecord,
  }) {
    return ScoreState(
      totalScore: totalScore ?? this.totalScore,
      stars: stars ?? this.stars,
      level: level ?? this.level,
      bestByGame: bestByGame ?? this.bestByGame,
      playsByGame: playsByGame ?? this.playsByGame,
      lettersHeard: lettersHeard ?? this.lettersHeard,
      comboRecord: comboRecord ?? this.comboRecord,
    );
  }
}

class ScoreController extends StateNotifier<ScoreState> {
  ScoreController() : super(const ScoreState()) {
    _load();
  }

  static const _kTotal = 'score_total';
  static const _kStars = 'score_stars';
  static const _kBest = 'score_best_map';
  static const _kPlays = 'score_plays_map';
  static const _kCombo = 'score_combo_record';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bestRaw = prefs.getString(_kBest);
      final playsRaw = prefs.getString(_kPlays);
      final total = prefs.getInt(_kTotal) ?? 0;
      state = ScoreState(
        totalScore: total,
        stars: prefs.getInt(_kStars) ?? 0,
        level: ScoreState.levelFor(total),
        bestByGame: bestRaw == null
            ? {}
            : Map<String, int>.from(jsonDecode(bestRaw) as Map),
        playsByGame: playsRaw == null
            ? {}
            : Map<String, int>.from(jsonDecode(playsRaw) as Map),
        comboRecord: prefs.getInt(_kCombo) ?? 0,
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kTotal, state.totalScore);
      await prefs.setInt(_kStars, state.stars);
      await prefs.setInt(_kCombo, state.comboRecord);
      await prefs.setString(_kBest, jsonEncode(state.bestByGame));
      await prefs.setString(_kPlays, jsonEncode(state.playsByGame));
    } catch (_) {}
  }

  /// Oturum skoru kaydı: toplam XP + best + yıldız.
  void commitSession({
    required String gameId,
    required int sessionScore,
    int starsEarned = 1,
    int comboPeak = 0,
  }) {
    if (sessionScore <= 0 && starsEarned <= 0) return;

    final best = Map<String, int>.from(state.bestByGame);
    final plays = Map<String, int>.from(state.playsByGame);
    best[gameId] = (best[gameId] ?? 0) < sessionScore
        ? sessionScore
        : (best[gameId] ?? 0);
    plays[gameId] = (plays[gameId] ?? 0) + 1;

    final total = state.totalScore + sessionScore;
    state = state.copyWith(
      totalScore: total,
      stars: state.stars + starsEarned,
      level: ScoreState.levelFor(total),
      bestByGame: best,
      playsByGame: plays,
      comboRecord: comboPeak > state.comboRecord ? comboPeak : state.comboRecord,
    );
    _persist();
  }

  void addInstantPoints(int points, {int stars = 0}) {
    if (points <= 0 && stars <= 0) return;
    final total = state.totalScore + points;
    state = state.copyWith(
      totalScore: total,
      stars: state.stars + stars,
      level: ScoreState.levelFor(total),
    );
    _persist();
  }

  void markLetterHeard(String id) {
    state = state.copyWith(lettersHeard: {...state.lettersHeard, id});
  }
}

final scoreProvider = StateNotifierProvider<ScoreController, ScoreState>(
  (ref) => ScoreController(),
);

/// Geriye uyumluluk — eski progressProvider referansları.
typedef ProgressState = ScoreState;
typedef ProgressController = ScoreController;
final progressProvider = scoreProvider;
