import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Öğrenme yolu ilerlemesi — açık ders + ders başına yıldız.
@immutable
class LearnState {
  const LearnState({
    this.unlockedIndex = 0,
    this.starsByLesson = const {},
    this.totalLessonXp = 0,
  });

  /// Oynanabilir en yüksek ders index'i.
  final int unlockedIndex;
  final Map<int, int> starsByLesson;
  final int totalLessonXp;

  int starsOf(int lessonIndex) => starsByLesson[lessonIndex] ?? 0;
  bool isUnlocked(int lessonIndex) => lessonIndex <= unlockedIndex;
  bool isCompleted(int lessonIndex) => starsOf(lessonIndex) > 0;

  int get totalStars =>
      starsByLesson.values.fold(0, (sum, s) => sum + s);

  int get completedCount =>
      starsByLesson.values.where((s) => s > 0).length;

  LearnState copyWith({
    int? unlockedIndex,
    Map<int, int>? starsByLesson,
    int? totalLessonXp,
  }) {
    return LearnState(
      unlockedIndex: unlockedIndex ?? this.unlockedIndex,
      starsByLesson: starsByLesson ?? this.starsByLesson,
      totalLessonXp: totalLessonXp ?? this.totalLessonXp,
    );
  }
}

class LearnController extends StateNotifier<LearnState> {
  LearnController() : super(const LearnState()) {
    _load();
  }

  static const _kUnlocked = 'learn_unlocked';
  static const _kStars = 'learn_stars';
  static const _kXp = 'learn_xp';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final starsRaw = prefs.getString(_kStars);
      final map = <int, int>{};
      if (starsRaw != null) {
        (jsonDecode(starsRaw) as Map<String, dynamic>).forEach(
          (k, v) => map[int.parse(k)] = v as int,
        );
      }
      state = LearnState(
        unlockedIndex: prefs.getInt(_kUnlocked) ?? 0,
        starsByLesson: map,
        totalLessonXp: prefs.getInt(_kXp) ?? 0,
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kUnlocked, state.unlockedIndex);
      await prefs.setInt(_kXp, state.totalLessonXp);
      await prefs.setString(
        _kStars,
        jsonEncode(
          state.starsByLesson.map((k, v) => MapEntry('$k', v)),
        ),
      );
    } catch (_) {}
  }

  /// Ders bitti: yıldız kaydet, sonraki dersi aç.
  void completeLesson(int lessonIndex, int stars, int xp) {
    final map = Map<int, int>.from(state.starsByLesson);
    if (stars > (map[lessonIndex] ?? 0)) {
      map[lessonIndex] = stars;
    }
    state = state.copyWith(
      starsByLesson: map,
      unlockedIndex: lessonIndex + 1 > state.unlockedIndex
          ? lessonIndex + 1
          : state.unlockedIndex,
      totalLessonXp: state.totalLessonXp + xp,
    );
    _persist();
  }
}

final learnProvider = StateNotifierProvider<LearnController, LearnState>(
  (ref) => LearnController(),
);
