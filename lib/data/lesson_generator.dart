import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme/game_palette.dart';
import '../models/lesson.dart';
import '../models/letter.dart';
import '../models/vowel.dart';
import 'letter_database.dart';

/// Duolingo tarzı ders yolu üretimi — deterministik (seed = ders index'i),
/// böylece her ders her açılışta aynı kalır.
abstract final class LessonGenerator {
  static const lessonsPerUnit = 4;

  /// 28 harf → 5'erli 6 ünite (son ünite 3 harf).
  static List<LearnUnit> get units {
    final chunks = _letterChunks;
    const colors = [
      GamePalette.accentCyan,
      GamePalette.accentOrange,
      GamePalette.accentLime,
      GamePalette.accentPink,
      GamePalette.accentPurple,
      GamePalette.accentGold,
    ];
    return List.generate(chunks.length, (i) {
      final letters = chunks[i];
      final names = letters.map((l) => l.latin).join(' · ');
      return LearnUnit(
        index: i,
        title: 'Ünite ${i + 1}',
        subtitle: names,
        color: colors[i % colors.length],
      );
    });
  }

  static List<List<Letter>> get _letterChunks {
    final all = LetterDatabase.all;
    final chunks = <List<Letter>>[];
    for (var i = 0; i < all.length; i += 5) {
      chunks.add(all.sublist(i, min(i + 5, all.length)));
    }
    return chunks;
  }

  /// Tüm ders düğümleri — ünite başına 4 ders + her 3–4 derste Tekrar Zamanı.
  static List<Lesson> get lessons {
    final chunks = _letterChunks;
    final result = <Lesson>[];
    var index = 0;
    for (var u = 0; u < chunks.length; u++) {
      const titles = ['Tanışma', 'Dinle & Bul', 'Eşleştir', 'Büyük Tekrar'];
      const icons = [
        Icons.emoji_people_rounded,
        Icons.hearing_rounded,
        Icons.extension_rounded,
        Icons.workspace_premium_rounded,
      ];
      for (var l = 0; l < lessonsPerUnit; l++) {
        final letters = <Letter>[...chunks[u]];
        if (l == lessonsPerUnit - 1 && u > 0) {
          letters.addAll(chunks[u - 1].take(3));
        }
        result.add(Lesson(
          index: index++,
          unitIndex: u,
          title: titles[l],
          icon: icons[l],
          letters: letters,
        ));
        // Her 3–4 derste bir "Tekrar Zamanı" düğümü.
        if ((index) % 4 == 0) {
          final reviewLetters = <Letter>{...chunks[u]};
          if (u > 0) reviewLetters.addAll(chunks[u - 1]);
          result.add(Lesson(
            index: index++,
            unitIndex: u,
            title: 'Tekrar Zamanı',
            icon: Icons.replay_circle_filled_rounded,
            letters: reviewLetters.toList(),
          ));
        }
      }
    }
    return result;
  }

