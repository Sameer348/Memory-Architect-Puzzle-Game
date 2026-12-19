import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/levels/level_loader.dart';
import '../models/object_model.dart';
import '../models/player_progress.dart';

/// Progress, rewards, creations and settings, kept only on this device.
class LocalStorageService extends ChangeNotifier {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const _progressKey = 'progress_v1';
  static const _creationsKey = 'creations_v1';
  static const maxCreations = 30;

  SharedPreferences? _prefs;
  PlayerProgress progress = PlayerProgress();
  final List<Creation> creations = [];

  double musicVolume = 0.6;
  double sfxVolume = 0.8;
  bool muted = false;
  bool haptics = true;
  bool reducedMotion = false;

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    musicVolume = (p.getDouble('musicVolume') ?? musicVolume).clamp(0, 1);
    sfxVolume = (p.getDouble('sfxVolume') ?? sfxVolume).clamp(0, 1);
    muted = p.getBool('muted') ?? muted;
    haptics = p.getBool('haptics') ?? haptics;
    reducedMotion = p.getBool('reducedMotion') ?? reducedMotion;
    progress = _read(_progressKey, (j) => PlayerProgress.fromJson(j as Map<String, dynamic>)) ?? PlayerProgress();
    creations
      ..clear()
      ..addAll(_read(_creationsKey, (j) => [for (final c in j as List) Creation.fromJson(c as Map<String, dynamic>)]) ?? const []);
    notifyListeners();
  }

  /// Corrupt saves are kept aside rather than silently lost.
  T? _read<T>(String key, T Function(Object json) parse) {
    final raw = _prefs?.getString(key);
    if (raw == null) return null;
    try {
      return parse(jsonDecode(raw) as Object);
    } catch (e) {
      debugPrint('Save "$key" unreadable, starting fresh: $e');
      _prefs?.setString('${key}_corrupt', raw);
      return null;
    }
  }

  Future<void> _saveProgress() async {
    notifyListeners();
    await _prefs?.setString(_progressKey, jsonEncode(progress.toJson()));
  }

  /// Records a finished campaign level; returns coins earned.
  Future<int> recordLevel(int id, int stars, int percent, int coins) async {
    final hint = progress.recordLevel(id, stars, percent, coins);
    if (hint) progress.hints = (progress.hints + 1).clamp(0, PlayerProgress.maxHints);
    await _saveProgress();
    return coins;
  }

  Future<int> recordDaily(String day, int percent, bool passed) async {
    final coins = progress.recordDaily(day, percent, passed);
    await _saveProgress();
    return coins;
  }

  Future<bool> useHint({bool free = false}) async {
    if (free) return true;
    if (progress.hints <= 0) return false;
    progress.hints--;
    await _saveProgress();
    return true;
  }

  bool isKindUnlocked(ObjKind k) => k.world <= progress.highestWorld(LevelLoader.perWorld) || progress.boughtKinds.contains(k.name);

  Future<bool> buyKind(ObjKind k) async {
    if (isKindUnlocked(k) || progress.coins < k.unlockCost) return false;
    progress.coins -= k.unlockCost;
    progress.boughtKinds.add(k.name);
    await _saveProgress();
    return true;
  }

  Future<void> saveCreation(Creation c) async {
    final i = creations.indexWhere((e) => e.id == c.id);
    if (i >= 0) {
      creations[i] = c;
    } else {
      creations.insert(0, c);
      if (creations.length > maxCreations) creations.removeLast();
    }
    notifyListeners();
    await _prefs?.setString(_creationsKey, jsonEncode([for (final c in creations) c.toJson()]));
  }

  Future<void> deleteCreation(String id) async {
    creations.removeWhere((c) => c.id == id);
    notifyListeners();
    await _prefs?.setString(_creationsKey, jsonEncode([for (final c in creations) c.toJson()]));
  }

  Future<void> saveSettings() async {
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    await p.setDouble('musicVolume', musicVolume);
    await p.setDouble('sfxVolume', sfxVolume);
    await p.setBool('muted', muted);
    await p.setBool('haptics', haptics);
    await p.setBool('reducedMotion', reducedMotion);
  }

  Future<void> resetProgress() async {
    progress = PlayerProgress();
    await _saveProgress();
  }
}
