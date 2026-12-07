import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Rotating short-term mission types that motivate "one more run!" progression.
enum ContractKind {
  collectShardsInRun,
  matchPhaseGates,
  pullCloseCalls,
  reachRunScore,
  smashInOverdrive,
}

class OrbitalContract {
  const OrbitalContract({
    required this.index,
    required this.kind,
    required this.target,
    required this.rewardShards,
    required this.title,
  });

  final int index;
  final ContractKind kind;
  final int target;
  final int rewardShards;
  final String title;

  static OrbitalContract forIndex(int index) {
    final int tier = index ~/ 5;
    switch (index % 5) {
      case 0:
        final int target = 18 + tier * 7;
        return OrbitalContract(
          index: index,
          kind: ContractKind.collectShardsInRun,
          target: target,
          rewardShards: 60 + tier * 20,
          title: 'COLLECT $target SHARDS IN ONE RUN',
        );
      case 1:
        final int target = 3 + tier * 2;
        return OrbitalContract(
          index: index,
          kind: ContractKind.matchPhaseGates,
          target: target,
          rewardShards: 75 + tier * 25,
          title: 'SURGE THROUGH $target PHASE GATES',
        );
      case 2:
        final int target = 2 + tier;
        return OrbitalContract(
          index: index,
          kind: ContractKind.pullCloseCalls,
          target: target,
          rewardShards: 80 + tier * 25,
          title: 'PULL $target CLOSE-CALL DODGES',
        );
      case 3:
        final int target = 1200 + tier * 900;
        return OrbitalContract(
          index: index,
          kind: ContractKind.reachRunScore,
          target: target,
          rewardShards: 90 + tier * 30,
          title: 'REACH $target SCORE IN ONE FLIGHT',
        );
      default:
        final int target = 3 + tier * 2;
        return OrbitalContract(
          index: index,
          kind: ContractKind.smashInOverdrive,
          target: target,
          rewardShards: 100 + tier * 30,
          title: 'SMASH $target HAZARDS IN OVERDRIVE',
        );
    }
  }
}

/// 100% offline local persistence using `SharedPreferencesWithCache`.
///
/// Stores high scores, lifetime shards, pilot contracts/rank, and Starfighter Hangar upgrades.
class LocalStorageService extends ChangeNotifier {
  static const String _keyBestScore = 'best_score';
  static const String _keyLifetimeShards = 'lifetime_shards';
  static const String _keySoundEnabled = 'sound_enabled';
  static const String _keyMusicEnabled = 'music_enabled';
  static const String _keyHapticsEnabled = 'haptics_enabled';
  static const String _keyContractIndex = 'contract_index';
  static const String _keyOverdriveLevel = 'upgrade_overdrive_lv';
  static const String _keyThrusterLevel = 'upgrade_thruster_lv';
  static const String _keyAegisLevel = 'upgrade_aegis_lv';

  static const int maxUpgradeLevel = 5;

  SharedPreferencesWithCache? _prefs;

  int _bestScore = 0;
  int _lifetimeShards = 0;
  bool _soundEnabled = true;
  bool _musicEnabled = true;
  bool _hapticsEnabled = true;

  int _contractIndex = 0;
  int _overdriveLevel = 1;
  int _thrusterLevel = 1;
  int _aegisLevel = 1;

  int get bestScore => _bestScore;
  int get lifetimeShards => _lifetimeShards;
  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  bool get hapticsEnabled => _hapticsEnabled;

  int get contractIndex => _contractIndex;
  int get pilotRank => 1 + (_contractIndex ~/ 2);
  OrbitalContract get activeContract => OrbitalContract.forIndex(_contractIndex);

  String get pilotRankTitle {
    final int r = pilotRank;
    if (r <= 1) return 'RANK 01 · SCRAP RUNNER';
    if (r == 2) return 'RANK 02 · ORBITAL SCOUT';
    if (r == 3) return 'RANK 03 · PHASE STRIKER';
    if (r == 4) return 'RANK 04 · VOID INTERCEPTOR';
    if (r == 5) return 'RANK 05 · STAR VANGUARD';
    return 'RANK ${r.toString().padLeft(2, '0')} · ORBITAL LEGEND';
  }

  int get overdriveLevel => _overdriveLevel;
  int get thrusterLevel => _thrusterLevel;
  int get aegisLevel => _aegisLevel;

  // Derived gameplay bonuses from Starfighter Hangar upgrades
  double get overdriveDurationSeconds => 4.0 + (_overdriveLevel - 1) * 0.65;
  double get scoreMultiplierBonus => 1.0 + (_thrusterLevel - 1) * 0.15;
  bool get startsWithGravityShield => _aegisLevel >= 2;
  double get shieldGraceBonusSeconds => (_aegisLevel - 1) * 0.20;

