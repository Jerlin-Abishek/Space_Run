import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../simulation/highway_constants.dart';
import '../simulation/runner_simulation.dart';
import '../simulation/wave_spawner.dart';
import '../theme/orbital_theme.dart';

/// Shared container holding pre-decoded 2x-supersampled 3D PBR Sprite textures.
class Orbital3DSprites {
  Sprite? planetHorizon;
  Sprite? runnerCyan;
  Sprite? runnerAmber;
  Sprite? asteroid1;
  Sprite? asteroid2;
  Sprite? satellite;
  Sprite? leviathanHead; // Now holds the cute 3D UFO Chomper Bot body!
  Sprite? tentacleNode; // Now holds the cute 3D Horseshoe Magnet Grabber Claw!
  Sprite? shard;
  Sprite? shieldOrb;
  Sprite? warpCell;
  Sprite? pylonCyan;
  Sprite? pylonAmber;

  bool get isReady => runnerCyan != null && leviathanHead != null;
}

class _Star3D {
  double x = 0.0;
  double y = 0.0;
  double depth = 0.5;
  Color color = OrbitalColors.crispStarlight;
}

/// Clean, distraction-free 3D Orbital Space Backdrop (`priority: 0`).
///
/// Keeps the front playfield deep, calm, and high-contrast so incoming 3D meteors,
/// gyro-satellites, laser gates, and crystal shards pop with crystal clarity!
class OrbitalBackdropLayer extends Component {
  OrbitalBackdropLayer({
    required this.simulation,
    required this.sprites,
  }) : super(priority: 0) {
    final Random rng = Random(2026);
    for (int i = 0; i < _stars.length; i++) {
      final _Star3D s = _stars[i];
      s.x = rng.nextDouble() * HighwayConstants.viewportWidth;
      s.y = rng.nextDouble() * HighwayConstants.viewportHeight;
      s.depth = 0.22 + rng.nextDouble() * 0.78;
      if (i % 9 == 0) {
        s.color = OrbitalColors.electricCyan;
      } else if (i % 15 == 0) {
        s.color = OrbitalColors.warmAmberGold;
      } else {
        s.color = OrbitalColors.crispStarlight;
      }
    }
  }

  static const Rect _unitRect = Rect.fromLTWH(-0.5, -0.5, 1.0, 1.0);

  final RunnerSimulation simulation;
  final Orbital3DSprites sprites;

  final List<_Star3D> _stars = List<_Star3D>.generate(
    52,
    (_) => _Star3D(),
    growable: false,
  );

  double _orbitTime = 0.0;

  final Vector2 _planetPos = Vector2(0.0, -34.0);
  final Vector2 _planetSize = Vector2(360.0, 220.0);
  final Paint _smoothPlanetPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..color = const Color(0xCCFFFFFF);

