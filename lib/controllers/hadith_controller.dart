import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hadis yolu ilerlemesi — açık ders + ders başına yıldız.
@immutable
class HadithProgressState {
  const HadithProgressState({
    this.unlockedIndex = 0,
    this.starsByLesson = const {},
  });

  final int unlockedIndex;
  final Map<int, int> starsByLesson;

  int starsOf(int index) => starsByLesson[index] ?? 0;
  bool isUnlocked(int index) => index <= unlockedIndex;
  bool isCompleted(int index) => starsOf(index) > 0;

  int get completedCount =>
      starsByLesson.values.where((s) => s > 0).length;

  HadithProgressState copyWith({
    int? unlockedIndex,
    Map<int, int>? starsByLesson,
  }) {
    return HadithProgressState(
      unlockedIndex: unlockedIndex ?? this.unlockedIndex,
      starsByLesson: starsByLesson ?? this.starsByLesson,
    );
  }
}

class HadithController extends StateNotifier<HadithProgressState> {
  HadithController() : super(const HadithProgressState()) {
    _load();
  }

  static const _kUnlocked = 'hadith_unlocked';
  static const _kStars = 'hadith_stars';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStars);
      final map = <int, int>{};
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach(
          (k, v) => map[int.parse(k)] = v as int,
        );
      }
      state = HadithProgressState(
        unlockedIndex: prefs.getInt(_kUnlocked) ?? 0,
        starsByLesson: map,
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kUnlocked, state.unlockedIndex);
      await prefs.setString(
        _kStars,
        jsonEncode(state.starsByLesson.map((k, v) => MapEntry('$k', v))),
      );
    } catch (_) {}
  }

  void completeLesson(int index, int stars) {
    final map = Map<int, int>.from(state.starsByLesson);
    if (stars > (map[index] ?? 0)) map[index] = stars;
    state = state.copyWith(
      starsByLesson: map,
      unlockedIndex:
          index + 1 > state.unlockedIndex ? index + 1 : state.unlockedIndex,
    );
    _persist();
  }
}

final hadithProvider =
    StateNotifierProvider<HadithController, HadithProgressState>(
  (ref) => HadithController(),
);