  int upgradeCost(int currentLevel) {
    if (currentLevel >= maxUpgradeLevel) return 0;
    return 45 * currentLevel; // Lv1->2: 45, Lv2->3: 90, Lv3->4: 135, Lv4->5: 180
  }

  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: <String>{
            _keyBestScore,
            _keyLifetimeShards,
            _keySoundEnabled,
            _keyMusicEnabled,
            _keyHapticsEnabled,
            _keyContractIndex,
            _keyOverdriveLevel,
            _keyThrusterLevel,
            _keyAegisLevel,
          },
        ),
      );
      _bestScore = _prefs?.getInt(_keyBestScore) ?? 0;
      _lifetimeShards = _prefs?.getInt(_keyLifetimeShards) ?? 0;
      _soundEnabled = _prefs?.getBool(_keySoundEnabled) ?? true;
      _musicEnabled = _prefs?.getBool(_keyMusicEnabled) ?? true;
      _hapticsEnabled = _prefs?.getBool(_keyHapticsEnabled) ?? true;
      _contractIndex = _prefs?.getInt(_keyContractIndex) ?? 0;
      _overdriveLevel = (_prefs?.getInt(_keyOverdriveLevel) ?? 1).clamp(1, maxUpgradeLevel);
      _thrusterLevel = (_prefs?.getInt(_keyThrusterLevel) ?? 1).clamp(1, maxUpgradeLevel);
      _aegisLevel = (_prefs?.getInt(_keyAegisLevel) ?? 1).clamp(1, maxUpgradeLevel);
      notifyListeners();
    } catch (_) {
      // Fallback cleanly to in-memory defaults in headless tests.
    }
  }

  Future<bool> recordRunResult({
    required int finalScore,
    required int earnedShards,
  }) async {
    bool isNewBest = false;
    if (finalScore > _bestScore) {
      _bestScore = finalScore;
      isNewBest = true;
      await _prefs?.setInt(_keyBestScore, _bestScore);
    }
    if (earnedShards > 0) {
      _lifetimeShards += earnedShards;
      await _prefs?.setInt(_keyLifetimeShards, _lifetimeShards);
    }
    notifyListeners();
    return isNewBest;
  }

  Future<int> completeActiveContract() async {
    final int reward = activeContract.rewardShards;
    _lifetimeShards += reward;
    _contractIndex++;
    await _prefs?.setInt(_keyLifetimeShards, _lifetimeShards);
    await _prefs?.setInt(_keyContractIndex, _contractIndex);
    notifyListeners();
    return reward;
  }

  Future<bool> purchaseOverdriveUpgrade() async {
    if (_overdriveLevel >= maxUpgradeLevel) return false;
    final int cost = upgradeCost(_overdriveLevel);
    if (_lifetimeShards < cost) return false;
    _lifetimeShards -= cost;
    _overdriveLevel++;
    await _prefs?.setInt(_keyLifetimeShards, _lifetimeShards);
    await _prefs?.setInt(_keyOverdriveLevel, _overdriveLevel);
    notifyListeners();
    return true;
  }

  Future<bool> purchaseThrusterUpgrade() async {
    if (_thrusterLevel >= maxUpgradeLevel) return false;
    final int cost = upgradeCost(_thrusterLevel);
    if (_lifetimeShards < cost) return false;
    _lifetimeShards -= cost;
    _thrusterLevel++;
    await _prefs?.setInt(_keyLifetimeShards, _lifetimeShards);
    await _prefs?.setInt(_keyThrusterLevel, _thrusterLevel);
    notifyListeners();
    return true;
  }

  Future<bool> purchaseAegisUpgrade() async {
    if (_aegisLevel >= maxUpgradeLevel) return false;
    final int cost = upgradeCost(_aegisLevel);
    if (_lifetimeShards < cost) return false;
    _lifetimeShards -= cost;
    _aegisLevel++;
    await _prefs?.setInt(_keyLifetimeShards, _lifetimeShards);
    await _prefs?.setInt(_keyAegisLevel, _aegisLevel);
    notifyListeners();
    return true;
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    notifyListeners();
    await _prefs?.setBool(_keySoundEnabled, value);
  }

  Future<void> setMusicEnabled(bool value) async {
    _musicEnabled = value;
    notifyListeners();
    await _prefs?.setBool(_keyMusicEnabled, value);
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    notifyListeners();
    await _prefs?.setBool(_keyHapticsEnabled, value);
  }
}
