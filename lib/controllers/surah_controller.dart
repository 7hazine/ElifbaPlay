import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/surah_database.dart';

/// Sure modülü ilerlemesi.
@immutable
class SurahState {
  const SurahState({
    this.nodeProgress = const {},
    this.starsBySurah = const {},
    this.starsByNode = const {},
  });

  final Map<String, int> nodeProgress;
  final Map<String, int> starsBySurah;

  /// Anahtar: "surahId:nodeIndex" → en iyi yıldız.
  final Map<String, int> starsByNode;

  int unlockedNodeOf(String surahId) => nodeProgress[surahId] ?? 0;
  int starsOf(String surahId) => starsBySurah[surahId] ?? 0;
  int nodeStarsOf(String nodeKey) => starsByNode[nodeKey] ?? 0;
  bool isCompleted(String surahId) => starsOf(surahId) > 0;

  int get completedCount => starsBySurah.length;

  bool isSurahUnlocked(int surahIndex) {
    if (surahIndex <= 0) return true;
    if (surahIndex >= SurahDatabase.all.length) return false;
    return isCompleted(SurahDatabase.all[surahIndex - 1].id);
  }

  SurahState copyWith({
    Map<String, int>? nodeProgress,
    Map<String, int>? starsBySurah,
    Map<String, int>? starsByNode,
  }) {
    return SurahState(
      nodeProgress: nodeProgress ?? this.nodeProgress,
      starsBySurah: starsBySurah ?? this.starsBySurah,
      starsByNode: starsByNode ?? this.starsByNode,
    );
  }
}

class SurahController extends StateNotifier<SurahState> {
  SurahController() : super(const SurahState()) {
    _load();
  }

  static const _kNodes = 'surah_node_progress';
  static const _kStars = 'surah_stars_map';
  static const _kNodeStars = 'surah_node_stars_map';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nodesRaw = prefs.getString(_kNodes);
      final starsRaw = prefs.getString(_kStars);
      final nodeStarsRaw = prefs.getString(_kNodeStars);
      state = SurahState(
        nodeProgress: nodesRaw == null
            ? {}
            : Map<String, int>.from(jsonDecode(nodesRaw) as Map),
        starsBySurah: starsRaw == null
            ? {}
            : Map<String, int>.from(jsonDecode(starsRaw) as Map),
        starsByNode: nodeStarsRaw == null
            ? {}
            : Map<String, int>.from(jsonDecode(nodeStarsRaw) as Map),
      );
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kNodes, jsonEncode(state.nodeProgress));
      await prefs.setString(_kStars, jsonEncode(state.starsBySurah));
      await prefs.setString(_kNodeStars, jsonEncode(state.starsByNode));
    } catch (_) {}
  }

  void completeNode(String surahId, int nodeIndex, int stars) {
    final surah = SurahDatabase.byId(surahId);
    if (surah == null) return;

    final nodes = Map<String, int>.from(state.nodeProgress);
    final next = nodeIndex + 1;
    if (next > (nodes[surahId] ?? 0)) {
      nodes[surahId] = next;
    }

    final starsMap = Map<String, int>.from(state.starsBySurah);
    final nodeStars = Map<String, int>.from(state.starsByNode);
    final nodeKey = '$surahId:$nodeIndex';
    if (stars > (nodeStars[nodeKey] ?? 0)) {
      nodeStars[nodeKey] = stars;
    }

    final isFinalNode = nodeIndex >= surah.ayahCount;
    if (isFinalNode && stars > (starsMap[surahId] ?? 0)) {
      starsMap[surahId] = stars;
    }

    state = state.copyWith(
      nodeProgress: nodes,
      starsBySurah: starsMap,
      starsByNode: nodeStars,
    );
    _persist();
  }
}

final surahProvider = StateNotifierProvider<SurahController, SurahState>(
  (ref) => SurahController(),
);
