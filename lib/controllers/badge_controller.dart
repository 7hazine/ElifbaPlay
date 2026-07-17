import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/badge_catalog.dart';
import 'learn_controller.dart';
import 'score_controller.dart';
import 'streak_controller.dart';

/// Kazanılan rozetler: id → kazanım tarihi (yyyy-mm-dd).
@immutable
class BadgeState {
  const BadgeState({this.earned = const {}});

  final Map<String, String> earned;

  bool isEarned(String id) => earned.containsKey(id);
  String? earnedDate(String id) => earned[id];
  int get earnedCount => earned.length;

  BadgeState copyWith({Map<String, String>? earned}) {
    return BadgeState(earned: earned ?? this.earned);
  }
}

class BadgeController extends StateNotifier<BadgeState> {
  BadgeController() : super(const BadgeState()) {
    _load();
  }

  static const _kEarned = 'badges_earned_map';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kEarned);
      if (raw != null) {
        state = BadgeState(
          earned: Map<String, String>.from(jsonDecode(raw) as Map),
        );
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kEarned, jsonEncode(state.earned));
    } catch (_) {}
  }

  /// Koşulları sağlanan ama henüz kazanılmamış rozetleri verir ve
  /// yeni kazanılanların listesini döndürür (UI kutlaması için).
  List<Badge> checkAndAward(BadgeCheckInput input) {
    final newly = <Badge>[];
    for (final badge in BadgeCatalog.all) {
      if (state.isEarned(badge.id)) continue;
      if (badge.condition(input)) newly.add(badge);
    }
    if (newly.isEmpty) return newly;

    final today = streakDayKey(DateTime.now());
    final map = Map<String, String>.from(state.earned);
    for (final badge in newly) {
      map[badge.id] = today;
    }
    state = state.copyWith(earned: map);
    _persist();
    return newly;
  }
}

final badgeProvider = StateNotifierProvider<BadgeController, BadgeState>(
  (ref) => BadgeController(),
);

/// Sık kullanılan kısayol: mevcut skor/öğrenme/seri durumlarından
/// rozet kontrolü yapar; sure ilerlemesi ayrıca verilebilir.
List<Badge> checkBadges(WidgetRef ref, {int surahCompletedCount = 0}) {
  return ref.read(badgeProvider.notifier).checkAndAward(
        BadgeCheckInput(
          score: ref.read(scoreProvider),
          learn: ref.read(learnProvider),
          streak: ref.read(streakProvider),
          surahCompletedCount: surahCompletedCount,
        ),
      );
}
