import 'package:elifba_play/controllers/letter_controller.dart';
import 'package:elifba_play/core/theme/app_colors.dart';
import 'package:elifba_play/data/letter_database.dart';
import 'package:elifba_play/models/letter_category.dart';
import 'package:elifba_play/models/vowel.dart';
import 'package:elifba_play/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LetterController — dinamik Ra', () {
    late LetterController controller;
    late SilentAudioEngine audio;

    setUp(() {
      audio = SilentAudioEngine();
      controller = LetterController(audio, LetterDatabase.ra);
    });

    test('Ra + Esre → ince renk ve ince ses', () async {
      await controller.applyVowel(VowelCatalog.esre, playSound: false);
      final s = controller.state;
      expect(s.displayCategory, LetterCategory.ince);
      expect(s.displayColor, AppColors.incePrimary);
      expect(s.displayAudio, LetterDatabase.ra.audioPathInce);
      expect(s.activeVowel?.type, VowelType.esre);
    });

    test('Ra + Üstün → kalın renk ve kalın ses', () async {
      await controller.applyVowel(VowelCatalog.ustun, playSound: false);
      final s = controller.state;
      expect(s.displayCategory, LetterCategory.kalin);
      expect(s.displayColor, AppColors.kalinPrimary);
      expect(s.displayAudio, LetterDatabase.ra.audioPathKalin);
    });

    test('Ra + Ötre → kalın', () async {
      await controller.applyVowel(VowelCatalog.otre, playSound: false);
      expect(controller.state.displayCategory, LetterCategory.kalin);
      expect(controller.state.displayColor, AppColors.kalinPrimary);
    });

    test('clearVowel nötr moda döner', () async {
      await controller.applyVowel(VowelCatalog.esre, playSound: false);
      controller.clearVowel();
      expect(controller.state.activeVowel, isNull);
      expect(controller.state.displayCategory, LetterCategory.dinamik);
      expect(controller.state.displayColor, AppColors.dinamikPrimary);
    });

    test('ses çalma ducking yolunu çağırır', () async {
      await controller.applyVowel(VowelCatalog.esre, playSound: true);
      expect(audio.playedLetters, isNotEmpty);
      expect(
        audio.playedLetters.last,
        LetterDatabase.ra.audioPathInce,
      );
    });
  });

  group('LetterDatabase', () {
    test('28 harf içerir ve Ra dinamiktir', () {
      expect(LetterDatabase.all.length, 28);
      expect(LetterDatabase.ra.category, LetterCategory.dinamik);
      expect(LetterDatabase.byCategory(LetterCategory.kalin), isNotEmpty);
    });
  });
}
