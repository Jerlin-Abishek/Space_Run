import 'package:flutter/material.dart';

import '../game/space_escape_game.dart';
import '../services/admob_service.dart';
import '../services/local_storage_service.dart';
import '../simulation/wave_spawner.dart';
import '../theme/orbital_theme.dart';

// =============================================================================
// 1. MAIN MENU OVERLAY (Pilot Rank + Live Contract + PLAY + HANGAR)
// =============================================================================

class MainMenuOverlay extends StatelessWidget {
  const MainMenuOverlay({
    super.key,
    required this.game,
    required this.storage,
  });

  final SpaceEscapeGame game;
  final LocalStorageService storage;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: storage,
      builder: (BuildContext context, _) {
        final OrbitalContract contract = storage.activeContract;
        final bool canAffordAnyUpgrade =
            (storage.overdriveLevel < LocalStorageService.maxUpgradeLevel &&
                    storage.lifetimeShards >=
                        storage.upgradeCost(storage.overdriveLevel)) ||
                (storage.thrusterLevel < LocalStorageService.maxUpgradeLevel &&
                    storage.lifetimeShards >=
                        storage.upgradeCost(storage.thrusterLevel)) ||
                (storage.aegisLevel < LocalStorageService.maxUpgradeLevel &&
                    storage.lifetimeShards >=
                        storage.upgradeCost(storage.aegisLevel));

        return Stack(
          children: <Widget>[
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      OrbitalColors.deepSpaceNavy.withValues(alpha: 0.80),
                      OrbitalColors.deepSpaceNavy.withValues(alpha: 0.05),
                      OrbitalColors.deepSpaceNavy.withValues(alpha: 0.88),
                    ],
                    stops: const <double>[0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitalSpacing.sm,
                ),
                child: Column(
                  children: <Widget>[
                    // Top Safe-Area Bar: Field Guide, Sound Toggle, Settings
                    Padding(
                      padding: const EdgeInsets.only(top: OrbitalSpacing.xs),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              storage.pilotRankTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OrbitalTextStyles.labelSm.copyWith(
                                color: OrbitalColors.electricCyan,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              OrbitalIconButton(
                                tooltip: 'Field Guide',
                                onPressed: () {
                                  game.audio.playButtonClick();
                                  game.openFieldGuide();
                                },
                                child: const FieldGuideVectorIcon(),
                              ),
                              OrbitalIconButton(
                                tooltip: 'Toggle Sound',
                                onPressed: () async {
                                  final bool next = !storage.soundEnabled;
                                  await storage.setSoundEnabled(next);
                                  await storage.setMusicEnabled(next);
                                  await game.audio.syncBgmState(
                                    shouldPlay: next,
                                  );
                                  if (next) game.audio.playButtonClick();
                                },
                                child: SoundVectorIcon(
                                  enabled: storage.soundEnabled ||
                                      storage.musicEnabled,
                                ),
                              ),
                              OrbitalIconButton(
                                tooltip: 'Open Settings',
                                onPressed: () {
                                  game.audio.playButtonClick();
                                  game.openSettings();
                                },
                                child: const SettingsHexIcon(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 4.0),

                    // Hero Title + Best Score + Active Orbital Contract
                    const Text(
                      'SPACE ESCAPE',
                      textAlign: TextAlign.center,
                      style: OrbitalTextStyles.displayLg,
                    ),
                    const SizedBox(height: 4.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        const Text('BEST:', style: OrbitalTextStyles.labelSm),
                        const SizedBox(width: OrbitalSpacing.xs),
                        Text(
                          OrbitalFormat.intWithCommas(storage.bestScore),
                          style: OrbitalTextStyles.headlineMd.copyWith(
                            color: OrbitalColors.electricCyan,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitalSpacing.xs),
                    // Clean hairline-separated Active Mission Contract readout (zero boxes!)
                    Text(
                      'MISSION · ${contract.title} (+${contract.rewardShards})',
                      textAlign: TextAlign.center,
                      style: OrbitalTextStyles.labelSm.copyWith(
                        color: OrbitalColors.warmAmberGold,
                      ),
                    ),

                    // Open Center Breathing Room for Live 3D Starfighter & Orbital Planet
                    const Spacer(),

                    // Lower-Middle Thumb Zone: PLAY + HANGAR + Lifetime Shards
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ChamferPrimaryButton(
                            label: 'PLAY',
                            onPressed: () {
                              game.audio.playButtonClick();
                              game.startRun();
                            },
                          ),
                          const SizedBox(height: OrbitalSpacing.xs),
                          ChamferSecondaryButton(
                            label: canAffordAnyUpgrade
                                ? 'HANGAR · UPGRADE READY'
                                : 'STARFIGHTER HANGAR',
                            borderColor: canAffordAnyUpgrade
                                ? OrbitalColors.warmAmberGold
                                : OrbitalColors.electricCyan,
                            onPressed: () {
                              game.audio.playButtonClick();
                              game.openHangar();
                            },
                          ),
                          const SizedBox(height: OrbitalSpacing.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const ShardDiamondIcon(size: 16.0),
                              const SizedBox(width: OrbitalSpacing.xs),
                              Text(
                                OrbitalFormat.intWithCommas(
                                  storage.lifetimeShards,
                                ),
                                style: OrbitalTextStyles.labelLg,
                              ),
                              const SizedBox(width: OrbitalSpacing.xs),
                              const Text(
                                'SHARDS',
                                style: OrbitalTextStyles.labelSm,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: OrbitalSpacing.xs),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// =============================================================================
// 2. ACTIVE GAMEPLAY HUD (Strictly ZERO ads, ZERO boxes, ZERO bottom buttons!)
// =============================================================================

class ActiveGameplayHud extends StatelessWidget {
  const ActiveGameplayHud({
    super.key,
    required this.game,
  });

  final SpaceEscapeGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudTelemetry>(
      valueListenable: game.hudNotifier,
      builder: (BuildContext context, HudTelemetry hud, _) {
        final Color phaseColor = hud.phase == ShipPhase.cyan
            ? OrbitalColors.electricCyan
            : OrbitalColors.warmAmberGold;
        final String phaseLabel =
            hud.phase == ShipPhase.cyan ? 'PHASE: CYAN' : 'PHASE: AMBER';

        return Stack(
          children: <Widget>[
            IgnorePointer(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 118.0,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        OrbitalColors.deepSpaceNavy.withValues(alpha: 0.72),
                        OrbitalColors.deepSpaceNavy.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  OrbitalSpacing.sm,
                  OrbitalSpacing.sm,
                  OrbitalSpacing.sm,
                  0.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    // Top-Left: Score + Combo + 4px Overdrive Bar + Phase & Mission Micro-Tracker
                    Expanded(
                      child: IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: <Widget>[
                                Text(
                                  OrbitalFormat.intWithCommas(hud.score),
                                  style: OrbitalTextStyles.displayLg.copyWith(
                                    height: 1.0,
                                  ),
                                ),
                                if (hud.comboMultiplier > 1) ...<Widget>[
                                  const SizedBox(width: OrbitalSpacing.xs),
                                  Text(
                                    '${hud.comboMultiplier}X',
                                    style:
                                        OrbitalTextStyles.headlineMd.copyWith(
                                      color: OrbitalColors.electricCyan,
                                      height: 1.0,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6.0),
                            SizedBox(
                              width: 148.0,
                              height: 4.0,
                              child: ColoredBox(
                                color: OrbitalColors.outline,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: hud.overdriveProgress,
                                  child: ColoredBox(
                                    color: hud.isOverdriveActive
                                        ? OrbitalColors.warmAmberGold
                                        : OrbitalColors.electricCyan,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6.0),
                            Text(
                              hud.isOverdriveActive
                                  ? 'OVERDRIVE WARP ACTIVE'
                                  : '$phaseLabel · MISSION ${hud.contractProgress}/${hud.contractTarget}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: OrbitalTextStyles.labelSm.copyWith(
                                color: hud.isOverdriveActive
                                    ? OrbitalColors.warmAmberGold
                                    : phaseColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Top-Right: Shard Diamond + Count + Pause
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IgnorePointer(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const ShardDiamondIcon(size: 16.0),
                              const SizedBox(width: 6.0),
                              Text(
                                OrbitalFormat.intWithCommas(hud.runShards),
                                style: OrbitalTextStyles.headlineMd,
                              ),
                              const SizedBox(width: 4.0),
                            ],
                          ),
                        ),
                        OrbitalIconButton(
                          tooltip: 'Pause Game',
                          onPressed: () {
                            game.audio.playButtonClick();
                            game.pauseRun();
                          },
                          child: const PauseBarsIcon(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// =============================================================================
// 3. STARFIGHTER UPGRADE HANGAR (Spend Shards to Power Up 3D Ship!)
// =============================================================================

class HangarOverlay extends StatelessWidget {
  const HangarOverlay({
    super.key,
    required this.game,
    required this.storage,
  });

  final SpaceEscapeGame game;
  final LocalStorageService storage;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: storage,
      builder: (BuildContext context, _) {
        return ColoredBox(
          color: OrbitalColors.deepSpaceNavy,
          child: SafeArea(
            child: Column(
              children: <Widget>[
                // Top Bar: Back + Title + Live Shard Balance
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OrbitalSpacing.xs,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          OrbitalIconButton(
                            tooltip: 'Back to Menu',
                            onPressed: () {
                              game.audio.playButtonClick();
                              game.returnToMainMenu();
                            },
                            child: const BackArrowVectorIcon(),
                          ),
                          const SizedBox(width: OrbitalSpacing.xs),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'STARFIGHTER',
                                style: OrbitalTextStyles.labelSm.copyWith(
                                  color: OrbitalColors.electricCyan,
                                ),
                              ),
                              const Text(
                                'HANGAR BAY',
                                style: OrbitalTextStyles.headlineMd,
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          const ShardDiamondIcon(size: 16.0),
                          const SizedBox(width: 6.0),
                          Text(
                            OrbitalFormat.intWithCommas(storage.lifetimeShards),
                            style: OrbitalTextStyles.headlineMd.copyWith(
                              color: OrbitalColors.warmAmberGold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 3D Starfighter Showroom Preview + Rank Label
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: OrbitalSpacing.xs,
                  ),
                  child: Column(
                    children: <Widget>[
                      SizedBox(
                        width: 96.0,
                        height: 96.0,
                        child: Image.asset(
                          'assets/images/runner_ship_cyan.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      Text(
                        '${storage.pilotRankTitle} · SCORE BONUS ${(storage.scoreMultiplierBonus * 100).round()}%',
                        style: OrbitalTextStyles.labelSm.copyWith(
                          color: OrbitalColors.electricCyan,
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(color: OrbitalColors.outline, height: 1.0),

                // Hairline-Divided Upgrade Modules (Zero nested boxes!)
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitalSpacing.sm,
                    ),
                    children: <Widget>[
                      _HangarUpgradeRow(
                        title: 'OVERDRIVE REACTOR',
                        subtitle:
                            'Warp duration: ${storage.overdriveDurationSeconds.toStringAsFixed(1)}s (+0.65s / lv)',
                        level: storage.overdriveLevel,
                        cost: storage.upgradeCost(storage.overdriveLevel),
                        availableShards: storage.lifetimeShards,
                        onUpgrade: () async {
                          final bool ok =
                              await storage.purchaseOverdriveUpgrade();
                          if (ok) game.audio.playShieldUp();
                        },
                      ),
                      const Divider(color: OrbitalColors.outline, height: 1.0),
                      _HangarUpgradeRow(
                        title: 'THRUSTER TURBINE',
                        subtitle:
                            'Score & Close-Call payout: ${(storage.scoreMultiplierBonus * 100).round()}% (+15% / lv)',
                        level: storage.thrusterLevel,
                        cost: storage.upgradeCost(storage.thrusterLevel),
                        availableShards: storage.lifetimeShards,
                        onUpgrade: () async {
                          final bool ok =
                              await storage.purchaseThrusterUpgrade();
                          if (ok) game.audio.playShieldUp();
                        },
                      ),
                      const Divider(color: OrbitalColors.outline, height: 1.0),
                      _HangarUpgradeRow(
                        title: '3D AEGIS GENERATOR',
                        subtitle: storage.startsWithGravityShield
                            ? 'Auto-Shield ACTIVE at launch + ${(0.65 + storage.shieldGraceBonusSeconds).toStringAsFixed(2)}s grace'
                            : 'Unlock Lv 2 to launch every flight with a free 3D Shield!',
                        level: storage.aegisLevel,
                        cost: storage.upgradeCost(storage.aegisLevel),
                        availableShards: storage.lifetimeShards,
                        onUpgrade: () async {
                          final bool ok = await storage.purchaseAegisUpgrade();
                          if (ok) game.audio.playShieldUp();
                        },
                      ),
                    ],
                  ),
                ),

                // Bottom Primary CTA: Launch immediately with new upgrades!
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OrbitalSpacing.sm,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.md,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280.0),
                    child: ChamferPrimaryButton(
                      label: 'LAUNCH FLIGHT',
                      onPressed: () {
                        game.audio.playButtonClick();
                        game.startRun();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HangarUpgradeRow extends StatelessWidget {
  const _HangarUpgradeRow({
    required this.title,
    required this.subtitle,
    required this.level,
    required this.cost,
    required this.availableShards,
    required this.onUpgrade,
  });

  final String title;
  final String subtitle;
  final int level;
  final int cost;
  final int availableShards;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final bool isMaxed = level >= LocalStorageService.maxUpgradeLevel;
    final bool canAfford = !isMaxed && availableShards >= cost;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitalSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: OrbitalTextStyles.labelLg),
                const SizedBox(height: 4.0),
                Text(subtitle, style: OrbitalTextStyles.bodyMd),
                const SizedBox(height: 8.0),
                // 5 crisp geometric level bars
                Row(
                  children: List<Widget>.generate(
                    LocalStorageService.maxUpgradeLevel,
                    (int idx) => Padding(
                      padding: const EdgeInsets.only(right: 4.0),
                      child: SizedBox(
                        width: 22.0,
                        height: 4.0,
                        child: ColoredBox(
                          color: idx < level
                              ? OrbitalColors.electricCyan
                              : OrbitalColors.outline,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: OrbitalSpacing.sm),
          GestureDetector(
            onTap: canAfford ? onUpgrade : null,
            child: ClipPath(
              clipper: const ChamferClipper(cut: 7.0),
              child: Container(
                width: 88.0,
                height: 44.0,
                color: isMaxed
                    ? OrbitalColors.surfaceContainer
                    : (canAfford
                        ? OrbitalColors.warmAmberGold
                        : OrbitalColors.surfaceContainer),
                alignment: Alignment.center,
                child: isMaxed
                    ? Text(
                        'MAXED',
                        style: OrbitalTextStyles.labelSm.copyWith(
                          color: OrbitalColors.electricCyan,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          ShardDiamondIcon(
                            size: 13.0,
                            color: canAfford
                                ? OrbitalColors.deepSpaceNavy
                                : OrbitalColors.onSurfaceMuted,
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            '$cost',
                            style: OrbitalTextStyles.labelLg.copyWith(
                              fontSize: 14.0,
                              color: canAfford
                                  ? OrbitalColors.deepSpaceNavy
                                  : OrbitalColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. PAUSE OVERLAY
// =============================================================================

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.game,
    required this.storage,
  });

  final SpaceEscapeGame game;
  final LocalStorageService storage;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: OrbitalColors.deepSpaceNavy.withValues(alpha: 0.90),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OrbitalSpacing.sm,
            vertical: OrbitalSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  const Text('PAUSED', style: OrbitalTextStyles.displayLg),
                  const SizedBox(height: OrbitalSpacing.xs),
                  Text(
                    game.simulation.sectorTitle,
                    style: OrbitalTextStyles.labelSm.copyWith(
                      color: OrbitalColors.electricCyan,
                    ),
                  ),
                  const SizedBox(height: OrbitalSpacing.lg),
                  ChamferPrimaryButton(
                    label: 'RESUME',
                    onPressed: () {
                      game.audio.playButtonClick();
                      game.resumeRun();
                    },
                  ),
                  const SizedBox(height: OrbitalSpacing.sm),
                  ChamferSecondaryButton(
                    label: 'RESTART',
                    onPressed: () {
                      game.audio.playButtonClick();
                      game.startRun();
                    },
                  ),
                  const SizedBox(height: OrbitalSpacing.sm),
                  ChamferSecondaryButton(
                    label: 'MENU',
                    onPressed: () {
                      game.audio.playButtonClick();
                      game.returnToMainMenu();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 5. GAME OVER OVERLAY (With Mission Progress & Instant Hangar Upgrade Link!)
// =============================================================================

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.game,
    required this.storage,
  });

  final SpaceEscapeGame game;
  final LocalStorageService storage;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudTelemetry>(
      valueListenable: game.hudNotifier,
      builder: (BuildContext context, HudTelemetry hud, _) {
        final double contractFrac = hud.contractTarget > 0
            ? (hud.contractProgress / hud.contractTarget).clamp(0.0, 1.0)
            : 0.0;

        return ColoredBox(
          color: OrbitalColors.deepSpaceNavy.withValues(alpha: 0.90),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitalSpacing.sm,
                OrbitalSpacing.md,
                OrbitalSpacing.sm,
                OrbitalSpacing.xs,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Text(
                        'CAUGHT!',
                        style: OrbitalTextStyles.displayLg.copyWith(
                          color: OrbitalColors.signalCrimson,
                        ),
                      ),
                      const SizedBox(height: OrbitalSpacing.sm),
                      const Text(
                        'FINAL SCORE',
                        style: OrbitalTextStyles.labelSm,
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        OrbitalFormat.intWithCommas(hud.score),
                        style: OrbitalTextStyles.displayLg,
                      ),
                      const SizedBox(height: OrbitalSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Column(
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Text(
                                    'BEST',
                                    style: OrbitalTextStyles.labelSm,
                                  ),
                                  if (hud.isNewBestOnGameOver) ...<Widget>[
                                    const SizedBox(width: 6.0),
                                    Text(
                                      'NEW BEST',
                                      style:
                                          OrbitalTextStyles.labelSm.copyWith(
                                        color: OrbitalColors.warmAmberGold,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                OrbitalFormat.intWithCommas(storage.bestScore),
                                style: OrbitalTextStyles.headlineMd,
                              ),
                            ],
                          ),
                          const SizedBox(width: OrbitalSpacing.lg),
                          Column(
                            children: <Widget>[
                              const Text(
                                'SHARDS',
                                style: OrbitalTextStyles.labelSm,
                              ),
                              const SizedBox(height: 4.0),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const ShardDiamondIcon(size: 16.0),
                                  const SizedBox(width: 6.0),
                                  Text(
                                    '+${OrbitalFormat.intWithCommas(hud.runShards)}',
                                    style:
                                        OrbitalTextStyles.headlineMd.copyWith(
                                      color: OrbitalColors.warmAmberGold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: OrbitalSpacing.md),

                      // Active Mission Contract Progress Bar ("So close — retry!")
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 260.0),
                        child: Column(
                          children: <Widget>[
                            Text(
                              hud.contractTitle,
                              textAlign: TextAlign.center,
                              style: OrbitalTextStyles.labelSm.copyWith(
                                color: OrbitalColors.electricCyan,
                              ),
                            ),
                            const SizedBox(height: 6.0),
                            SizedBox(
                              width: double.infinity,
                              height: 4.0,
                              child: ColoredBox(
                                color: OrbitalColors.outline,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: contractFrac,
                                  child: const ColoredBox(
                                    color: OrbitalColors.warmAmberGold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              '${hud.contractProgress} / ${hud.contractTarget}',
                              style: OrbitalTextStyles.labelSm,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Action Stack: RETRY + HANGAR + MENU
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ChamferPrimaryButton(
                          label: 'RETRY',
                          onPressed: () {
                            game.audio.playButtonClick();
                            game.startRun();
                          },
                        ),
                        const SizedBox(height: OrbitalSpacing.xs),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: ChamferSecondaryButton(
                                label: 'HANGAR',
                                borderColor: OrbitalColors.warmAmberGold,
                                onPressed: () {
                                  game.audio.playButtonClick();
                                  game.openHangar();
                                },
                              ),
                            ),
                            const SizedBox(width: OrbitalSpacing.xs),
                            Expanded(
                              child: ChamferSecondaryButton(
                                label: 'MENU',
                                onPressed: () {
                                  game.audio.playButtonClick();
                                  game.returnToMainMenu();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// 6. FIELD GUIDE: 3D OBSTACLES & HAZARDS
// =============================================================================

class FieldGuideOverlay extends StatelessWidget {
  const FieldGuideOverlay({
    super.key,
    required this.game,
  });

  final SpaceEscapeGame game;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: OrbitalColors.deepSpaceNavy,
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitalSpacing.xs,
                OrbitalSpacing.sm,
                OrbitalSpacing.sm,
                OrbitalSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  OrbitalIconButton(
                    tooltip: 'Back to Menu',
                    onPressed: () {
                      game.audio.playButtonClick();
                      game.returnToMainMenu();
                    },
                    child: const BackArrowVectorIcon(),
                  ),
                  const SizedBox(width: OrbitalSpacing.xs),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '3D ORBITAL FIELD GUIDE',
                        style: OrbitalTextStyles.labelSm.copyWith(
                          color: OrbitalColors.electricCyan,
                        ),
                      ),
                      const Text(
                        'OBSTACLES & CATCHER',
                        style: OrbitalTextStyles.headlineMd,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitalSpacing.sm,
                ),
                children: const <Widget>[
                  _FieldGuide3DRow(
                    badge: 'CRIMSON · DODGE',
                    badgeColor: OrbitalColors.signalCrimson,
                    title: 'CRYSTAL METEORS',
                    description:
                        '3D crystal-studded space boulders. Dodge last-second for Close-Call bonuses!',
                    assetPath: 'assets/images/asteroid_3d_1.png',
                  ),
                  Divider(color: OrbitalColors.outline, height: 1.0),
                  _FieldGuide3DRow(
                    badge: 'CRIMSON · DODGE',
                    badgeColor: OrbitalColors.signalCrimson,
                    title: 'GYRO SATELLITES',
                    description:
                        'Spinning 3D orbital drones with wide cyan solar wings.',
                    assetPath: 'assets/images/satellite_3d.png',
                  ),
                  Divider(color: OrbitalColors.outline, height: 1.0),
                  _FieldGuide3DRow(
                    badge: 'CYAN / AMBER · TAP TO MATCH',
                    badgeColor: OrbitalColors.electricCyan,
                    title: 'PHASE-SHIFT GATES',
                    description:
                        'Tap anywhere to flip your 3D rocket between Cyan and Amber to surge through.',
                    assetPath: 'assets/images/runner_ship_amber.png',
                  ),
                  Divider(color: OrbitalColors.outline, height: 1.0),
                  _FieldGuide3DRow(
                    badge: 'LANE CHASER · OUTRUN',
                    badgeColor: OrbitalColors.warmAmberGold,
                    title: 'UFO CHOMPER BOT',
                    description:
                        'Follows right behind your back with twin 3D magnets! Collect Shards & Warp Cells to boost away.',
                    assetPath: 'assets/images/catcher_leviathan_3d.png',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbitalSpacing.sm,
                OrbitalSpacing.sm,
                OrbitalSpacing.sm,
                OrbitalSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280.0),
                child: ChamferPrimaryButton(
                  label: 'PLAY',
                  onPressed: () {
                    game.audio.playButtonClick();
                    game.startRun();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldGuide3DRow extends StatelessWidget {
  const _FieldGuide3DRow({
    required this.badge,
    required this.badgeColor,
    required this.title,
    required this.description,
    required this.assetPath,
  });

  final String badge;
  final Color badgeColor;
  final String title;
  final String description;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitalSpacing.sm),
      child: Row(
        children: <Widget>[
          ClipPath(
            clipper: const ChamferClipper(cut: 8.0),
            child: Container(
              width: 74.0,
              height: 74.0,
              color: OrbitalColors.surfaceContainer,
              padding: const EdgeInsets.all(6.0),
              child: Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(width: OrbitalSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  badge,
                  style: OrbitalTextStyles.labelSm.copyWith(color: badgeColor),
                ),
                const SizedBox(height: 2.0),
                Text(title, style: OrbitalTextStyles.labelLg),
                const SizedBox(height: 4.0),
                Text(description, style: OrbitalTextStyles.bodyMd),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 7. SETTINGS OVERLAY
// =============================================================================

class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({
    super.key,
    required this.game,
    required this.storage,
    required this.adMobService,
  });

  final SpaceEscapeGame game;
  final LocalStorageService storage;
  final AdMobService adMobService;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[storage, adMobService]),
      builder: (BuildContext context, _) {
        return ColoredBox(
          color: OrbitalColors.deepSpaceNavy,
          child: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OrbitalSpacing.xs,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.sm,
                    OrbitalSpacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      OrbitalIconButton(
                        tooltip: 'Back to Menu',
                        onPressed: () {
                          game.audio.playButtonClick();
                          game.returnToMainMenu();
                        },
                        child: const BackArrowVectorIcon(),
                      ),
                      const SizedBox(width: OrbitalSpacing.xs),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'SYSTEM',
                            style: OrbitalTextStyles.labelSm.copyWith(
                              color: OrbitalColors.electricCyan,
                            ),
                          ),
                          const Text(
                            'SETTINGS',
                            style: OrbitalTextStyles.headlineMd,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitalSpacing.sm,
                    ),
                    children: <Widget>[
                      _SettingsToggleRow(
                        label: 'SOUND EFFECTS',
                        subtitle: 'Cockpit clicks, shard chimes & hull impacts',
                        value: storage.soundEnabled,
                        onChanged: (bool val) async {
                          await storage.setSoundEnabled(val);
                          if (val) game.audio.playButtonClick();
                        },
                      ),
                      const Divider(color: OrbitalColors.outline, height: 1.0),
                      _SettingsToggleRow(
                        label: 'SYNTH MUSIC',
                        subtitle: 'Looping deep-space pulse soundtrack',
                        value: storage.musicEnabled,
                        onChanged: (bool val) async {
                          game.audio.playButtonClick();
                          await storage.setMusicEnabled(val);
                          await game.audio.syncBgmState(shouldPlay: val);
                        },
                      ),
                      const Divider(color: OrbitalColors.outline, height: 1.0),
                      _SettingsToggleRow(
                        label: 'TACTILE HAPTICS',
                        subtitle: 'Vibration feedback on phase-shift & hits',
                        value: storage.hapticsEnabled,
                        onChanged: (bool val) async {
                          await storage.setHapticsEnabled(val);
                          game.audio.playButtonClick();
                        },
                      ),
                      const Divider(color: OrbitalColors.outline, height: 1.0),
                      if (adMobService.isPrivacyOptionsRequired) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: OrbitalSpacing.md,
                          ),
                          child: ChamferSecondaryButton(
                            label: 'PRIVACY SETTINGS',
                            onPressed: () {
                              game.audio.playButtonClick();
                              adMobService.showPrivacyOptionsForm();
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitalSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: OrbitalTextStyles.labelLg),
                const SizedBox(height: 4.0),
                Text(subtitle, style: OrbitalTextStyles.bodyMd),
              ],
            ),
          ),
          const SizedBox(width: OrbitalSpacing.sm),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: ClipPath(
              clipper: const ChamferClipper(cut: 6.0),
              child: Container(
                width: 68.0,
                height: 36.0,
                color: value
                    ? OrbitalColors.electricCyan
                    : OrbitalColors.surfaceContainer,
                alignment: Alignment.center,
                child: Text(
                  value ? 'ON' : 'OFF',
                  style: OrbitalTextStyles.labelLg.copyWith(
                    fontSize: 13.0,
                    color: value
                        ? OrbitalColors.deepSpaceNavy
                        : OrbitalColors.onSurfaceMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
