import 'dart:math';

import 'highway_constants.dart';
import 'wave_spawner.dart';

enum SimEventType {
  laneSwitched,
  phaseShifted,
  shardCollected,
  gateMatched,
  closeCall,
  shieldAcquired,
  shieldAbsorbedHit,
  warpCellCollected,
  overdriveActivated,
  overdriveSmashedHazard,
  hullDamaged,
  sectorAdvanced,
  personalBestBeaten,
  caughtGameOver,
}

class SimEvent {
  const SimEvent({
    required this.type,
    this.x = 180.0,
    this.y = HighwayConstants.playerY,
    this.points = 0,
    this.label,
  });

  final SimEventType type;
  final double x;
  final double y;
  final int points;
  final String? label;
}

class ActiveHighwayEntity {
  int id = 0;
  bool active = false;
  int lane = 1;
  double x = 180.0;
  double y = -72.0;
  double rotation = 0.0;
  double rotationSpeed = 0.0;
  SpawnEntityKind kind = SpawnEntityKind.asteroid;
  bool resolved = false;
  bool closeCallAwarded = false;

  bool get isSolidHazard =>
      kind == SpawnEntityKind.asteroid || kind == SpawnEntityKind.satellite;

  bool get isLaserGate =>
      kind == SpawnEntityKind.laserGateCyan ||
      kind == SpawnEntityKind.laserGateAmber;

  void reset({
    required int newId,
    required int newLane,
    required double newY,
    required SpawnEntityKind newKind,
    required double rotSpeed,
  }) {
    id = newId;
    active = true;
    lane = newLane;
    x = HighwayConstants.laneCenters[newLane];
    y = newY;
    rotation = 0.0;
    rotationSpeed = rotSpeed;
    kind = newKind;
    resolved = false;
    closeCallAwarded = false;
  }
}

/// Pure-Dart core simulation for Space Escape 2D with balanced time-based speed
/// curve, Hangar upgrade modifiers, and live Mission Contract stat counters.
class RunnerSimulation {
  RunnerSimulation({Random? random})
      : _rng = random ?? Random(),
        spawner = FairWaveSpawner(random: random),
        entities = List<ActiveHighwayEntity>.generate(
          maxPooledEntities,
          (_) => ActiveHighwayEntity(),
          growable: false,
        );

  static const int maxPooledEntities = 64;

  final Random _rng;
  final FairWaveSpawner spawner;
  final List<ActiveHighwayEntity> entities;
  final List<SimEvent> pendingEvents = <SimEvent>[];

  bool isRunning = false;
  bool isPaused = false;
  bool isGameOver = false;

  // Starfighter Hangar Upgrade Modifiers configured at start of run
  double configuredOverdriveDuration = HighwayConstants.overdriveDuration;
  double configuredScoreMultiplier = 1.0;
  double configuredShieldGraceBonus = 0.0;
  int previousBestScoreTarget = 0;
  bool passedPersonalBestThisRun = false;

  // Player state
  int currentLane = 1;
  int previousLane = 1;
  double playerX = HighwayConstants.laneCenters[1];
  double bankAngle = 0.0;
  ShipPhase phase = ShipPhase.cyan;
  bool hasGravityShield = false;

  // Single-lane trailing 3D Chomper Bot state (follows directly behind player's back!)
  double catcherX = HighwayConstants.laneCenters[1];
  double catcherBank = 0.0;
  double catcherWobbleTimer = 0.0;

  // Score, shards, combo, mission stats & overdrive
  double elapsedRunSeconds = 0.0;
  double _distanceScoreAccum = 0.0;
  int bonusScore = 0;
  int runShards = 0;
  int runGatesMatched = 0;
  int runCloseCalls = 0;
  int runOverdriveSmashes = 0;
  int shardStreak = 0;
  int comboMultiplier = 1;
  int overdriveCharge = 0;
  double overdriveTimer = 0.0;
  double phaseSurgeTimer = 0.0;

