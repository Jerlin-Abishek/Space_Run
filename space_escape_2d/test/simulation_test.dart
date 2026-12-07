import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:space_escape_2d/services/local_storage_service.dart';
import 'package:space_escape_2d/simulation/highway_constants.dart';
import 'package:space_escape_2d/simulation/runner_simulation.dart';
import 'package:space_escape_2d/simulation/wave_spawner.dart';

void main() {
  group('FairWaveSpawner & HighwayConstants Math', () {
    test('matches exact 1-lane and 2-lane safe vertical gap benchmarks', () {
      expect(
        HighwayConstants.minSafeVerticalGap(
          scrollSpeed: 280.0,
          requiredLaneSwitches: 1,
        ),
        closeTo(205.2, 0.01),
      );
      expect(
        HighwayConstants.minSafeVerticalGap(
          scrollSpeed: 280.0,
          requiredLaneSwitches: 2,
        ),
        closeTo(244.4, 0.01),
      );

      expect(
        HighwayConstants.minSafeVerticalGap(
          scrollSpeed: 680.0,
          requiredLaneSwitches: 1,
        ),
        closeTo(361.2, 0.01),
      );
      expect(
        HighwayConstants.minSafeVerticalGap(
          scrollSpeed: 680.0,
          requiredLaneSwitches: 2,
        ),
        closeTo(456.4, 0.01),
      );
    });

    test('never blocks all 3 lanes with solid hazards across 500 waves', () {
      final FairWaveSpawner spawner = FairWaveSpawner(random: Random(12345));

      for (int i = 0; i < 500; i++) {
        final double speed = HighwayConstants.minScrollSpeed +
            (i / 500.0) *
                (HighwayConstants.maxScrollSpeed -
                    HighwayConstants.minScrollSpeed);
        final GeneratedWave wave = spawner.nextWave(
          scrollSpeed: speed,
          playerHasShield: i.isEven,
          chaseDistance: (i % 100).toDouble(),
        );

        final Set<int> solidBlockedLanes = wave.items
            .where((WaveSpawnItem item) => item.isSolidHazard)
            .map((WaveSpawnItem item) => item.lane)
            .toSet();

        expect(
          solidBlockedLanes.length,
          lessThan(3),
          reason: 'Wave $i blocked all 3 lanes with solid obstacles!',
        );
        expect(wave.safeLanes, isNotEmpty);

        final double minFloor = HighwayConstants.minSafeVerticalGap(
          scrollSpeed: speed,
          requiredLaneSwitches: 1,
        );
        expect(wave.distanceToNextWave, greaterThanOrEqualTo(minFloor));
      }
    });
  });

  group('RunnerSimulation & Progression Loop', () {
    test('clamps discrete 3-lane switches and toggles phase aura', () {
      final RunnerSimulation sim = RunnerSimulation(random: Random(7));
      sim.startNewRun();

      expect(sim.currentLane, 1);
      expect(sim.phase, ShipPhase.cyan);
      expect(sim.baseScrollSpeed, HighwayConstants.minScrollSpeed);

      expect(sim.switchLane(-1), isTrue);
      expect(sim.currentLane, 0);
      expect(sim.switchLane(-1), isFalse);

      expect(sim.switchLane(1), isTrue);
      expect(sim.switchLane(1), isTrue);
      expect(sim.currentLane, 2);
      expect(sim.switchLane(1), isFalse);

      sim.togglePhase();
      expect(sim.phase, ShipPhase.amber);

      // Verify single-lane Chomper Bot follows player's lane smoothly
      sim.switchLane(-1); // Move to Center (180)
      sim.switchLane(-1); // Move to Left (60)
      for (int i = 0; i < 30; i++) {
        sim.update(0.016);
      }
      expect(sim.catcherX, lessThan(90.0));
    });

    test('triggers Overdrive Warp automatically when overdrive gauge fills', () {
      final RunnerSimulation sim = RunnerSimulation(random: Random(99));
      sim.startNewRun(overdriveDuration: 5.3);

      for (int i = 0; i < HighwayConstants.shardsForOverdrive; i++) {
        final ActiveHighwayEntity slot = sim.entities[0];
        slot.reset(
          newId: 100 + i,
          newLane: sim.currentLane,
          newY: HighwayConstants.playerY,
          newKind: SpawnEntityKind.energyShard,
          rotSpeed: 0.0,
        );
        sim.update(0.016);
      }

      expect(sim.runShards, HighwayConstants.shardsForOverdrive);
      expect(sim.isOverdriveActive, isTrue);
      expect(sim.comboMultiplier, 5);
    });

    test('Gravity Shield absorbs one solid impact without Leviathan penalty', () {
      final RunnerSimulation sim = RunnerSimulation(random: Random(42));
      sim.startNewRun(startWithShield: true);
      expect(sim.hasGravityShield, isTrue);

      sim.entities[0].reset(
        newId: 1,
        newLane: sim.currentLane,
        newY: HighwayConstants.playerY,
        newKind: SpawnEntityKind.asteroid,
        rotSpeed: 0.0,
      );

      sim.update(0.016);
      expect(sim.hasGravityShield, isFalse);
      expect(sim.chaseDistance, HighwayConstants.maxChaseDistance);
      expect(sim.isGameOver, isFalse);
    });

    test('Cosmic Leviathan catches player after cumulative unshielded hits', () {
      final RunnerSimulation sim = RunnerSimulation(random: Random(42));
      sim.startNewRun();

      for (int hit = 0; hit < 3; hit++) {
        sim.graceTimer = 0.0;
        sim.hitstopTimer = 0.0;
        sim.entities[0].reset(
          newId: hit + 1,
          newLane: sim.currentLane,
          newY: HighwayConstants.playerY,
          newKind: SpawnEntityKind.satellite,
          rotSpeed: 0.0,
        );
        sim.update(0.016);
      }

      expect(sim.chaseDistance, 0.0);
      expect(sim.isGameOver, isTrue);
    });

    test('Hangar upgrades and Orbital Contracts advance cleanly', () async {
      final LocalStorageService storage = LocalStorageService();
      await storage.recordRunResult(finalScore: 1500, earnedShards: 200);
      expect(storage.lifetimeShards, 200);

      expect(await storage.purchaseAegisUpgrade(), isTrue);
      expect(storage.aegisLevel, 2);
      expect(storage.startsWithGravityShield, isTrue);

      final int reward = await storage.completeActiveContract();
      expect(reward, greaterThan(0));
      expect(storage.contractIndex, 1);
    });
  });
}
