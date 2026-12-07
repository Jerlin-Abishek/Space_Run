import 'package:flutter/material.dart';

/// Locked "Orbital Scrapyard" Design System tokens & tactile sci-fi UI primitives.
///
/// Strictly enforces:
/// - 4-color gameplay palette + Crisp Starlight & neutral outline/surface tokens
/// - Single geometric sans-serif typography scale (Bold 700 & Regular 400, tabular numerals)
/// - Strict 8-point spacing grid
/// - 45-degree chamfered buttons, frameless 44x44 icon targets, zero nested boxes, zero emojis
class OrbitalColors {
  OrbitalColors._();

  static const Color deepSpaceNavy = Color(0xFF0B1021);
  static const Color electricCyan = Color(0xFF22D3EE);
  static const Color warmAmberGold = Color(0xFFF59E0B);
  static const Color signalCrimson = Color(0xFFEF4444);
  static const Color crispStarlight = Color(0xFFF8FAFC);

  static const Color surface = Color(0xFF0B1021);
  static const Color surfaceContainer = Color(0xFF161B2C);
  static const Color onSurface = Color(0xFFF8FAFC);
  static const Color onSurfaceMuted = Color(0xFFA6AAC1);
  static const Color outline = Color(0xFF2B3042);
}

class OrbitalSpacing {
  OrbitalSpacing._();

  static const double xs = 8.0;
  static const double sm = 16.0;
  static const double md = 24.0;
  static const double lg = 32.0;
  static const double dockBuffer = 24.0;
  static const double adDockHeight = 60.0;
}

class OrbitalTextStyles {
  OrbitalTextStyles._();

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const TextStyle displayLg = TextStyle(
    fontSize: 40.0,
    height: 44.0 / 40.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: OrbitalColors.crispStarlight,
    fontFeatures: _tabular,
  );

  static const TextStyle displayLgMobile = TextStyle(
    fontSize: 32.0,
    height: 36.0 / 32.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    color: OrbitalColors.crispStarlight,
    fontFeatures: _tabular,
  );

  static const TextStyle headlineMd = TextStyle(
    fontSize: 24.0,
    height: 28.0 / 24.0,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.0,
    color: OrbitalColors.crispStarlight,
    fontFeatures: _tabular,
  );

  static const TextStyle labelLg = TextStyle(
    fontSize: 16.0,
    height: 20.0 / 16.0,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: OrbitalColors.crispStarlight,
    fontFeatures: _tabular,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 15.0,
    height: 22.0 / 15.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    color: OrbitalColors.onSurfaceMuted,
  );

  static const TextStyle labelSm = TextStyle(
    fontSize: 12.0,
    height: 16.0 / 12.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 1.5,
    color: OrbitalColors.onSurfaceMuted,
    fontFeatures: _tabular,
  );
}

class OrbitalFormat {
  OrbitalFormat._();

  /// Formats integers with comma thousands separators (`12,480`).
  static String intWithCommas(int value) {
    final String raw = value.abs().toString();
    final StringBuffer buffer = StringBuffer();
    if (value < 0) buffer.write('-');
    for (int i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(raw[i]);
    }
    return buffer.toString();
  }
}

/// 45-degree chamfered polygon path builder (`polygon(cut 0, 100% 0, 100% h-cut, ...)`).
Path buildChamferPath(Size size, {double cut = 10.0}) {
  return Path()
    ..moveTo(cut, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - cut)
    ..lineTo(size.width - cut, size.height)
    ..lineTo(0, size.height)
    ..lineTo(0, cut)
    ..close();
}

class ChamferClipper extends CustomClipper<Path> {
  const ChamferClipper({this.cut = 10.0});
  final double cut;

  @override
  Path getClip(Size size) => buildChamferPath(size, cut: cut);

  @override
  bool shouldReclip(covariant ChamferClipper oldClipper) =>
      oldClipper.cut != cut;
}

/// Primary Warm Amber Gold chamfered button (`PLAY`, `RETRY`, `RESUME`).
class ChamferPrimaryButton extends StatefulWidget {
  const ChamferPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.fillColor = OrbitalColors.warmAmberGold,
    this.textColor = OrbitalColors.deepSpaceNavy,
  });

  final String label;
  final VoidCallback onPressed;
  final Color fillColor;
  final Color textColor;

  @override
  State<ChamferPrimaryButton> createState() => _ChamferPrimaryButtonState();
}

