import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_colors.dart';
import '../data/letter_database.dart';
import '../models/letter.dart';
import '../models/letter_category.dart';
import '../models/vowel.dart';
import '../services/audio_service.dart';

/// Dinamik harf görünüm durumu — özellikle Ra için ince/kalın dönüşümü.
@immutable
class LetterViewState {
  const LetterViewState({
    required this.letter,
    this.activeVowel,
    this.effectiveCategory,
    this.themeColor,
    this.activeAudioPath,
    this.phoneticLabel = '',
  });

  final Letter letter;
  final Vowel? activeVowel;

  /// Hareke uygulandıktan sonra geçerli kategori (Ra dinamik olabilir).
  final LetterCategory? effectiveCategory;
  final Color? themeColor;
  final String? activeAudioPath;
  final String phoneticLabel;

  LetterCategory get displayCategory =>
      effectiveCategory ?? letter.category;

  Color get displayColor => themeColor ?? letter.defaultColor;

  String get displayAudio =>
      activeAudioPath ?? letter.audioPath;

  String get combinedGlyph {
    if (activeVowel == null) return letter.arabic;
    return letter.withVowelGlyph(activeVowel!);
  }

  LetterViewState copyWith({
    Letter? letter,
    Vowel? activeVowel,
    LetterCategory? effectiveCategory,
    Color? themeColor,
    String? activeAudioPath,
    String? phoneticLabel,
    bool clearVowel = false,
  }) {
    return LetterViewState(
      letter: letter ?? this.letter,
      activeVowel: clearVowel ? null : (activeVowel ?? this.activeVowel),
      effectiveCategory: effectiveCategory ?? this.effectiveCategory,
      themeColor: themeColor ?? this.themeColor,
      activeAudioPath: activeAudioPath ?? this.activeAudioPath,
      phoneticLabel: phoneticLabel ?? this.phoneticLabel,
    );
  }
}

/// Ra + hareke kurallarını uygulayan StateNotifier.
class LetterController extends StateNotifier<LetterViewState> {
  LetterController(this._audio, Letter letter)
      : super(
          LetterViewState(
            letter: letter,
            effectiveCategory: letter.category,
            themeColor: letter.defaultColor,
            activeAudioPath: letter.audioPath,
            phoneticLabel: letter.latin,
          ),
        );

  final AudioEngine _audio;

  /// Hareke eklenince Ra dinamik kuralını çalıştırır ve sesi tetikler.
  Future<void> applyVowel(Vowel vowel, {bool playSound = true}) async {
    final letter = state.letter;

    if (letter.isDynamicRa) {
      state = _resolveDynamicRa(letter, vowel);
    } else {
      state = LetterViewState(
        letter: letter,
        activeVowel: vowel,
        effectiveCategory: letter.category,
        themeColor: letter.defaultColor,
        activeAudioPath: letter.audioPath,
        phoneticLabel: '${letter.latin} + ${vowel.nameTr}',
      );
    }

    if (playSound) {
      await _audio.playLetterWithDuck(state.displayAudio);
    }
  }

  LetterViewState _resolveDynamicRa(Letter letter, Vowel vowel) {
    // Esre → ince (mavi)
    if (vowel.forcesInce || vowel.type == VowelType.esre) {
      return LetterViewState(
        letter: letter,
        activeVowel: vowel,
        effectiveCategory: LetterCategory.ince,
        themeColor: AppColors.incePrimary,
        activeAudioPath: letter.audioPathInce ?? letter.audioPath,
        phoneticLabel: 'Ra (ince) + Esre',
      );
    }

    // Üstün veya Ötre → kalın (turuncu)
    if (vowel.forcesKalin ||
        vowel.type == VowelType.ustun ||
        vowel.type == VowelType.otre) {
      return LetterViewState(
        letter: letter,
        activeVowel: vowel,
        effectiveCategory: LetterCategory.kalin,
        themeColor: AppColors.kalinPrimary,
        activeAudioPath: letter.audioPathKalin ?? letter.audioPath,
        phoneticLabel:
            'Ra (kalın) + ${vowel.type == VowelType.ustun ? 'Üstün' : 'Ötre'}',
      );
    }

    // Cezm / Şedde → nötr mor
    return LetterViewState(
      letter: letter,
      activeVowel: vowel,
      effectiveCategory: LetterCategory.dinamik,
      themeColor: AppColors.dinamikPrimary,
      activeAudioPath: letter.audioPath,
      phoneticLabel: 'Ra + ${vowel.nameTr}',
    );
  }

  Future<void> playCurrent() async {
    await _audio.playLetterWithDuck(state.displayAudio);
  }

  void clearVowel() {
    final letter = state.letter;
    state = LetterViewState(
      letter: letter,
      effectiveCategory: letter.category,
      themeColor: letter.defaultColor,
      activeAudioPath: letter.audioPath,
      phoneticLabel: letter.latin,
    );
  }
}

/// Belirli bir harf için controller provider (family).
final letterControllerProvider = StateNotifierProvider.autoDispose
    .family<LetterController, LetterViewState, String>((ref, letterId) {
  final letter = LetterDatabase.byId(letterId) ?? LetterDatabase.all.first;
  final audio = ref.watch(audioServiceProvider);
  return LetterController(audio, letter);
});
