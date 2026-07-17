import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// yyyy-mm-dd biçiminde gün anahtarı.
String streakDayKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Günlük çalışma serisi durumu.
@immutable
class StreakState {
  const StreakState({
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.lastActiveDay = '',
  });

  final int currentStreak;
  final int bestStreak;

  /// Son aktif gün, yyyy-mm-dd. Hiç aktivite yoksa boş string.
  final String lastActiveDay;

  /// Bugün en az bir aktivite yapıldı mı?
  bool get isActiveToday => lastActiveDay == streakDayKey(DateTime.now());

  StreakState copyWith({
    int? currentStreak,
    int? bestStreak,
    String? lastActiveDay,
  }) {
    return StreakState(
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastActiveDay: lastActiveDay ?? this.lastActiveDay,
    );
  }
}

class StreakController extends StateNotifier<StreakState> {
  StreakController() : super(const StreakState()) {
    _load();
  }

  static const _kCurrent = 'streak_current';
  static const _kBest = 'streak_best';
  static const _kLastDay = 'streak_last_day';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var current = prefs.getInt(_kCurrent) ?? 0;
      final last = prefs.getString(_kLastDay) ?? '';

      // Dünden daha eski bir aktiviteyse seri kopmuştur; görünümü sıfırla.
      final now = DateTime.now();
      final today = streakDayKey(now);
      final yesterday = streakDayKey(now.subtract(const Duration(days: 1)));
      if (last.isNotEmpty && last != today && last != yesterday) {
        current = 0;
      }

      state = StreakState(
        currentStreak: current,
        bestStreak: prefs.getInt(_kBest) ?? 0,
        lastActiveDay: last,
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCurrent, state.currentStreak);
      await prefs.setInt(_kBest, state.bestStreak);
      await prefs.setString(_kLastDay, state.lastActiveDay);
    } catch (_) {}
  }

  /// Bugünün ilk aktivitesinde seriyi günceller; aynı gün tekrar çağrılırsa
  /// hiçbir şey yapmaz.
  void recordActivity() {
    final now = DateTime.now();
    final today = streakDayKey(now);
    if (state.lastActiveDay == today) return;

    final yesterday = streakDayKey(now.subtract(const Duration(days: 1)));
    final next = state.lastActiveDay == yesterday ? state.currentStreak + 1 : 1;

    state = StreakState(
      currentStreak: next,
      bestStreak: max(state.bestStreak, next),
      lastActiveDay: today,
    );
    _persist();
  }
}

final streakProvider = StateNotifierProvider<StreakController, StreakState>(
  (ref) => StreakController(),
);
