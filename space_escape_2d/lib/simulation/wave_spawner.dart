import 'dart:math';

import 'highway_constants.dart';

/// Ship energy aura & Laser Gate phase color.
enum ShipPhase {
  cyan, // #22D3EE Electric Cyan (Phase A)
  amber, // #F59E0B Warm Amber Gold (Phase B)
}

/// Types of entities that can spawn along the 3-lane space highway.
enum SpawnEntityKind {
  asteroid,
  satellite,
  laserGateCyan,
  laserGateAmber,
  energyShard,
  gravityShield,
  warpCell,
}

/// Pure-Dart blueprint for a single spawned item in a procedural wave.
class WaveSpawnItem {
  const WaveSpawnItem({
    required this.lane,
    required this.kind,
    required this.yOffset,
  });

  final int lane;
  final SpawnEntityKind kind;
  final double yOffset;

  bool get isSolidHazard =>
      kind == SpawnEntityKind.asteroid || kind == SpawnEntityKind.satellite;

  bool get isLaserGate =>
      kind == SpawnEntityKind.laserGateCyan ||
      kind == SpawnEntityKind.laserGateAmber;
}

class GeneratedWave {
  const GeneratedWave({
    required this.items,
    required this.safeLanes,
    required this.distanceToNextWave,
  });

  final List<WaveSpawnItem> items;
  final List<int> safeLanes;
  final double distanceToNextWave;
}

/// Fair procedural wave generator implementing Blueprint Section C math
/// with comfortable rhythm breathing space for smooth playability.
class FairWaveSpawner {
  FairWaveSpawner({Random? random}) : _rng = random ?? Random();

  final Random _rng;
  int _waveIndex = 0;
  List<int> _previousSafeLanes = <int>[0, 1, 2];

  void reset() {
    _waveIndex = 0;
    _previousSafeLanes = <int>[0, 1, 2];
  }