  /// Ders için egzersiz listesi üret.
  static List<Exercise> buildExercises(Lesson lesson) {
    final rng = Random(lesson.index * 7919 + 13);
    final pool = lesson.letters;
    final all = LetterDatabase.all;
    final exercises = <Exercise>[];

    final positionInUnit = lesson.index % lessonsPerUnit;
    final isReviewLesson = lesson.title == 'Tekrar Zamanı';

    Letter pick() => pool[rng.nextInt(pool.length)];

    List<Letter> distractors(Letter correct, int count) {
      final set = <Letter>{};
      while (set.length < count) {
        final l = all[rng.nextInt(all.length)];
        if (l.id != correct.id) set.add(l);
      }
      return set.toList();
    }

    Exercise makeAudioToLetter() {
      final target = pick();
      final opts = [target, ...distractors(target, 3)]..shuffle(rng);
      return Exercise(
        kind: ExerciseKind.audioToLetter,
        prompt: 'Sesi dinle, harfi bul',
        letter: target,
        options: opts.map((l) => l.arabic).toList(),
        correctIndex: opts.indexWhere((l) => l.id == target.id),
      );
    }

    Exercise makeLetterToName() {
      final target = pick();
      final opts = [target, ...distractors(target, 3)]..shuffle(rng);
      return Exercise(
        kind: ExerciseKind.letterToName,
        prompt: 'Bu harfin adı ne?',
        letter: target,
        options: opts.map((l) => l.latin).toList(),
        correctIndex: opts.indexWhere((l) => l.id == target.id),
      );
    }

    Exercise makeNameToLetter() {
      final target = pick();
      final opts = [target, ...distractors(target, 3)]..shuffle(rng);
      return Exercise(
        kind: ExerciseKind.nameToLetter,
        prompt: '"${target.latin}" harfini seç',
        letter: target,
        options: opts.map((l) => l.arabic).toList(),
        correctIndex: opts.indexWhere((l) => l.id == target.id),
      );
    }

    Exercise makeSyllable() {
      final target = pick();
      final vowel = VowelCatalog
          .basketVowels[rng.nextInt(VowelCatalog.basketVowels.length)];
      final correct = target.withVowelGlyph(vowel);
      final optSet = <String>{correct};
      while (optSet.length < 3) {
        final l = all[rng.nextInt(all.length)];
        final v = VowelCatalog
            .basketVowels[rng.nextInt(VowelCatalog.basketVowels.length)];
        optSet.add(l.withVowelGlyph(v));
      }
      final opts = optSet.toList()..shuffle(rng);
      return Exercise(
        kind: ExerciseKind.syllablePick,
        prompt: '${target.latin} + ${vowel.nameTr} hecesini seç',
        letter: target,
        vowel: vowel,
        options: opts,
        correctIndex: opts.indexOf(correct),
      );
    }

    Exercise makeRaRule() {
      final vowel = VowelCatalog
          .basketVowels[rng.nextInt(VowelCatalog.basketVowels.length)];
      final isInce = vowel.type == VowelType.esre;
      return Exercise(
        kind: ExerciseKind.raRule,
        prompt: 'Ra + ${vowel.nameTr} nasıl okunur?',
        letter: LetterDatabase.ra,
        vowel: vowel,
        options: const ['İnce (mavi)', 'Kalın (turuncu)'],
        correctIndex: isInce ? 0 : 1,
      );
    }

    Exercise makeMatch() {
      final chosen = <Letter>{};
      while (chosen.length < 3) {
        chosen.add(pick());
      }
      final list = chosen.toList();
      return Exercise(
        kind: ExerciseKind.matchPairs,
        prompt: 'Çiftleri eşleştir',
        pairs: list.map((l) => (l.arabic, l.latin)).toList(),
      );
    }

    if (isReviewLesson) {
      exercises
        ..add(makeAudioToLetter())
        ..add(makeLetterToName())
        ..add(makeSyllable())
        ..add(makeNameToLetter())
        ..add(makeMatch())
        ..add(makeRaRule())
        ..add(makeAudioToLetter());
      return exercises;
    }

    switch (positionInUnit) {
      case 0: // Tanışma — isim öğrenme ağırlıklı
        exercises
          ..add(makeLetterToName())
          ..add(makeNameToLetter())
          ..add(makeAudioToLetter())
          ..add(makeLetterToName())
          ..add(makeNameToLetter())
          ..add(makeMatch());
      case 1: // Dinle & Bul — işitsel ağırlıklı
        exercises
          ..add(makeAudioToLetter())
          ..add(makeAudioToLetter())
          ..add(makeNameToLetter())
          ..add(makeAudioToLetter())
          ..add(makeSyllable())
          ..add(makeAudioToLetter());
      case 2: // Eşleştir — eşleştirme + hece
        exercises
          ..add(makeMatch())
          ..add(makeSyllable())
          ..add(makeMatch())
          ..add(makeSyllable())
          ..add(makeLetterToName());
      default: // Büyük Tekrar — karışık + Ra kuralı
        exercises
          ..add(makeAudioToLetter())
          ..add(makeLetterToName())
          ..add(makeSyllable())
          ..add(makeRaRule())
          ..add(makeMatch())
          ..add(makeNameToLetter())
          ..add(makeRaRule());
    }

    // Havuzda Ra varsa ekstra Ra kuralı sorusu.
    if (pool.any((l) => l.isDynamicRa) && positionInUnit != 3) {
      exercises.add(makeRaRule());
    }

    return exercises;
  }
}