  // Dynamic Alien Proximity Tension ("The Gravity Chase")
  double chaseDistance = HighwayConstants.maxChaseDistance;

  // Speed & Sector progression
  double baseScrollSpeed = HighwayConstants.minScrollSpeed;
  int currentSector = 1;
  double _distanceUntilNextWave = 60.0;
  int _nextEntityId = 1;

  // Tactile feedback timers
  double hitstopTimer = 0.0;
  double hitFlashTimer = 0.0;
  double shakeTimer = 0.0;
  double graceTimer = 0.0;

  int get score =>
      ((_distanceScoreAccum + bonusScore) * configuredScoreMultiplier).floor();

  bool get isOverdriveActive => overdriveTimer > 0.0;

  double get overdriveProgress => isOverdriveActive
      ? (overdriveTimer / configuredOverdriveDuration).clamp(0.0, 1.0)
      : (overdriveCharge / HighwayConstants.shardsForOverdrive).clamp(0.0, 1.0);

  double get effectiveScrollSpeed {
    double speed = baseScrollSpeed;
    if (isOverdriveActive) {
      speed += HighwayConstants.overdriveBonusSpeed;
    } else if (phaseSurgeTimer > 0.0) {
      speed += 48.0;
    }
    return speed;
  }

  String get sectorTitle {
    switch (currentSector) {
      case 1:
        return 'ORBIT 01 · STARWAY RING';
      case 2:
        return 'ORBIT 02 · SATELLITE BELT';
      case 3:
        return 'ORBIT 03 · CRYSTAL METEORS';
      default:
        return 'ORBIT 04 · MAGNET NEBULA';
    }
  }

  void startNewRun({
    double overdriveDuration = HighwayConstants.overdriveDuration,
    double scoreBonusMultiplier = 1.0,
    bool startWithShield = false,
    double shieldGraceBonus = 0.0,
    int bestScoreTarget = 0,
  }) {
    spawner.reset();
    pendingEvents.clear();
    for (final ActiveHighwayEntity e in entities) {
      e.active = false;
    }

    configuredOverdriveDuration = overdriveDuration;
    configuredScoreMultiplier = scoreBonusMultiplier;
    configuredShieldGraceBonus = shieldGraceBonus;
    previousBestScoreTarget = bestScoreTarget;
    passedPersonalBestThisRun = false;

    isRunning = true;
    isPaused = false;
    isGameOver = false;

    currentLane = 1;
    previousLane = 1;
    playerX = HighwayConstants.laneCenters[1];
    bankAngle = 0.0;
    phase = ShipPhase.cyan;
    hasGravityShield = startWithShield;

    catcherX = HighwayConstants.laneCenters[1];
    catcherBank = 0.0;
    catcherWobbleTimer = 0.0;

    elapsedRunSeconds = 0.0;
    _distanceScoreAccum = 0.0;
    bonusScore = 0;
    runShards = 0;
    runGatesMatched = 0;
    runCloseCalls = 0;
    runOverdriveSmashes = 0;
    shardStreak = 0;
    comboMultiplier = 1;
    overdriveCharge = 0;
    overdriveTimer = 0.0;
    phaseSurgeTimer = 0.0;

    chaseDistance = HighwayConstants.maxChaseDistance;
    baseScrollSpeed = HighwayConstants.minScrollSpeed;
    currentSector = 1;
    _distanceUntilNextWave = 50.0;

    hitstopTimer = 0.0;
    hitFlashTimer = 0.0;
    shakeTimer = 0.0;
    graceTimer = 0.0;
  }

  bool switchLane(int delta) {
    if (!isRunning || isPaused || isGameOver || delta == 0) return false;
    final int target = (currentLane + (delta > 0 ? 1 : -1)).clamp(0, 2);
    if (target == currentLane) return false;

    final int oldLane = currentLane;
    previousLane = oldLane;
    currentLane = target;

    _checkCloseCallOnDodge(oldLane);

    pendingEvents.add(
      SimEvent(
        type: SimEventType.laneSwitched,
        x: HighwayConstants.laneCenters[currentLane],
        y: HighwayConstants.playerY,
      ),
    );
    return true;
  }

