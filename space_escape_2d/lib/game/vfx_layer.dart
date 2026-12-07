import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../theme/orbital_theme.dart';

class _ParticleSlot {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double size = 4.0;
  double age = 0.0;
  double maxAge = 0.25;
  Color color = OrbitalColors.electricCyan;
}

class _ShockwaveSlot {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double maxRadius = 48.0;
  double age = 0.0;
  double maxAge = 0.28;
  Color color = OrbitalColors.electricCyan;
}

class _CalloutSlot {
  bool active = false;
  double x = 180.0;
  double y = 400.0;
  double age = 0.0;
  double maxAge = 0.90;
  final TextPainter painter = TextPainter(textDirection: TextDirection.ltr);
}

/// Zero-allocation, zero-per-frame-layout VFX layer (`priority: 30`).
///
/// Pre-lays out `TextPainter` ONCE in `spawnCallout` (never inside `render`)
/// and draws particles using a single static `_unitRect` to eliminate GC & Web lag.
class HighwayVfxLayer extends Component {
  HighwayVfxLayer() : super(priority: 30);

  static const Rect _unitRect = Rect.fromLTWH(-0.5, -0.5, 1.0, 1.0);

  final Random _rng = Random(77);

  final List<_ParticleSlot> _particles = List<_ParticleSlot>.generate(
    140,
    (_) => _ParticleSlot(),
    growable: false,
  );
  int _particleCursor = 0;

  final List<_ShockwaveSlot> _rings = List<_ShockwaveSlot>.generate(
    10,
    (_) => _ShockwaveSlot(),
    growable: false,
  );
  int _ringCursor = 0;

  final List<_CalloutSlot> _callouts = List<_CalloutSlot>.generate(
    8,
    (_) => _CalloutSlot(),
    growable: false,
  );
  int _calloutCursor = 0;

  final Paint _particlePaint = Paint()..style = PaintingStyle.fill;
  final Paint _ringPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;

  void clearAll() {
    for (final _ParticleSlot p in _particles) {
      p.active = false;
    }
    for (final _ShockwaveSlot r in _rings) {
      r.active = false;
    }
    for (final _CalloutSlot c in _callouts) {
      c.active = false;
    }
  }

  void spawnThrusterPair({
    required double shipX,
    required double shipY,
    required Color color,
    required bool overdrive,
  }) {
    for (int side = -1; side <= 1; side += 2) {
      final _ParticleSlot slot = _particles[_particleCursor];
      _particleCursor = (_particleCursor + 1) % _particles.length;
      slot.active = true;
      slot.x = shipX + (side * 12.0) + (_rng.nextDouble() * 2.4 - 1.2);
      slot.y = shipY + 28.0;
      slot.vx = (_rng.nextDouble() * 14.0 - 7.0);
      slot.vy = overdrive
          ? 210.0 + _rng.nextDouble() * 65.0
          : 115.0 + _rng.nextDouble() * 35.0;
      slot.size = overdrive ? 5.2 : 3.8;
      slot.age = 0.0;
      slot.maxAge = 0.22;
      slot.color = color;
    }
  }

  void spawnBurst({
    required double x,
    required double y,
    required Color color,
    int count = 8,
    double speed = 130.0,
    double particleSize = 4.6,
  }) {
    for (int i = 0; i < count; i++) {
      final _ParticleSlot slot = _particles[_particleCursor];
      _particleCursor = (_particleCursor + 1) % _particles.length;
      final double angle = (2.0 * pi * i / count) + (_rng.nextDouble() * 0.45);
      final double spd = speed * (0.55 + _rng.nextDouble() * 0.60);
      slot.active = true;
      slot.x = x;
      slot.y = y;
      slot.vx = cos(angle) * spd;
      slot.vy = sin(angle) * spd;
      slot.size = particleSize;
      slot.age = 0.0;
      slot.maxAge = 0.28;
      slot.color = color;
    }
  }

  void spawnShockwave({
    required double x,
    required double y,
    required Color color,
    double maxRadius = 54.0,
    double duration = 0.26,
  }) {
    final _ShockwaveSlot ring = _rings[_ringCursor];
    _ringCursor = (_ringCursor + 1) % _rings.length;
    ring.active = true;
    ring.x = x;
    ring.y = y;
    ring.maxRadius = maxRadius;
    ring.age = 0.0;
    ring.maxAge = duration;
    ring.color = color;
  }

  void spawnCallout({
    required double x,
    required double y,
    required String text,
    required Color color,
    double duration = 0.95,
  }) {
    final _CalloutSlot slot = _callouts[_calloutCursor];
    _calloutCursor = (_calloutCursor + 1) % _callouts.length;
    slot.active = true;
    slot.x = x.clamp(80.0, 280.0);
    slot.y = y;
    slot.age = 0.0;
    slot.maxAge = duration;

    // Layout ONCE on spawn (zero per-frame paragraph layout overhead!).
    slot.painter.text = TextSpan(
      text: text,
      style: TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: color,
      ),
    );
    slot.painter.layout();
  }

  @override
  void update(double dt) {
    final double clampedDt = dt.clamp(0.0, 0.04);

    for (int i = 0; i < _particles.length; i++) {
      final _ParticleSlot p = _particles[i];
      if (!p.active) continue;
      p.age += clampedDt;
      if (p.age >= p.maxAge) {
        p.active = false;
        continue;
      }
      p.x += p.vx * clampedDt;
      p.y += p.vy * clampedDt;
    }

    for (int i = 0; i < _rings.length; i++) {
      final _ShockwaveSlot r = _rings[i];
      if (!r.active) continue;
      r.age += clampedDt;
      if (r.age >= r.maxAge) {
        r.active = false;
      }
    }

    for (int i = 0; i < _callouts.length; i++) {
      final _CalloutSlot c = _callouts[i];
      if (!c.active) continue;
      c.age += clampedDt;
      c.y -= 32.0 * clampedDt;
      if (c.age >= c.maxAge) {
        c.active = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < _particles.length; i++) {
      final _ParticleSlot p = _particles[i];
      if (!p.active) continue;
      final double lifeLeft = (1.0 - (p.age / p.maxAge)).clamp(0.0, 1.0);
      final double currentSize = p.size * lifeLeft;
      if (currentSize <= 0.2) continue;
      _particlePaint.color = p.color.withValues(alpha: lifeLeft * 0.88);
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.scale(currentSize, currentSize);
      canvas.drawRect(_unitRect, _particlePaint);
      canvas.restore();
    }

    for (int i = 0; i < _rings.length; i++) {
      final _ShockwaveSlot r = _rings[i];
      if (!r.active) continue;
      final double progress = (r.age / r.maxAge).clamp(0.0, 1.0);
      final double radius = 12.0 + (r.maxRadius - 12.0) * progress;
      _ringPaint
        ..color = r.color.withValues(alpha: (1.0 - progress) * 0.85)
        ..strokeWidth = 2.4 * (1.0 - progress * 0.55);
      canvas.drawCircle(Offset(r.x, r.y), radius, _ringPaint);
    }

    for (int i = 0; i < _callouts.length; i++) {
      final _CalloutSlot c = _callouts[i];
      if (!c.active) continue;
      c.painter.paint(
        canvas,
        Offset(c.x - c.painter.width * 0.5, c.y),
      );
    }
  }
}