  GeneratedWave nextWave({
    required double scrollSpeed,
    required bool playerHasShield,
    required double chaseDistance,
  }) {
    _waveIndex++;
    final List<WaveSpawnItem> items = <WaveSpawnItem>[];
    final List<int> safeLanes = <int>[];

    // Gentle onboarding for the first 3 waves before full gate + dual blockades
    final int patternRoll =
        _waveIndex <= 3 ? (_waveIndex * 10) : _rng.nextInt(100);

    if (patternRoll < 32) {
      // Pattern A: Single 3D hazard + sweeping 5-shard S-curve ribbon
      final int blockedLane = _rng.nextInt(3);
      final SpawnEntityKind hazardKind = _rng.nextBool()
          ? SpawnEntityKind.asteroid
          : SpawnEntityKind.satellite;
      items.add(WaveSpawnItem(lane: blockedLane, kind: hazardKind, yOffset: 0));

      for (int l = 0; l < 3; l++) {
        if (l != blockedLane) safeLanes.add(l);
      }

      final int startShardLane = safeLanes[_rng.nextInt(safeLanes.length)];
      final int endShardLane = safeLanes.length > 1
          ? safeLanes.firstWhere((int l) => l != startShardLane)
          : startShardLane;
      final int midLane = (startShardLane + endShardLane) ~/ 2 == blockedLane
          ? endShardLane
          : (startShardLane + endShardLane) ~/ 2;
      final List<int> trailLanes = <int>[
        startShardLane,
        startShardLane,
        midLane,
        endShardLane,
        endShardLane,
      ];
      for (int i = 0; i < trailLanes.length; i++) {
        items.add(
          WaveSpawnItem(
            lane: trailLanes[i],
            kind: SpawnEntityKind.energyShard,
            yOffset: 44.0 - (i * 36.0),
          ),
        );
      }
    } else if (patternRoll < 58) {
      // Pattern B: Dual 3D Scrapyard Blockade — 2 solid hazards, 1 open lane
      final int openLane = _rng.nextInt(3);
      safeLanes.add(openLane);

      for (int l = 0; l < 3; l++) {
        if (l == openLane) continue;
        final SpawnEntityKind kind = (l + _waveIndex).isEven
            ? SpawnEntityKind.asteroid
            : SpawnEntityKind.satellite;
        items.add(WaveSpawnItem(lane: l, kind: kind, yOffset: 0));
      }

      final SpawnEntityKind? powerUp = _pickRarePowerUp(
        playerHasShield: playerHasShield,
        chaseDistance: chaseDistance,
      );
      if (powerUp != null) {
        items.add(WaveSpawnItem(lane: openLane, kind: powerUp, yOffset: -14.0));
      } else {
        for (int i = 0; i < 4; i++) {
          items.add(
            WaveSpawnItem(
              lane: openLane,
              kind: SpawnEntityKind.energyShard,
              yOffset: 36.0 - (i * 36.0),
            ),
          );
        }
      }
    } else if (patternRoll < 84) {
      // Pattern C: Phase-Shift Laser Gate Gauntlet
      final bool cautiousVariant = scrollSpeed < 310.0 && _rng.nextBool();
      final int gateLane = _rng.nextInt(3);
      final SpawnEntityKind gateKind = _rng.nextBool()
          ? SpawnEntityKind.laserGateCyan
          : SpawnEntityKind.laserGateAmber;

      items.add(WaveSpawnItem(lane: gateLane, kind: gateKind, yOffset: 0));
      safeLanes.add(gateLane);

      int? extraOpenLane;
      if (cautiousVariant) {
        final List<int> others = <int>[0, 1, 2]..remove(gateLane);
        extraOpenLane = others[_rng.nextInt(others.length)];
        safeLanes.add(extraOpenLane);
      }

      for (int l = 0; l < 3; l++) {
        if (l == gateLane || l == extraOpenLane) continue;
        items.add(
          WaveSpawnItem(
            lane: l,
            kind: _rng.nextBool()
                ? SpawnEntityKind.satellite
                : SpawnEntityKind.asteroid,
            yOffset: 0,
          ),
        );
      }

      for (int i = 0; i < 5; i++) {
        items.add(
          WaveSpawnItem(
            lane: gateLane,
            kind: SpawnEntityKind.energyShard,
            yOffset: 58.0 - (i * 32.0),
          ),
        );
      }
    } else {
      // Pattern D: Twin Phase Choice — Cyan Gate + Amber Gate + 1 Asteroid
      final int solidLane = _rng.nextInt(3);
      items.add(
        WaveSpawnItem(
          lane: solidLane,
          kind: SpawnEntityKind.asteroid,
          yOffset: 0,
        ),
      );

      final List<int> gateLanes = <int>[0, 1, 2]..remove(solidLane);
      final bool cyanFirst = _rng.nextBool();
      items.add(
        WaveSpawnItem(
          lane: gateLanes[0],
          kind: cyanFirst
              ? SpawnEntityKind.laserGateCyan
              : SpawnEntityKind.laserGateAmber,
          yOffset: 0,
        ),
      );
      items.add(
        WaveSpawnItem(
          lane: gateLanes[1],
          kind: cyanFirst
              ? SpawnEntityKind.laserGateAmber
              : SpawnEntityKind.laserGateCyan,
          yOffset: 0,
        ),
      );
      safeLanes.addAll(gateLanes);

      final int bonusLane = gateLanes[_rng.nextInt(gateLanes.length)];
      final SpawnEntityKind? powerUp = _pickRarePowerUp(
        playerHasShield: playerHasShield,
        chaseDistance: chaseDistance,
      );
      if (powerUp != null) {
        items.add(
          WaveSpawnItem(lane: bonusLane, kind: powerUp, yOffset: -46.0),
        );
      } else {
        for (int i = 0; i < 4; i++) {
          items.add(
            WaveSpawnItem(
              lane: bonusLane,
              kind: SpawnEntityKind.energyShard,
              yOffset: 34.0 - (i * 34.0),
            ),
          );
        }
      }
    }

    int worstCaseSwitches = 1;
    for (final int prevLane in _previousSafeLanes) {
      int bestDistFromPrev = 2;
      for (final int nextSafe in safeLanes) {
        final int dist = (nextSafe - prevLane).abs();
        if (dist < bestDistFromPrev) {
          bestDistFromPrev = dist;
        }
      }
      if (bestDistFromPrev > worstCaseSwitches) {
        worstCaseSwitches = bestDistFromPrev;
      }
    }

    final double minGap = HighwayConstants.minSafeVerticalGap(
      scrollSpeed: scrollSpeed,
      requiredLaneSwitches: max(1, worstCaseSwitches),
    );

    double maxUpwardExtent = 0.0;
    for (final WaveSpawnItem item in items) {
      if (-item.yOffset > maxUpwardExtent) {
        maxUpwardExtent = -item.yOffset;
      }
    }

    // Generous early-flight breather cushion so speed feels rhythmic and inviting!
    final double earlyEase = _waveIndex <= 8 ? (9 - _waveIndex) * 9.0 : 0.0;
    final double breatherPadding = 58.0 + earlyEase + _rng.nextDouble() * 44.0;
    final double distanceToNextWave =
        max(minGap, maxUpwardExtent + 104.0) + breatherPadding;

    _previousSafeLanes = List<int>.unmodifiable(safeLanes);

    return GeneratedWave(
      items: items,
      safeLanes: safeLanes,
      distanceToNextWave: distanceToNextWave,
    );
  }

  SpawnEntityKind? _pickRarePowerUp({
    required bool playerHasShield,
    required double chaseDistance,
  }) {
    if (chaseDistance < 68.0 && _rng.nextDouble() < 0.42) {
      return SpawnEntityKind.warpCell;
    }
    if (!playerHasShield && _waveIndex >= 3 && _rng.nextDouble() < 0.25) {
      return SpawnEntityKind.gravityShield;
    }
    return null;
  }
}