  bool togglePhase() {
    if (!isRunning || isPaused || isGameOver) return false;
    phase = phase == ShipPhase.cyan ? ShipPhase.amber : ShipPhase.cyan;
    pendingEvents.add(
      SimEvent(
        type: SimEventType.phaseShifted,
        x: playerX,
        y: HighwayConstants.playerY,
      ),
    );
    return true;
  }

  void _checkCloseCallOnDodge(int departedLane) {
    for (int i = 0; i < entities.length; i++) {
      final ActiveHighwayEntity e = entities[i];
      if (!e.active || e.resolved || e.closeCallAwarded || !e.isSolidHazard) {
        continue;
      }
      if (e.lane != departedLane) continue;

      final double gapAhead = HighwayConstants.playerY - e.y;
      if (gapAhead >= 16.0 && gapAhead <= 108.0) {
        e.closeCallAwarded = true;
        runCloseCalls++;
        _incrementStreak();
        final int pts = 25 * comboMultiplier;
        bonusScore += pts;
        chaseDistance = min(
          HighwayConstants.maxChaseDistance,
          chaseDistance + HighwayConstants.closeCallPushback,
        );
        pendingEvents.add(
          SimEvent(
            type: SimEventType.closeCall,
            x: playerX,
            y: HighwayConstants.playerY - 28.0,
            points: pts,
            label: 'CLOSE CALL +$pts',
          ),
        );
        break;
      }
    }
  }

  void update(double dt) {
    if (!isRunning || isPaused || isGameOver) return;

    final double clampedDt = dt.clamp(0.0, 0.04);

    if (hitFlashTimer > 0.0) {
      hitFlashTimer = max(0.0, hitFlashTimer - clampedDt);
    }
    if (shakeTimer > 0.0) {
      shakeTimer = max(0.0, shakeTimer - clampedDt);
    }
    if (graceTimer > 0.0) {
      graceTimer = max(0.0, graceTimer - clampedDt);
    }
    if (phaseSurgeTimer > 0.0) {
      phaseSurgeTimer = max(0.0, phaseSurgeTimer - clampedDt);
    }

    if (hitstopTimer > 0.0) {
      hitstopTimer = max(0.0, hitstopTimer - clampedDt);
      _updateShipGlide(clampedDt);
      return;
    }

    if (overdriveTimer > 0.0) {
      overdriveTimer = max(0.0, overdriveTimer - clampedDt);
    }

    elapsedRunSeconds += clampedDt;
    _updateShipGlide(clampedDt);

    // Smooth time-based speed ramp over 140s (never spikes abruptly from combos!)
    final double speedProgress =
        (elapsedRunSeconds / HighwayConstants.speedRampDurationSeconds)
            .clamp(0.0, 1.0);
    // Ease-in-out curve so the first 35 seconds feel super approachable and fluid
    final double smoothRamp =
        speedProgress * speedProgress * (3.0 - 2.0 * speedProgress);
    baseScrollSpeed = HighwayConstants.minScrollSpeed +
        (HighwayConstants.maxScrollSpeed - HighwayConstants.minScrollSpeed) *
            smoothRamp;

    _updateSector();

    if (!isOverdriveActive && currentSector >= 2 && chaseDistance > 28.0) {
      final double creepRate = (currentSector - 1) * 0.45;
      chaseDistance = max(28.0, chaseDistance - creepRate * clampedDt);
    }

    final double dy = effectiveScrollSpeed * clampedDt;
    _distanceScoreAccum += dy * 0.055 * comboMultiplier;

    // Celebrate crossing previous Personal Best score mid-flight!
    if (!passedPersonalBestThisRun &&
        previousBestScoreTarget >= 100 &&
        score > previousBestScoreTarget) {
      passedPersonalBestThisRun = true;
      pendingEvents.add(
        SimEvent(
          type: SimEventType.personalBestBeaten,
          x: playerX,
          y: HighwayConstants.playerY - 36.0,
          label: 'NEW RECORD!',
        ),
      );
    }

    _distanceUntilNextWave -= dy;
    if (_distanceUntilNextWave <= 0.0) {
      _spawnNextWave();
    }

    for (int i = 0; i < entities.length; i++) {
      final ActiveHighwayEntity e = entities[i];
      if (!e.active) continue;

      e.y += dy;
      e.rotation += e.rotationSpeed * clampedDt;

      if (isOverdriveActive &&
          e.kind == SpawnEntityKind.energyShard &&
          !e.resolved &&
          (HighwayConstants.playerY - e.y).abs() < 220.0) {
        final double pullFactor = min(1.0, clampedDt * 11.5);
        e.x += (playerX - e.x) * pullFactor;
        e.y += (HighwayConstants.playerY - e.y) * (pullFactor * 0.55);
      }

      if (!e.resolved) {
        _checkEntityCollision(e);
        if (isGameOver) return;
      }

      if (e.y > HighwayConstants.recycleY) {
        e.active = false;
      }
    }
  }

