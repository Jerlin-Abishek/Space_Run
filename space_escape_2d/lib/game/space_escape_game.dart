import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../services/audio_service.dart';
import '../services/local_storage_service.dart';
import '../simulation/highway_constants.dart';
import '../simulation/runner_simulation.dart';
import '../simulation/wave_spawner.dart';
import '../theme/orbital_theme.dart';
import 'highway_visuals.dart';
import 'vfx_layer.dart';

enum ActiveOverlayScreen {
  mainMenu,
  playingHud,
  paused,
  gameOver,
  hangar,
  fieldGuide,
  settings,
}

class HudTelemetry {
  const HudTelemetry({
    required this.score,
    required this.comboMultiplier,
    required this.runShards,
    required this.overdriveProgress,
    required this.isOverdriveActive,
    required this.phase,
    required this.hasShield,
    required this.sectorTitle,
    required this.contractTitle,
    required this.contractProgress,
    required this.contractTarget,
    required this.isNewBestOnGameOver,
  });

  final int score;
  final int comboMultiplier;
  final int runShards;
  final double overdriveProgress;
  final bool isOverdriveActive;
  final ShipPhase phase;
  final bool hasShield;
  final String sectorTitle;
  final String contractTitle;
  final int contractProgress;
  final int contractTarget;
  final bool isNewBestOnGameOver;
}