  final Paint _starPaint = Paint()..style = PaintingStyle.fill;
  final Paint _railPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  @override
  void update(double dt) {
    final double clampedDt = dt.clamp(0.0, 0.04);
    _orbitTime += clampedDt;

    final double speed = (simulation.isRunning && !simulation.isPaused)
        ? simulation.effectiveScrollSpeed
        : 95.0;

    _planetPos.y = -36.0 + sin(_orbitTime * 0.30) * 5.0;

    for (int i = 0; i < _stars.length; i++) {
      final _Star3D s = _stars[i];
      s.y += speed * (0.14 + s.depth * 0.44) * clampedDt;
      if (s.y > HighwayConstants.viewportHeight + 12.0) {
        s.y -= HighwayConstants.viewportHeight + 20.0;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    // 1. Subtle 3D Curved Planet Horizon high in orbit (never distracts front lane reads)
    final Sprite? planet = sprites.planetHorizon;
    if (planet != null) {
      planet.render(
        canvas,
        position: _planetPos,
        size: _planetSize,
        overridePaint: _smoothPlanetPaint,
      );
    }

    // 2. Crisp Multi-Depth Twinkling 3D Stars
    final bool warp = simulation.isOverdriveActive;
    for (int i = 0; i < _stars.length; i++) {
      final _Star3D s = _stars[i];
      final double w = 1.0 + s.depth * 1.3;
      final double h = warp ? (9.0 + s.depth * 20.0) : w;
      _starPaint.color = s.color.withValues(alpha: 0.24 + s.depth * 0.52);
      canvas.save();
      canvas.translate(s.x, s.y);
      canvas.scale(w, h);
      canvas.drawRect(_unitRect, _starPaint);
      canvas.restore();
    }

    // 3. Ultra-clean, quiet 3-lane guide lines (zero clutter under incoming 3D models!)
    _railPaint.color = OrbitalColors.electricCyan.withValues(
      alpha: warp ? 0.24 : 0.11,
    );
    canvas.drawLine(const Offset(120, 64), const Offset(120, 800), _railPaint);
    canvas.drawLine(const Offset(240, 64), const Offset(240, 800), _railPaint);
  }
}

/// High-definition 3D Front Elements Renderer (`priority: 10`) using bilinear
/// mipmap filtering (`FilterQuality.medium`) and clear color-coded 3D depth rings.
class HighwayHazardLayer extends Component {
  HighwayHazardLayer({
    required this.simulation,
    required this.sprites,
  }) : super(priority: 10);

  static const Rect _beamGlowRect = Rect.fromLTWH(-52.0, -12.0, 104.0, 24.0);
  static const Rect _fallbackBox = Rect.fromLTWH(-20.0, -20.0, 40.0, 40.0);

  final RunnerSimulation simulation;
  final Orbital3DSprites sprites;
  double _animTime = 0.0;

  final Vector2 _drawPos = Vector2.zero();
  final Vector2 _drawSize = Vector2.zero();

  /// Crucial quality fix: Flame defaults to `FilterQuality.none` (pixelated)!
  /// `FilterQuality.medium` activates smooth bilinear + mipmap filtering on all 3D models!
  final Paint _hqSpritePaint = Paint()..filterQuality = FilterQuality.medium;

  final Paint _shadowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final Paint _beamPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void update(double dt) {
    _animTime += dt.clamp(0.0, 0.04);
  }

  double _perspectiveScaleForY(double y) {
    final double t = ((y + 72.0) / 640.0).clamp(0.0, 1.10);
    return 0.80 + 0.22 * t;
  }

  @override
  void render(Canvas canvas) {
    _renderPersonalBestHorizonLine(canvas);

    final List<ActiveHighwayEntity> list = simulation.entities;
    for (int i = 0; i < list.length; i++) {
      final ActiveHighwayEntity e = list[i];
      if (!e.active) continue;

      final double pScale = _perspectiveScaleForY(e.y);

      switch (e.kind) {
        case SpawnEntityKind.asteroid:
          _renderCrystalMeteor3D(canvas, e, pScale);
          break;
        case SpawnEntityKind.satellite:
          _renderGyroSatellite3D(canvas, e, pScale);
          break;
        case SpawnEntityKind.laserGateCyan:
          _renderLaserGate3D(
            canvas,
            e,
            pScale,
            OrbitalColors.electricCyan,
            sprites.pylonCyan,
          );
          break;
        case SpawnEntityKind.laserGateAmber:
          _renderLaserGate3D(
            canvas,
            e,
            pScale,
            OrbitalColors.warmAmberGold,
            sprites.pylonAmber,
          );
          break;
        case SpawnEntityKind.energyShard:
          _renderStarGemShard3D(canvas, e, pScale);
          break;
        case SpawnEntityKind.gravityShield:
          _renderOrbPickup3D(
            canvas,
            e,
            pScale,
            sprites.shieldOrb,
            OrbitalColors.electricCyan,
            spin: true,
          );
          break;
        case SpawnEntityKind.warpCell:
          _renderOrbPickup3D(
            canvas,
            e,
            pScale,
            sprites.warpCell,
            OrbitalColors.warmAmberGold,
            spin: false,
          );
          break;
      }
    }
  }

  void _renderPersonalBestHorizonLine(Canvas canvas) {
    if (!simulation.isRunning ||
        simulation.passedPersonalBestThisRun ||
        simulation.previousBestScoreTarget < 100) {
      return;
    }
    final int remaining = simulation.previousBestScoreTarget - simulation.score;
    if (remaining <= 0 || remaining > 180) return;

    final double lineY =
        HighwayConstants.playerY - (remaining / 180.0) * 480.0;
    _beamPaint
      ..color = OrbitalColors.warmAmberGold.withValues(alpha: 0.70)
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(14, lineY), Offset(346, lineY), _beamPaint);
  }

  void _renderCrystalMeteor3D(
    Canvas canvas,
    ActiveHighwayEntity e,
    double pScale,
  ) {
    final Sprite? spr = e.id.isEven ? sprites.asteroid1 : sprites.asteroid2;
    final double sz = 68.0 * pScale;

    canvas.save();
    canvas.translate(e.x, e.y);

    // 3D drop-shadow + crisp subtle danger ring so lane occupancy is 100% unmistakable
    _shadowPaint.color = OrbitalColors.deepSpaceNavy.withValues(alpha: 0.60);
    canvas.drawCircle(
      Offset(5.0 * pScale, 8.0 * pScale),
      sz * 0.40,
      _shadowPaint,
    );
    _ringPaint.color = OrbitalColors.signalCrimson.withValues(alpha: 0.34);
    canvas.drawCircle(Offset.zero, sz * 0.47, _ringPaint);

    canvas.rotate(e.rotation);
    if (spr != null) {
      _drawPos.setValues(-sz * 0.5, -sz * 0.5);
      _drawSize.setValues(sz, sz);
      spr.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _glowPaint.color = OrbitalColors.signalCrimson;
      canvas.drawRect(_fallbackBox, _glowPaint);
    }
    canvas.restore();
  }

  void _renderGyroSatellite3D(
    Canvas canvas,
    ActiveHighwayEntity e,
    double pScale,
  ) {
    final Sprite? spr = sprites.satellite;
    final double w = 88.0 * pScale;
    final double h = 70.0 * pScale;

    canvas.save();
    canvas.translate(e.x, e.y);

    _shadowPaint.color = OrbitalColors.deepSpaceNavy.withValues(alpha: 0.55);
    canvas.drawCircle(
      Offset(5.0 * pScale, 8.0 * pScale),
      h * 0.38,
      _shadowPaint,
    );
    _ringPaint.color = OrbitalColors.signalCrimson.withValues(alpha: 0.28);
    canvas.drawCircle(Offset.zero, w * 0.43, _ringPaint);

    canvas.rotate(e.rotation * 0.65);
    if (spr != null) {
      _drawPos.setValues(-w * 0.5, -h * 0.5);
      _drawSize.setValues(w, h);
      spr.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _glowPaint.color = OrbitalColors.signalCrimson;
      canvas.drawRect(_fallbackBox, _glowPaint);
    }
    canvas.restore();
  }

  void _renderLaserGate3D(
    Canvas canvas,
    ActiveHighwayEntity e,
    double pScale,
    Color beamColor,
    Sprite? pylonSprite,
  ) {
    final double pulse = 0.78 + 0.22 * sin(_animTime * 10.0 + e.id);
    final double alphaFactor = e.resolved ? 0.25 : 1.0;

    canvas.save();
    canvas.translate(e.x, e.y);
    canvas.scale(pScale, pScale);

    // High-clarity 3D cylindrical energy tube between glossy white/colored 3D pods
    _glowPaint.color = beamColor.withValues(alpha: 0.25 * pulse * alphaFactor);
    canvas.drawRect(_beamGlowRect, _glowPaint);

    _beamPaint
      ..color = beamColor.withValues(alpha: 0.96 * alphaFactor)
      ..strokeWidth = 7.0;
    canvas.drawLine(const Offset(-45, 0), const Offset(45, 0), _beamPaint);

    _beamPaint
      ..color = OrbitalColors.crispStarlight
          .withValues(alpha: 0.95 * pulse * alphaFactor)
      ..strokeWidth = 2.6;
    canvas.drawLine(const Offset(-45, -0.8), const Offset(45, -0.8), _beamPaint);

    if (pylonSprite != null) {
      _drawSize.setValues(22.0, 34.0);
      _drawPos.setValues(-58.0, -17.0);
      pylonSprite.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
      _drawPos.setValues(36.0, -17.0);
      pylonSprite.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    }

    canvas.restore();
  }

  void _renderStarGemShard3D(
    Canvas canvas,
    ActiveHighwayEntity e,
    double pScale,
  ) {
    final Sprite? spr = sprites.shard;
    final double sz = 38.0 * pScale;
    final double spinScaleX =
        0.80 + 0.20 * sin(_animTime * 5.6 + e.id * 0.65).abs();
    final double floatY = sin(_animTime * 4.5 + e.id) * 2.5;

    canvas.save();
    canvas.translate(e.x, e.y + floatY);
    canvas.scale(spinScaleX, 1.0);

    if (spr != null) {
      _drawPos.setValues(-sz * 0.5, -sz * 0.5);
      _drawSize.setValues(sz, sz);
      spr.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _glowPaint.color = OrbitalColors.warmAmberGold;
      canvas.drawCircle(Offset.zero, 10.0, _glowPaint);
    }
    canvas.restore();
  }

  void _renderOrbPickup3D(
    Canvas canvas,
    ActiveHighwayEntity e,
    double pScale,
    Sprite? spr,
    Color haloColor, {
    required bool spin,
  }) {
    final double sz = 48.0 * pScale;
    final double pulse = 0.85 + 0.15 * sin(_animTime * 7.0);

    canvas.save();
    canvas.translate(e.x, e.y);

    _glowPaint.color = haloColor.withValues(alpha: 0.26 * pulse);
    canvas.drawCircle(Offset.zero, sz * 0.56, _glowPaint);

    if (spin) {
      canvas.rotate(_animTime * 1.4);
    }
    if (spr != null) {
      _drawPos.setValues(-sz * 0.5, -sz * 0.5);
      _drawSize.setValues(sz, sz);
      spr.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _glowPaint.color = haloColor;
      canvas.drawCircle(Offset.zero, 16.0, _glowPaint);
    }
    canvas.restore();
  }
}

/// Renders the Pearlescent 3D Hero Starfighter AND the Kid-Friendly Single-Lane
/// 3D "UFO Chomper Bot" that chases right behind the player's back!
class PlayerAndLeviathanLayer extends Component {
  PlayerAndLeviathanLayer({
    required this.simulation,
    required this.sprites,
  }) : super(priority: 20);