  void _updateShipGlide(double dt) {
    final double targetX = HighwayConstants.laneCenters[currentLane];
    final double diff = targetX - playerX;
    if (diff.abs() < 0.35) {
      playerX = targetX;
      bankAngle += (0.0 - bankAngle) * min(1.0, dt * 16.0);
    } else {
      // Silky exponential glide + minimum floor so lane change finishes in ~0.14s without snapping
      final double springStep = diff * min(1.0, dt * 18.5);
      final double minStep = diff.sign * min(diff.abs(), 240.0 * dt);
      final double move =
          springStep.abs() > minStep.abs() ? springStep : minStep;
      playerX += move;

      final double normalizedDiff =
          (diff / HighwayConstants.laneWidth).clamp(-1.2, 1.2);
      final double targetBank =
          normalizedDiff * HighwayConstants.maxBankAngleRadians;
      bankAngle += (targetBank - bankAngle) * min(1.0, dt * 22.0);
    }

    // Update single-lane Chomper Bot trailing smoothly right behind player's back!
    final double chaseDiff = playerX - catcherX;
    if (chaseDiff.abs() < 0.4) {
      catcherX = playerX;
      catcherBank += (0.0 - catcherBank) * min(1.0, dt * 12.0);
    } else {
      // Follows with a lively ~0.12s pursuit lag so you see it bank into your lane!
      catcherX += chaseDiff * min(1.0, dt * 9.5);
      final double targetCatcherBank =
          (chaseDiff / HighwayConstants.laneWidth).clamp(-1.0, 1.0) * 0.22;
      catcherBank += (targetCatcherBank - catcherBank) * min(1.0, dt * 16.0);
    }
    if (catcherWobbleTimer > 0.0) {
      catcherWobbleTimer = max(0.0, catcherWobbleTimer - dt);
    }
  }

  void _updateSector() {
    final int nextSector;
    if (elapsedRunSeconds < 28.0) {
      nextSector = 1;
    } else if (elapsedRunSeconds < 62.0) {
      nextSector = 2;
    } else if (elapsedRunSeconds < 102.0) {
      nextSector = 3;
    } else {
      nextSector = 4;
    }

    if (nextSector > currentSector) {
      currentSector = nextSector;
      pendingEvents.add(
        SimEvent(
          type: SimEventType.sectorAdvanced,
          label: sectorTitle,
        ),
      );
    }
  }

