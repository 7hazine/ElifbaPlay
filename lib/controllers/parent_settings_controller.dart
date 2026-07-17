import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ebeveyn ayarları: PIN, günlük süre tavanı, ses.
@immutable
class ParentSettingsState {
  const ParentSettingsState({
    this.pin = defaultPin,
    this.pinIsDefault = true,
    this.dailyMinutesCap = defaultDailyMinutes,
    this.soundEnabled = true,
    this.loaded = false,
  });

  static const defaultPin = '1234';
  static const defaultDailyMinutes = 60;
  static const minDailyMinutes = 15;
  static const maxDailyMinutes = 120;

  final String pin;
  final bool pinIsDefault;
  final int dailyMinutesCap;
  final bool soundEnabled;
  final bool loaded;

  ParentSettingsState copyWith({
    String? pin,
    bool? pinIsDefault,
    int? dailyMinutesCap,
    bool? soundEnabled,
    bool? loaded,
  }) {
    return ParentSettingsState(
      pin: pin ?? this.pin,
      pinIsDefault: pinIsDefault ?? this.pinIsDefault,
      dailyMinutesCap: dailyMinutesCap ?? this.dailyMinutesCap,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      loaded: loaded ?? this.loaded,
    );
  }
}

class ParentSettingsController extends StateNotifier<ParentSettingsState> {
  ParentSettingsController() : super(const ParentSettingsState()) {
    _load();
  }

  static const _kPin = 'parent_pin';
  static const _kPinChanged = 'parent_pin_changed';
  static const _kDailyMin = 'parent_daily_minutes';
  static const _kSound = 'parent_sound_enabled';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pin = prefs.getString(_kPin) ?? ParentSettingsState.defaultPin;
      final changed = prefs.getBool(_kPinChanged) ?? false;
      final minutes = prefs.getInt(_kDailyMin) ??
          ParentSettingsState.defaultDailyMinutes;
      final sound = prefs.getBool(_kSound) ?? true;
      state = ParentSettingsState(
        pin: pin,
        pinIsDefault: !changed && pin == ParentSettingsState.defaultPin,
        dailyMinutesCap: minutes.clamp(
          ParentSettingsState.minDailyMinutes,
          ParentSettingsState.maxDailyMinutes,
        ),
        soundEnabled: sound,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPin, state.pin);
      await prefs.setBool(_kPinChanged, !state.pinIsDefault);
      await prefs.setInt(_kDailyMin, state.dailyMinutesCap);
      await prefs.setBool(_kSound, state.soundEnabled);
    } catch (_) {}
  }

  bool verifyPin(String input) => input == state.pin;

  Future<void> setPin(String newPin) async {
    if (newPin.length != 4 || int.tryParse(newPin) == null) return;
    state = state.copyWith(pin: newPin, pinIsDefault: false);
    await _persist();
  }

  Future<void> setDailyMinutesCap(int minutes) async {
    final capped = minutes.clamp(
      ParentSettingsState.minDailyMinutes,
      ParentSettingsState.maxDailyMinutes,
    );
    state = state.copyWith(dailyMinutesCap: capped);
    await _persist();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    state = state.copyWith(soundEnabled: enabled);
    await _persist();
  }
}

final parentSettingsProvider =
    StateNotifierProvider<ParentSettingsController, ParentSettingsState>(
  (ref) => ParentSettingsController(),
);