  final RunnerSimulation simulation;
  final Orbital3DSprites sprites;
  double _time = 0.0;

  final Vector2 _drawPos = Vector2.zero();
  final Vector2 _drawSize = Vector2.zero();
  final Paint _hqSpritePaint = Paint()..filterQuality = FilterQuality.medium;

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  @override
  void update(double dt) {
    _time += dt.clamp(0.0, 0.04);
  }

  @override
  void render(Canvas canvas) {
    _renderSingleLaneChomperBot3D(canvas);
    _renderStarfighter3D(canvas);
  }

  void _renderStarfighter3D(Canvas canvas) {
    final bool attractMode = !simulation.isRunning && !simulation.isGameOver;
    final double shipX =
        attractMode ? 180.0 + sin(_time * 1.5) * 18.0 : simulation.playerX;
    final double shipY = attractMode
        ? 415.0 + cos(_time * 2.1) * 7.0
        : HighwayConstants.playerY;
    final double bank =
        attractMode ? cos(_time * 1.5) * 0.10 : simulation.bankAngle;

    final Color auraColor = simulation.phase == ShipPhase.cyan
        ? OrbitalColors.electricCyan
        : OrbitalColors.warmAmberGold;
    final bool hitFlashing = simulation.hitFlashTimer > 0.0;

    // 3D Projected Flight Shadow
    _fillPaint.color = OrbitalColors.deepSpaceNavy.withValues(alpha: 0.60);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(shipX + 8.0 - bank * 18.0, shipY + 18.0),
        width: 48.0,
        height: 36.0,
      ),
      _fillPaint,
    );