  void _spawnNextWave() {
    final GeneratedWave wave = spawner.nextWave(
      scrollSpeed: baseScrollSpeed,
      playerHasShield: hasGravityShield,
      chaseDistance: chaseDistance,
    );

    for (final WaveSpawnItem item in wave.items) {
      final ActiveHighwayEntity? slot = _acquireSlot();
      if (slot == null) break;

      double rotSpeed = 0.0;
      if (item.kind == SpawnEntityKind.asteroid) {
        rotSpeed = (_rng.nextDouble() * 1.8 - 0.9);
      } else if (item.kind == SpawnEntityKind.satellite) {
        rotSpeed = (_rng.nextDouble() * 0.8 - 0.4);
      }

      slot.reset(
        newId: _nextEntityId++,
        newLane: item.lane,
        newY: HighwayConstants.spawnY + item.yOffset,
        newKind: item.kind,
        rotSpeed: rotSpeed,
      );
    }

    _distanceUntilNextWave += wave.distanceToNextWave;
  }

  ActiveHighwayEntity? _acquireSlot() {
    for (int i = 0; i < entities.length; i++) {
      if (!entities[i].active) return entities[i];
    }
    return null;
  }

  void _checkEntityCollision(ActiveHighwayEntity e) {
    final bool sameLaneOrMagnetized = isOverdriveActive &&
            e.kind == SpawnEntityKind.energyShard
        ? (e.x - playerX).abs() <= 42.0
        : (e.lane == currentLane && (e.x - playerX).abs() <= 42.0);

    if (!sameLaneOrMagnetized) return;

    final double entityHalfH;
    if (e.isSolidHazard) {
      entityHalfH = HighwayConstants.obstacleHitHalfHeight;
    } else if (e.isLaserGate) {
      entityHalfH = HighwayConstants.gateHitHalfHeight;
    } else {
      entityHalfH = HighwayConstants.pickupHitHalfHeight;
    }

    final double verticalDist = (e.y - HighwayConstants.playerY).abs();
    if (verticalDist > HighwayConstants.playerHitHalfHeight + entityHalfH) {
      return;
    }

    switch (e.kind) {
      case SpawnEntityKind.energyShard:
        e.resolved = true;
        e.active = false;
        _onShardCollected(e);
        break;

      case SpawnEntityKind.gravityShield:
        e.resolved = true;
        e.active = false;
        hasGravityShield = true;
        bonusScore += 40 * comboMultiplier;
        pendingEvents.add(
          SimEvent(
            type: SimEventType.shieldAcquired,
            x: e.x,
            y: e.y,
            points: 40 * comboMultiplier,
            label: '3D AEGIS SHIELD',
          ),
        );
        break;

      case SpawnEntityKind.warpCell:
        e.resolved = true;
        e.active = false;
        chaseDistance = min(
          HighwayConstants.maxChaseDistance,
          chaseDistance + HighwayConstants.warpCellPushback,
        );
        catcherWobbleTimer = 0.65;
        phaseSurgeTimer = 0.85;
        final int pts = 75 * comboMultiplier;
        bonusScore += pts;
        pendingEvents.add(
          SimEvent(
            type: SimEventType.warpCellCollected,
            x: e.x,
            y: e.y,
            points: pts,
            label: 'WARP BOOST +52 DIST',
          ),
        );
        break;

      case SpawnEntityKind.laserGateCyan:
      case SpawnEntityKind.laserGateAmber:
        e.resolved = true;
        if (isOverdriveActive) {
          e.active = false;
          _onOverdriveSmash(e);
          return;
        }
        final bool matches = (e.kind == SpawnEntityKind.laserGateCyan &&
                phase == ShipPhase.cyan) ||
            (e.kind == SpawnEntityKind.laserGateAmber &&
                phase == ShipPhase.amber);
        if (matches) {
          runGatesMatched++;
          _incrementStreak();
          final int pts = 50 * comboMultiplier;
          bonusScore += pts;
          phaseSurgeTimer = 0.45;
          chaseDistance = min(
            HighwayConstants.maxChaseDistance,
            chaseDistance + HighwayConstants.gateMatchPushback,
          );
          pendingEvents.add(
            SimEvent(
              type: SimEventType.gateMatched,
              x: e.x,
              y: e.y,
              points: pts,
              label: 'PHASE SURGE +$pts',
            ),
          );
        } else {
          _applyHazardImpact(e);
        }
        break;

      case SpawnEntityKind.asteroid:
      case SpawnEntityKind.satellite:
        e.resolved = true;
        if (isOverdriveActive) {
          e.active = false;
          _onOverdriveSmash(e);
        } else {
          e.active = false;
          _applyHazardImpact(e);
        }
        break;
    }
  }