class _ChamferPrimaryButtonState extends State<ChamferPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: ClipPath(
          clipper: const ChamferClipper(cut: 10.0),
          child: Container(
            height: 54.0,
            width: double.infinity,
            color: widget.fillColor,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: OrbitalSpacing.md),
            child: Text(
              widget.label.toUpperCase(),
              style: OrbitalTextStyles.labelLg.copyWith(
                color: widget.textColor,
                letterSpacing: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary Electric Cyan outlined chamfered button (`MENU`, `RESTART`, `HOW TO PLAY`).
class ChamferSecondaryButton extends StatefulWidget {
  const ChamferSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.borderColor = OrbitalColors.electricCyan,
  });

  final String label;
  final VoidCallback onPressed;
  final Color borderColor;

  @override
  State<ChamferSecondaryButton> createState() => _ChamferSecondaryButtonState();
}

class _ChamferSecondaryButtonState extends State<ChamferSecondaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: CustomPaint(
          painter: _ChamferOutlinePainter(
            borderColor: widget.borderColor,
            fillColor: OrbitalColors.deepSpaceNavy.withValues(alpha: 0.88),
          ),
          child: SizedBox(
            height: 52.0,
            width: double.infinity,
            child: Center(
              child: Text(
                widget.label.toUpperCase(),
                style: OrbitalTextStyles.labelLg.copyWith(
                  color: OrbitalColors.crispStarlight,
                  letterSpacing: 1.6,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChamferOutlinePainter extends CustomPainter {
  const _ChamferOutlinePainter({
    required this.borderColor,
    required this.fillColor,
  });

  final Color borderColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = buildChamferPath(size, cut: 10.0);
    final Paint fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = fillColor;
    final Paint strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = borderColor;
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _ChamferOutlinePainter oldDelegate) =>
      oldDelegate.borderColor != borderColor ||
      oldDelegate.fillColor != fillColor;
}

/// Frameless 44x44px tactile sci-fi icon button.
class OrbitalIconButton extends StatefulWidget {
  const OrbitalIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  State<OrbitalIconButton> createState() => _OrbitalIconButtonState();
}

class _OrbitalIconButtonState extends State<OrbitalIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _pressed ? 0.88 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: SizedBox(
            width: 44.0,
            height: 44.0,
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Crisp vector Energy Shard diamond icon (replaces emojis / image icons).
class ShardDiamondIcon extends StatelessWidget {
  const ShardDiamondIcon({
    super.key,
    this.size = 16.0,
    this.color = OrbitalColors.warmAmberGold,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ShardDiamondPainter(color),
    );
  }
}

class _ShardDiamondPainter extends CustomPainter {
  const _ShardDiamondPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path p = Path()
      ..moveTo(size.width * 0.5, size.height * 0.06)
      ..lineTo(size.width * 0.86, size.height * 0.5)
      ..lineTo(size.width * 0.5, size.height * 0.94)
      ..lineTo(size.width * 0.14, size.height * 0.5)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ShardDiamondPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp vector Pause two-bar icon.
class PauseBarsIcon extends StatelessWidget {
  const PauseBarsIcon({
    super.key,
    this.size = 22.0,
    this.color = OrbitalColors.crispStarlight,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PauseBarsPainter(color),
    );
  }
}

class _PauseBarsPainter extends CustomPainter {
  const _PauseBarsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final double w = size.width * 0.18;
    final double h = size.height * 0.68;
    final double top = (size.height - h) * 0.5;
    canvas.drawRect(Rect.fromLTWH(size.width * 0.24, top, w, h), paint);
    canvas.drawRect(Rect.fromLTWH(size.width * 0.58, top, w, h), paint);
  }

  @override
  bool shouldRepaint(covariant _PauseBarsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp vector Speaker Sound On/Off icon.
class SoundVectorIcon extends StatelessWidget {
  const SoundVectorIcon({
    super.key,
    required this.enabled,
    this.size = 22.0,
    this.color = OrbitalColors.crispStarlight,
  });

  final bool enabled;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SoundVectorPainter(enabled: enabled, color: color),
    );
  }
}

class _SoundVectorPainter extends CustomPainter {
  const _SoundVectorPainter({required this.enabled, required this.color});
  final bool enabled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = enabled ? color : OrbitalColors.onSurfaceMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.square;

    final Path horn = Path()
      ..moveTo(size.width * 0.46, size.height * 0.20)
      ..lineTo(size.width * 0.25, size.height * 0.38)
      ..lineTo(size.width * 0.10, size.height * 0.38)
      ..lineTo(size.width * 0.10, size.height * 0.62)
      ..lineTo(size.width * 0.25, size.height * 0.62)
      ..lineTo(size.width * 0.46, size.height * 0.80)
      ..close();
    canvas.drawPath(horn, stroke);

    if (enabled) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(size.width * 0.48, size.height * 0.5),
          width: size.width * 0.42,
          height: size.height * 0.42,
        ),
        -0.75,
        1.5,
        false,
        stroke,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(size.width * 0.48, size.height * 0.5),
          width: size.width * 0.72,
          height: size.height * 0.72,
        ),
        -0.75,
        1.5,
        false,
        stroke,
      );
    } else {
      final Paint muteStroke = Paint()
        ..color = OrbitalColors.signalCrimson
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawLine(
        Offset(size.width * 0.62, size.height * 0.36),
        Offset(size.width * 0.88, size.height * 0.64),
        muteStroke,
      );
      canvas.drawLine(
        Offset(size.width * 0.88, size.height * 0.36),
        Offset(size.width * 0.62, size.height * 0.64),
        muteStroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SoundVectorPainter oldDelegate) =>
      oldDelegate.enabled != enabled || oldDelegate.color != color;
}

/// Crisp vector Field Guide / Radar HUD icon.
class FieldGuideVectorIcon extends StatelessWidget {
  const FieldGuideVectorIcon({
    super.key,
    this.size = 22.0,
    this.color = OrbitalColors.crispStarlight,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FieldGuidePainter(color),
    );
  }
}

class _FieldGuidePainter extends CustomPainter {
  const _FieldGuidePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final Path frame = buildChamferPath(
      Size(size.width * 0.78, size.height * 0.78),
      cut: 4.0,
    ).shift(Offset(size.width * 0.11, size.height * 0.11));
    canvas.drawPath(frame, stroke);
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.36),
      Offset(size.width * 0.72, size.height * 0.36),
      stroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.52),
      Offset(size.width * 0.64, size.height * 0.52),
      stroke,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.68),
      Offset(size.width * 0.52, size.height * 0.68),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _FieldGuidePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp vector Settings Hex-Core icon.
class SettingsHexIcon extends StatelessWidget {
  const SettingsHexIcon({
    super.key,
    this.size = 22.0,
    this.color = OrbitalColors.crispStarlight,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SettingsHexPainter(color),
    );
  }
}

class _SettingsHexPainter extends CustomPainter {
  const _SettingsHexPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9;
    final Offset c = Offset(size.width * 0.5, size.height * 0.5);
    final double r = size.width * 0.40;
    final Path hex = Path()
      ..moveTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.5, c.dy + r * 0.866)
      ..lineTo(c.dx - r * 0.5, c.dy + r * 0.866)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.5, c.dy - r * 0.866)
      ..lineTo(c.dx + r * 0.5, c.dy - r * 0.866)
      ..close();
    canvas.drawPath(hex, stroke);
    canvas.drawCircle(c, size.width * 0.15, stroke);
  }

  @override
  bool shouldRepaint(covariant _SettingsHexPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp vector Back Arrow icon.
class BackArrowVectorIcon extends StatelessWidget {
  const BackArrowVectorIcon({
    super.key,
    this.size = 22.0,
    this.color = OrbitalColors.crispStarlight,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BackArrowPainter(color),
    );
  }
}

class _BackArrowPainter extends CustomPainter {
  const _BackArrowPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(size.width * 0.82, size.height * 0.5),
      Offset(size.width * 0.20, size.height * 0.5),
      stroke,
    );
    final Path head = Path()
      ..moveTo(size.width * 0.48, size.height * 0.22)
      ..lineTo(size.width * 0.20, size.height * 0.50)
      ..lineTo(size.width * 0.48, size.height * 0.78);
    canvas.drawPath(head, stroke);
  }

  @override
  bool shouldRepaint(covariant _BackArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