    canvas.save();
    canvas.translate(shipX, shipY);

    _fillPaint.color = (hitFlashing ? OrbitalColors.signalCrimson : auraColor)
        .withValues(alpha: simulation.isOverdriveActive ? 0.30 : 0.16);
    canvas.drawCircle(
      Offset.zero,
      simulation.isOverdriveActive ? 44.0 : 32.0,
      _fillPaint,
    );

    if (simulation.isOverdriveActive) {
      _strokePaint.color = OrbitalColors.warmAmberGold.withValues(alpha: 0.88);
      canvas.drawArc(
        const Rect.fromLTWH(-42, -46, 84, 84),
        -pi * 0.82,
        pi * 0.64,
        false,
        _strokePaint,
      );
    }

    // 3D Wing-Roll Foreshortening
    canvas.rotate(bank);
    final double rollCompressionX = cos(bank * 1.45).clamp(0.76, 1.0);
    canvas.scale(rollCompressionX, 1.0);

    final double flameLen = simulation.isOverdriveActive
        ? 22.0 + sin(_time * 38.0).abs() * 10.0
        : 12.0 + sin(_time * 28.0).abs() * 6.0;
    _fillPaint.color = auraColor;
    canvas.drawOval(Rect.fromLTWH(-15.5, 25.0, 6.5, flameLen), _fillPaint);
    canvas.drawOval(Rect.fromLTWH(9.0, 25.0, 6.5, flameLen), _fillPaint);
    _fillPaint.color = OrbitalColors.crispStarlight;
    canvas.drawOval(
      Rect.fromLTWH(-14.0, 25.0, 3.5, flameLen * 0.55),
      _fillPaint,
    );
    canvas.drawOval(
      Rect.fromLTWH(10.5, 25.0, 3.5, flameLen * 0.55),
      _fillPaint,
    );