  void _onShardCollected(ActiveHighwayEntity e) {
    runShards++;
    _incrementStreak();
    final int pts = 10 * comboMultiplier;
    bonusScore += pts;

    chaseDistance = min(
      HighwayConstants.maxChaseDistance,
      chaseDistance + HighwayConstants.shardChasePushback,
    );

    if (!isOverdriveActive) {
      overdriveCharge++;
      if (overdriveCharge >= HighwayConstants.shardsForOverdrive) {
        overdriveCharge = 0;
        overdriveTimer = configuredOverdriveDuration;
        chaseDistance = HighwayConstants.maxChaseDistance;
        pendingEvents.add(
          SimEvent(
            type: SimEventType.overdriveActivated,
            x: playerX,
            y: HighwayConstants.playerY,
            label: 'OVERDRIVE WARP!',
          ),
        );
      }
    }

    pendingEvents.add(
      SimEvent(
        type: SimEventType.shardCollected,
        x: e.x,
        y: e.y,
        points: pts,
      ),
    );
  }

  void _onOverdriveSmash(ActiveHighwayEntity e) {
    runOverdriveSmashes++;
    final int pts = 35 * comboMultiplier;
    bonusScore += pts;
    shakeTimer = max(shakeTimer, 0.08);
    pendingEvents.add(
      SimEvent(
        type: SimEventType.overdriveSmashedHazard,
        x: e.x,
        y: e.y,
        points: pts,
        label: 'SMASH +$pts',
      ),
    );
  }

  void _applyHazardImpact(ActiveHighwayEntity e) {
    if (graceTimer > 0.0) return;

    if (hasGravityShield) {
      hasGravityShield = false;
      graceTimer =
          HighwayConstants.postHitGraceDuration + configuredShieldGraceBonus;
      shakeTimer = 0.14;
      pendingEvents.add(
        SimEvent(
          type: SimEventType.shieldAbsorbedHit,
          x: playerX,
          y: HighwayConstants.playerY,
          label: 'SHIELD ABSORBED!',
        ),
      );
      return;
    }

    shardStreak = 0;
    comboMultiplier = 1;
    graceTimer =
        HighwayConstants.postHitGraceDuration + configuredShieldGraceBonus;
    hitstopTimer = HighwayConstants.hitstopDuration;
    hitFlashTimer = HighwayConstants.hitFlashDuration;
    shakeTimer = HighwayConstants.cameraShakeDuration;

    chaseDistance = max(0.0, chaseDistance - HighwayConstants.hitChasePenalty);

    if (chaseDistance <= 0.0) {
      isGameOver = true;
      isRunning = false;
      pendingEvents.add(
        SimEvent(
          type: SimEventType.caughtGameOver,
          x: playerX,
          y: HighwayConstants.playerY,
        ),
      );
    } else {
      pendingEvents.add(
        SimEvent(
          type: SimEventType.hullDamaged,
          x: e.x,
          y: e.y,
          label: 'CHOMPER BOT CLOSING!',
        ),
      );
    }
  }

  void _incrementStreak() {
    shardStreak++;
    if (shardStreak >= 22) {
      comboMultiplier = 5;
    } else if (shardStreak >= 13) {
      comboMultiplier = 3;
    } else if (shardStreak >= 5) {
      comboMultiplier = 2;
    } else {
      comboMultiplier = 1;
    }
  }
}
