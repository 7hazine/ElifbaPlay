import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Enerji + can sistemi.
///
/// Kurallar:
/// - Günlük temel oyun süresi ebeveyn tavanına bağlı (varsayılan 60 dk).
/// - Ders bitirmek +10 dk bonus verir (günlük en fazla +60 dk).
/// - 5 can; oyun kaybedince 1 can gider.
/// - Can bitince reklam yok: ders yaparak +1 can kazanılır.
/// - Yeni günde süre sıfırlanır, canlar tazelenir.
@immutable
class EnergyState {
  const EnergyState({
    this.hearts = maxHearts,
    this.playedMillis = 0,
    this.bonusMillis = 0,
    this.dayKey = '',
    this.baseMillis = defaultBaseMillis,
  });

  static const maxHearts = 5;
  static const defaultBaseMillis = 60 * 60 * 1000; // 60 dk
  static const maxBonusMillis = 60 * 60 * 1000; // +60 dk
  static const lessonBonusMillis = 10 * 60 * 1000; // ders başına +10 dk

  final int hearts;
  final int playedMillis;
  final int bonusMillis;
  final String dayKey;

  /// Ebeveyn paneliyle ayarlanan günlük temel süre.
  final int baseMillis;

  int get totalAllowedMillis => baseMillis + bonusMillis;
  int get remainingMillis =>
      (totalAllowedMillis - playedMillis).clamp(0, totalAllowedMillis);
  int get remainingMinutes => (remainingMillis / 60000).ceil();

  bool get hasTime => remainingMillis > 0;
  bool get hasHearts => hearts > 0;
  bool get canPlay => hasTime && hasHearts;

  /// 0..1 arası doluluk — enerji çubuğu için.
  double get energyRatio =>
      totalAllowedMillis == 0 ? 0 : remainingMillis / totalAllowedMillis;

  EnergyState copyWith({
    int? hearts,
    int? playedMillis,
    int? bonusMillis,
    String? dayKey,
    int? baseMillis,
  }) {
    return EnergyState(
      hearts: hearts ?? this.hearts,
      playedMillis: playedMillis ?? this.playedMillis,
      bonusMillis: bonusMillis ?? this.bonusMillis,
      dayKey: dayKey ?? this.dayKey,
      baseMillis: baseMillis ?? this.baseMillis,
    );
  }
}

class EnergyController extends StateNotifier<EnergyState> {
  EnergyController() : super(EnergyState(dayKey: _todayKey())) {
    _load();
  }

  static const _kHearts = 'energy_hearts';
  static const _kPlayed = 'energy_played';
  static const _kBonus = 'energy_bonus';
  static const _kDay = 'energy_day';
  static const _kParentDailyMin = 'parent_daily_minutes';

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static int _baseMillisFromPrefs(SharedPreferences prefs) {
    final minutes = prefs.getInt(_kParentDailyMin) ?? 60;
    return minutes.clamp(15, 120) * 60 * 1000;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final base = _baseMillisFromPrefs(prefs);
      final savedDay = prefs.getString(_kDay) ?? '';
      if (savedDay == _todayKey()) {
        state = EnergyState(
          hearts: prefs.getInt(_kHearts) ?? EnergyState.maxHearts,
          playedMillis: prefs.getInt(_kPlayed) ?? 0,
          bonusMillis: prefs.getInt(_kBonus) ?? 0,
          dayKey: savedDay,
          baseMillis: base,
        );
      } else {
        state = EnergyState(dayKey: _todayKey(), baseMillis: base);
        _persist();
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kHearts, state.hearts);
      await prefs.setInt(_kPlayed, state.playedMillis);
      await prefs.setInt(_kBonus, state.bonusMillis);
      await prefs.setString(_kDay, state.dayKey);
    } catch (_) {}
  }

  /// Gün değiştiyse durumu tazeler (uygulama açık kalmış olabilir).
  void _rolloverIfNeeded() {
    if (state.dayKey != _todayKey()) {
      state = EnergyState(
        dayKey: _todayKey(),
        baseMillis: state.baseMillis,
      );
      _persist();
    }
  }

  /// Ebeveyn paneli günlük süreyi değiştirdiğinde.
  void applyParentDailyMinutes(int minutes) {
    final base = minutes.clamp(15, 120) * 60 * 1000;
    state = state.copyWith(baseMillis: base);
  }

  /// Oyun oturumu süresini işle.
  void addPlayTime(Duration elapsed) {
    _rolloverIfNeeded();
    if (elapsed.inMilliseconds <= 0) return;
    state = state.copyWith(
      playedMillis: state.playedMillis + elapsed.inMilliseconds,
    );
    _persist();
  }

  /// Oyun kaybedildi — 1 can gider.
  void loseHeart() {
    _rolloverIfNeeded();
    if (state.hearts <= 0) return;
    state = state.copyWith(hearts: state.hearts - 1);
    _persist();
  }

  /// Ders tamamlandı — +1 can ve +10 dk bonus süre.
  void addLessonReward() {
    _rolloverIfNeeded();
    state = state.copyWith(
      hearts: (state.hearts + 1).clamp(0, EnergyState.maxHearts),
      bonusMillis: (state.bonusMillis + EnergyState.lessonBonusMillis)
          .clamp(0, EnergyState.maxBonusMillis),
    );
    _persist();
  }
}

final energyProvider = StateNotifierProvider<EnergyController, EnergyState>(
  (ref) => EnergyController(),
);