/// Core Flame game engine locked to a `360x800` virtual viewport with 3D PBR
/// pre-rendered sprites, zero-lag HUD throttling, and live Mission Contract tracking.
class SpaceEscapeGame extends FlameGame
    with DragCallbacks, TapCallbacks, KeyboardEvents {
  SpaceEscapeGame({
    required this.storage,
    required this.audio,
  }) : simulation = RunnerSimulation() {
    _highwayWorld = World();
    _fixedCamera = CameraComponent.withFixedResolution(
      world: _highwayWorld,
      width: HighwayConstants.viewportWidth,
      height: HighwayConstants.viewportHeight,
    );
    _fixedCamera.viewfinder.anchor = Anchor.topLeft;
    _fixedCamera.viewfinder.position = Vector2.zero();

    _backdropLayer = OrbitalBackdropLayer(
      simulation: simulation,
      sprites: sprites3d,
    );
    _hazardLayer = HighwayHazardLayer(
      simulation: simulation,
      sprites: sprites3d,
    );
    _playerAlienLayer = PlayerAndLeviathanLayer(
      simulation: simulation,
      sprites: sprites3d,
    );
    _vfxLayer = HighwayVfxLayer();
  }

  final LocalStorageService storage;
  final GameAudioService audio;
  final RunnerSimulation simulation;
  final Orbital3DSprites sprites3d = Orbital3DSprites();

  late final World _highwayWorld;
  late final CameraComponent _fixedCamera;
  late final OrbitalBackdropLayer _backdropLayer;
  late final HighwayHazardLayer _hazardLayer;
  late final PlayerAndLeviathanLayer _playerAlienLayer;
  late final HighwayVfxLayer _vfxLayer;

  final Random _shakeRng = Random(303);
  double _thrusterSpawnAccum = 0.0;
  double _hudSyncAccum = 0.0;
  bool _contractCompleting = false;

  double _dragAccumX = 0.0;
  bool _swipedDuringCurrentDrag = false;

  final ValueNotifier<ActiveOverlayScreen> screenNotifier =
      ValueNotifier<ActiveOverlayScreen>(ActiveOverlayScreen.mainMenu);

  final ValueNotifier<HudTelemetry> hudNotifier = ValueNotifier<HudTelemetry>(
    const HudTelemetry(
      score: 0,
      comboMultiplier: 1,
      runShards: 0,
      overdriveProgress: 0.0,
      isOverdriveActive: false,
      phase: ShipPhase.cyan,
      hasShield: false,
      sectorTitle: 'ORBIT 01 · SCRAPYARD RING',
      contractTitle: 'COLLECT 18 SHARDS IN ONE RUN',
      contractProgress: 0,
      contractTarget: 18,
      isNewBestOnGameOver: false,
    ),
  );

  bool _lastRunWasNewBest = false;

  @override
  Color backgroundColor() => OrbitalColors.deepSpaceNavy;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    await addAll(<Component>[_highwayWorld, _fixedCamera]);

    // Mount all 4 fixed-priority layers immediately (0, 10, 20, 30)
    await _highwayWorld.addAll(<Component>[
      _backdropLayer,
      _hazardLayer,
      _playerAlienLayer,
      _vfxLayer,
    ]);

    // Preload all 13 3D PBR sprites into GPU texture cache up front so gameplay never stutters!
    try {
      sprites3d.planetHorizon = await loadSprite('planet_horizon_3d.png');
      sprites3d.runnerCyan = await loadSprite('runner_ship_cyan.png');
      sprites3d.runnerAmber = await loadSprite('runner_ship_amber.png');
      sprites3d.asteroid1 = await loadSprite('asteroid_3d_1.png');
      sprites3d.asteroid2 = await loadSprite('asteroid_3d_2.png');
      sprites3d.satellite = await loadSprite('satellite_3d.png');
      sprites3d.leviathanHead = await loadSprite('catcher_leviathan_3d.png');
      sprites3d.tentacleNode = await loadSprite('catcher_tentacle_node_3d.png');
      sprites3d.shard = await loadSprite('shard_3d.png');
      sprites3d.shieldOrb = await loadSprite('shield_3d.png');
      sprites3d.warpCell = await loadSprite('warp_cell_3d.png');
      sprites3d.pylonCyan = await loadSprite('gate_pylon_cyan_3d.png');
      sprites3d.pylonAmber = await loadSprite('gate_pylon_amber_3d.png');
    } catch (_) {
      // Headless widget tests run cleanly using fallback geometry.
    }
  }

  void startRun() {
    audio.notifyUserInteraction();
    _lastRunWasNewBest = false;
    _contractCompleting = false;
    _vfxLayer.clearAll();

    // Apply Starfighter Hangar upgrades directly to the run!
    simulation.startNewRun(
      overdriveDuration: storage.overdriveDurationSeconds,
      scoreBonusMultiplier: storage.scoreMultiplierBonus,
      startWithShield: storage.startsWithGravityShield,
      shieldGraceBonus: storage.shieldGraceBonusSeconds,
      bestScoreTarget: storage.bestScore,
    );

    screenNotifier.value = ActiveOverlayScreen.playingHud;
    _pushHudSnapshot(force: true);
    _vfxLayer.spawnCallout(
      x: 180.0,
      y: 340.0,
      text: simulation.sectorTitle,
      color: OrbitalColors.electricCyan,
      duration: 1.2,
    );
  }

  void pauseRun() {
    if (!simulation.isRunning || simulation.isGameOver) return;
    simulation.isPaused = true;
    screenNotifier.value = ActiveOverlayScreen.paused;
  }

  void resumeRun() {
    if (!simulation.isRunning || simulation.isGameOver) return;
    simulation.isPaused = false;
    screenNotifier.value = ActiveOverlayScreen.playingHud;
  }

  void returnToMainMenu() {
    simulation.isRunning = false;
    simulation.isPaused = false;
    simulation.isGameOver = false;
    _vfxLayer.clearAll();
    screenNotifier.value = ActiveOverlayScreen.mainMenu;
  }

  void openHangar() {
    screenNotifier.value = ActiveOverlayScreen.hangar;
  }

  void openFieldGuide() {
    screenNotifier.value = ActiveOverlayScreen.fieldGuide;
  }

  void openSettings() {
    screenNotifier.value = ActiveOverlayScreen.settings;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final double clampedDt = dt.clamp(0.0, 0.04);

    if (!simulation.isPaused) {
      _thrusterSpawnAccum += clampedDt;
      final double interval = simulation.isOverdriveActive ? 0.028 : 0.052;
      if (_thrusterSpawnAccum >= interval) {
        _thrusterSpawnAccum = 0.0;
        final bool attractMode =
            !simulation.isRunning && !simulation.isGameOver;
        final double sx = attractMode ? 180.0 : simulation.playerX;
        final double sy = attractMode ? 415.0 : HighwayConstants.playerY;
        final Color trailColor = simulation.phase == ShipPhase.cyan
            ? OrbitalColors.electricCyan
            : OrbitalColors.warmAmberGold;
        _vfxLayer.spawnThrusterPair(
          shipX: sx,
          shipY: sy,
          color: trailColor,
          overdrive: simulation.isOverdriveActive,
        );
      }
    }

    simulation.update(clampedDt);

    if (simulation.pendingEvents.isNotEmpty) {
      for (int i = 0; i < simulation.pendingEvents.length; i++) {
        _handleSimEvent(simulation.pendingEvents[i]);
      }
      simulation.pendingEvents.clear();
      _checkLiveContractCompletion();
      _pushHudSnapshot(force: true);
    }

    if (simulation.shakeTimer > 0.0) {
      final double intensity =
          (simulation.shakeTimer / HighwayConstants.cameraShakeDuration) * 7.5;
      final double ox = (_shakeRng.nextDouble() * 2.0 - 1.0) * intensity;
      final double oy = (_shakeRng.nextDouble() * 2.0 - 1.0) * intensity;
      _fixedCamera.viewfinder.position.setValues(ox, oy);
    } else if (_fixedCamera.viewfinder.position.x != 0.0 ||
        _fixedCamera.viewfinder.position.y != 0.0) {
      _fixedCamera.viewfinder.position.setZero();
    }

    // Throttle HUD overlay rebuilds to ~10 Hz (every 100ms) so Chrome composite stays butter-smooth!
    _hudSyncAccum += clampedDt;
    if (_hudSyncAccum >= 0.10 && simulation.isRunning && !simulation.isPaused) {
      _hudSyncAccum = 0.0;
      _checkLiveContractCompletion();
      _pushHudSnapshot(force: false);
    }
  }

  int _currentContractProgress(OrbitalContract contract) {
    switch (contract.kind) {
      case ContractKind.collectShardsInRun:
        return simulation.runShards;
      case ContractKind.matchPhaseGates:
        return simulation.runGatesMatched;
      case ContractKind.pullCloseCalls:
        return simulation.runCloseCalls;
      case ContractKind.reachRunScore:
        return simulation.score;
      case ContractKind.smashInOverdrive:
        return simulation.runOverdriveSmashes;
    }
  }

  void _checkLiveContractCompletion() {
    if (!simulation.isRunning || _contractCompleting) return;
    final OrbitalContract contract = storage.activeContract;
    final int progress = _currentContractProgress(contract);
    if (progress >= contract.target) {
      _contractCompleting = true;
      storage.completeActiveContract().then((int reward) {
        _contractCompleting = false;
        audio.playShieldUp();
        _vfxLayer.spawnShockwave(
          x: simulation.playerX,
          y: HighwayConstants.playerY,
          color: OrbitalColors.warmAmberGold,
          maxRadius: 96.0,
          duration: 0.36,
        );
        _vfxLayer.spawnCallout(
          x: 180.0,
          y: 300.0,
          text: 'CONTRACT DONE! +$reward SHARDS',
          color: OrbitalColors.warmAmberGold,
          duration: 1.45,
        );
        _pushHudSnapshot(force: true);
      });
    }
  }

  void _handleSimEvent(SimEvent event) {
    switch (event.type) {
      case SimEventType.laneSwitched:
        audio.playLaneSwipe();
        break;

      case SimEventType.phaseShifted:
        audio.playPhaseShift();
        final Color ringColor = simulation.phase == ShipPhase.cyan
            ? OrbitalColors.electricCyan
            : OrbitalColors.warmAmberGold;
        _vfxLayer.spawnShockwave(
          x: event.x,
          y: event.y,
          color: ringColor,
          maxRadius: 46.0,
          duration: 0.20,
        );
        break;

      case SimEventType.shardCollected:
        audio.playShardPickup();
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.warmAmberGold,
          count: 6,
          speed: 110.0,
        );
        break;

      case SimEventType.gateMatched:
        audio.playGateMatch();
        final Color c = simulation.phase == ShipPhase.cyan
            ? OrbitalColors.electricCyan
            : OrbitalColors.warmAmberGold;
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: c,
          count: 10,
          speed: 155.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 24.0,
            text: event.label!,
            color: c,
          );
        }
        break;

      case SimEventType.closeCall:
        audio.playCloseCall();
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.electricCyan,
          count: 7,
          speed: 125.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 18.0,
            text: event.label!,
            color: OrbitalColors.electricCyan,
          );
        }
        break;

      case SimEventType.shieldAcquired:
        audio.playShieldUp();
        _vfxLayer.spawnShockwave(
          x: simulation.playerX,
          y: HighwayConstants.playerY,
          color: OrbitalColors.electricCyan,
          maxRadius: 60.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 24.0,
            text: event.label!,
            color: OrbitalColors.electricCyan,
          );
        }
        break;

      case SimEventType.shieldAbsorbedHit:
        audio.playShieldUp();
        _vfxLayer.spawnShockwave(
          x: event.x,
          y: event.y,
          color: OrbitalColors.electricCyan,
          maxRadius: 78.0,
          duration: 0.32,
        );
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.electricCyan,
          count: 10,
          speed: 175.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 32.0,
            text: event.label!,
            color: OrbitalColors.crispStarlight,
          );
        }
        break;

      case SimEventType.warpCellCollected:
        audio.playWarpEngage();
        _vfxLayer.spawnShockwave(
          x: simulation.playerX,
          y: HighwayConstants.playerY,
          color: OrbitalColors.warmAmberGold,
          maxRadius: 72.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 24.0,
            text: event.label!,
            color: OrbitalColors.warmAmberGold,
          );
        }
        break;

      case SimEventType.overdriveActivated:
        audio.playWarpEngage();
        _vfxLayer.spawnShockwave(
          x: event.x,
          y: event.y,
          color: OrbitalColors.electricCyan,
          maxRadius: 110.0,
          duration: 0.38,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: 180.0,
            y: 350.0,
            text: event.label!,
            color: OrbitalColors.warmAmberGold,
            duration: 1.15,
          );
        }
        break;

      case SimEventType.overdriveSmashedHazard:
        audio.playGateMatch();
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.warmAmberGold,
          count: 9,
          speed: 185.0,
          particleSize: 5.0,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: event.x,
            y: event.y - 16.0,
            text: event.label!,
            color: OrbitalColors.warmAmberGold,
          );
        }
        break;

      case SimEventType.hullDamaged:
        audio.playHullHit();
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.signalCrimson,
          count: 10,
          speed: 165.0,
          particleSize: 4.8,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: 180.0,
            y: 475.0,
            text: event.label!,
            color: OrbitalColors.signalCrimson,
            duration: 1.0,
          );
        }
        break;

      case SimEventType.sectorAdvanced:
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: 180.0,
            y: 325.0,
            text: event.label!,
            color: OrbitalColors.electricCyan,
            duration: 1.4,
          );
        }
        break;

      case SimEventType.personalBestBeaten:
        audio.playShieldUp();
        _vfxLayer.spawnShockwave(
          x: event.x,
          y: event.y,
          color: OrbitalColors.warmAmberGold,
          maxRadius: 100.0,
          duration: 0.4,
        );
        if (event.label != null) {
          _vfxLayer.spawnCallout(
            x: 180.0,
            y: 310.0,
            text: event.label!,
            color: OrbitalColors.warmAmberGold,
            duration: 1.4,
          );
        }
        break;

      case SimEventType.caughtGameOver:
        audio.playGameOver();
        _vfxLayer.spawnBurst(
          x: event.x,
          y: event.y,
          color: OrbitalColors.signalCrimson,
          count: 14,
          speed: 195.0,
          particleSize: 5.4,
        );
        _onGameOverTriggered();
        break;
    }
  }

  Future<void> _onGameOverTriggered() async {
    final bool isNewBest = await storage.recordRunResult(
      finalScore: simulation.score,
      earnedShards: simulation.runShards,
    );
    _lastRunWasNewBest = isNewBest;
    _pushHudSnapshot(force: true);
    screenNotifier.value = ActiveOverlayScreen.gameOver;
  }

  void _pushHudSnapshot({required bool force}) {
    final OrbitalContract contract = storage.activeContract;
    final int progress =
        _currentContractProgress(contract).clamp(0, contract.target);
    final HudTelemetry prev = hudNotifier.value;
    final int newScore = simulation.score;

    if (!force &&
        (newScore - prev.score).abs() < 3 &&
        prev.comboMultiplier == simulation.comboMultiplier &&
        prev.runShards == simulation.runShards &&
        prev.phase == simulation.phase &&
        prev.isOverdriveActive == simulation.isOverdriveActive) {
      return;
    }

    hudNotifier.value = HudTelemetry(
      score: newScore,
      comboMultiplier: simulation.comboMultiplier,
      runShards: simulation.runShards,
      overdriveProgress: simulation.overdriveProgress,
      isOverdriveActive: simulation.isOverdriveActive,
      phase: simulation.phase,
      hasShield: simulation.hasGravityShield,
      sectorTitle: simulation.sectorTitle,
      contractTitle: contract.title,
      contractProgress: progress,
      contractTarget: contract.target,
      isNewBestOnGameOver: _lastRunWasNewBest,
    );
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    audio.notifyUserInteraction();
    _dragAccumX = 0.0;
    _swipedDuringCurrentDrag = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (screenNotifier.value != ActiveOverlayScreen.playingHud) return;

    final double scaleToLogical =
        size.x > 0 ? (HighwayConstants.viewportWidth / size.x) : 1.0;
    _dragAccumX += event.localDelta.x * scaleToLogical;

    if (_dragAccumX.abs() >= HighwayConstants.swipeThresholdUnits) {
      final int dir = _dragAccumX > 0 ? 1 : -1;
      simulation.switchLane(dir);
      _dragAccumX = 0.0;
      _swipedDuringCurrentDrag = true;
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    audio.notifyUserInteraction();
    if (screenNotifier.value != ActiveOverlayScreen.playingHud) return;
    if (_swipedDuringCurrentDrag) {
      _swipedDuringCurrentDrag = false;
      return;
    }
    simulation.togglePhase();
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    audio.notifyUserInteraction();

    final LogicalKeyboardKey key = event.logicalKey;
    if (screenNotifier.value == ActiveOverlayScreen.playingHud) {
      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.keyA) {
        simulation.switchLane(-1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight ||
          key == LogicalKeyboardKey.keyD) {
        simulation.switchLane(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.arrowUp ||
          key == LogicalKeyboardKey.keyW) {
        simulation.togglePhase();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
        pauseRun();
        return KeyEventResult.handled;
      }
    } else if (screenNotifier.value == ActiveOverlayScreen.paused) {
      if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
        resumeRun();
        return KeyEventResult.handled;
      }
    } else if (screenNotifier.value == ActiveOverlayScreen.mainMenu ||
        screenNotifier.value == ActiveOverlayScreen.gameOver) {
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
        startRun();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