    final Sprite? shipSprite = simulation.phase == ShipPhase.cyan
        ? sprites.runnerCyan
        : sprites.runnerAmber;
    const double shipSize = 78.0;
    if (shipSprite != null) {
      _drawPos.setValues(-shipSize * 0.5, -shipSize * 0.5);
      _drawSize.setValues(shipSize, shipSize);
      shipSprite.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _fillPaint.color = auraColor;
      canvas.drawCircle(Offset.zero, 20.0, _fillPaint);
    }

    if (hitFlashing) {
      _fillPaint.color = OrbitalColors.signalCrimson.withValues(alpha: 0.50);
      canvas.drawCircle(Offset.zero, 28.0, _fillPaint);
    }

    canvas.restore();

    if (simulation.hasGravityShield) {
      final Sprite? shieldSpr = sprites.shieldOrb;
      canvas.save();
      canvas.translate(shipX, shipY);
      canvas.rotate(_time * 0.9);
      if (shieldSpr != null) {
        _drawPos.setValues(-44.0, -44.0);
        _drawSize.setValues(88.0, 88.0);
        shieldSpr.render(
          canvas,
          position: _drawPos,
          size: _drawSize,
          overridePaint: _hqSpritePaint,
        );
      } else {
        _strokePaint.color = OrbitalColors.electricCyan;
        canvas.drawCircle(Offset.zero, 38.0, _strokePaint);
      }
      canvas.restore();
    }
  }

  /// Playful, Kid-Friendly Single-Lane 3D "UFO Chomper Bot" Pursuit Renderer!
  ///
  /// Fits strictly inside 1 lane (~82px wide) and actively banks left/right directly
  /// behind the player's tail (`catcherX`), waving its twin 3D Horseshoe Magnet Claws!
  void _renderSingleLaneChomperBot3D(Canvas canvas) {
    final bool attractMode = !simulation.isRunning && !simulation.isGameOver;
    final double dist = attractMode ? 62.0 : simulation.chaseDistance;
    final double proximity = (1.0 - (dist / 100.0)).clamp(0.0, 1.0);

    // Chases directly behind the player's lane! (Other 2 lanes remain 100% open!)
    final double botX = attractMode
        ? 180.0 + sin(_time * 1.5 - 0.35) * 18.0
        : simulation.catcherX;

    // Distance behind player's tail (playerY = 536):
    // Safe (dist=100) -> hovers visibly at y=724; Close (dist=20) -> y=608 right on your tail!
    final double baseTrailY = attractMode
        ? 556.0 + sin(_time * 2.4) * 6.0
        : (728.0 - proximity * 144.0) + sin(_time * 5.2) * 3.5;

    final double wobbleSpin = simulation.catcherWobbleTimer > 0.0
        ? sin(_time * 28.0) * 0.35 * (simulation.catcherWobbleTimer / 0.65)
        : 0.0;
    final double botBank =
        (attractMode ? cos(_time * 1.5 - 0.35) * 0.09 : simulation.catcherBank) +
            wobbleSpin;

    // 1. 3D Hover Drop-Shadow underneath the UFO Chomper Bot
    _fillPaint.color = OrbitalColors.deepSpaceNavy.withValues(alpha: 0.58);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(botX + 6.0, baseTrailY + 18.0),
        width: 68.0,
        height: 40.0,
      ),
      _fillPaint,
    );

    canvas.save();
    canvas.translate(botX, baseTrailY);
    canvas.rotate(botBank);

    // Subtle localized magnetic tractor-beam cone aimed forward at the player's tail when close!
    if (proximity > 0.25 && !attractMode) {
      final double beamPulse = 0.55 + 0.45 * sin(_time * 12.0);
      _strokePaint
        ..color = OrbitalColors.electricCyan.withValues(
          alpha: proximity * 0.35 * beamPulse,
        )
        ..strokeWidth = 2.0;
      canvas.drawArc(
        const Rect.fromLTWH(-28, -56, 56, 40),
        -pi * 0.85,
        pi * 0.70,
        false,
        _strokePaint,
      );
    }

    // 2. Twin Articulated 3D Horseshoe Magnet Grabber Claws (Left & Right shoulders!)
    final Sprite? magnetSpr = sprites.tentacleNode;
    final double grabSpeed = 4.5 + proximity * 7.5;
    final double grabReach = 4.0 + proximity * 10.0;
    final double pinchAngle =
        0.22 + sin(_time * grabSpeed) * (0.14 + proximity * 0.16);

    for (int side = -1; side <= 1; side += 2) {
      canvas.save();
      canvas.translate(
        side * 37.0,
        -10.0 - sin(_time * grabSpeed + (side > 0 ? 1.2 : 0.0)).abs() * grabReach,
      );
      // Tilt magnet claws inward playfully toward the rocket's tail!
      canvas.rotate(-side * pinchAngle);
      if (magnetSpr != null) {
        _drawPos.setValues(-16.0, -24.0);
        _drawSize.setValues(32.0, 38.0);
        magnetSpr.render(
          canvas,
          position: _drawPos,
          size: _drawSize,
          overridePaint: _hqSpritePaint,
        );
      }
      canvas.restore();
    }

    // 3. Cute Twin Rear Cyan Hover-Jet Plumes
    final double jetLen = 9.0 + proximity * 8.0 + sin(_time * 26.0).abs() * 5.0;
    _fillPaint.color = OrbitalColors.electricCyan;
    canvas.drawOval(Rect.fromLTWH(-18.5, 28.0, 7.0, jetLen), _fillPaint);
    canvas.drawOval(Rect.fromLTWH(11.5, 28.0, 7.0, jetLen), _fillPaint);

    // 4. Main 3D Candy-Gloss UFO Chomper Bot Body (~82px wide — strictly 1 single lane!)
    final Sprite? ufoSpr = sprites.leviathanHead;
    if (ufoSpr != null) {
      _drawPos.setValues(-42.0, -37.0);
      _drawSize.setValues(84.0, 74.0);
      ufoSpr.render(
        canvas,
        position: _drawPos,
        size: _drawSize,
        overridePaint: _hqSpritePaint,
      );
    } else {
      _fillPaint.color = OrbitalColors.signalCrimson;
      canvas.drawCircle(Offset.zero, 28.0, _fillPaint);
    }

    canvas.restore();
  }
}
