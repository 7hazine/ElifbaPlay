import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'energy_controller.dart';
import 'score_controller.dart';

/// Günlük görev türleri.
enum DailyQuestKind {
  hadith,
  game,
  faith, // namaz adımı VEYA sure ezber
}

@immutable
class DailyQuestState {
  const DailyQuestState({
    this.dayKey = '',
    this.hadithDone = false,
    this.gameDone = false,
    this.faithDone = false,
    this.rewardClaimed = false,
  });

  final String dayKey;
  final bool hadithDone;
  final bool gameDone;
  final bool faithDone;
  final bool rewardClaimed;

  int get completedCount =>
      (hadithDone ? 1 : 0) + (gameDone ? 1 : 0) + (faithDone ? 1 : 0);

  bool get allDone => hadithDone && gameDone && faithDone;

  DailyQuestState copyWith({
    String? dayKey,
    bool? hadithDone,
    bool? gameDone,
    bool? faithDone,
    bool? rewardClaimed,
  }) {
    return DailyQuestState(
      dayKey: dayKey ?? this.dayKey,
      hadithDone: hadithDone ?? this.hadithDone,
      gameDone: gameDone ?? this.gameDone,
      faithDone: faithDone ?? this.faithDone,
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
    );
  }
}

class DailyQuestController extends StateNotifier<DailyQuestState> {
  DailyQuestController(this._ref) : super(DailyQuestState(dayKey: _todayKey())) {
    _load();
  }

  final Ref _ref;

  static const _kState = 'daily_quest_state';
  static const questXpEach = 30;
  static const questBonusXp = 50;

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kState);
      if (raw == null) {
        state = DailyQuestState(dayKey: _todayKey());
        return;
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final day = map['day'] as String? ?? '';
      if (day != _todayKey()) {
        state = DailyQuestState(dayKey: _todayKey());
        await _persist();
        return;
      }
      state = DailyQuestState(
        dayKey: day,
        hadithDone: map['hadith'] as bool? ?? false,
        gameDone: map['game'] as bool? ?? false,
        faithDone: map['faith'] as bool? ?? false,
        rewardClaimed: map['reward'] as bool? ?? false,
      );
    } catch (_) {
      state = DailyQuestState(dayKey: _todayKey());
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kState,
        jsonEncode({
          'day': state.dayKey,
          'hadith': state.hadithDone,
          'game': state.gameDone,
          'faith': state.faithDone,
          'reward': state.rewardClaimed,
        }),
      );
    } catch (_) {}
  }

  void _rolloverIfNeeded() {
    if (state.dayKey != _todayKey()) {
      state = DailyQuestState(dayKey: _todayKey());
      _persist();
    }
  }

  /// Görev tamamla; XP verir. Tümü bitince bonus XP + (3★ kuralına uygun) can.
  void complete(DailyQuestKind kind) {
    _rolloverIfNeeded();
    final already = switch (kind) {
      DailyQuestKind.hadith => state.hadithDone,
      DailyQuestKind.game => state.gameDone,
      DailyQuestKind.faith => state.faithDone,
    };
    if (already) return;

    state = switch (kind) {
      DailyQuestKind.hadith => state.copyWith(hadithDone: true),
      DailyQuestKind.game => state.copyWith(gameDone: true),
      DailyQuestKind.faith => state.copyWith(faithDone: true),
    };
    _ref.read(scoreProvider.notifier).addInstantPoints(questXpEach);
    _persist();

    if (state.allDone && !state.rewardClaimed) {
      _claimAllDoneReward();
    }
  }

  void _claimAllDoneReward() {
    state = state.copyWith(rewardClaimed: true);
    _ref.read(scoreProvider.notifier).addInstantPoints(questBonusXp, stars: 1);
    // Günlük 3 görev = 3★ eşdeğeri → can/süre ödülü.
    _ref.read(energyProvider.notifier).addLessonReward();
    _persist();
  }
}

final dailyQuestProvider =
    StateNotifierProvider<DailyQuestController, DailyQuestState>(
  (ref) => DailyQuestController(ref),
);
