import 'package:flutter/material.dart';

import '../services/admob_service.dart';
import '../theme/orbital_theme.dart';

/// Policy-safe, 100% offline-friendly Anchored Adaptive Banner Dock (Blueprint Section D).
///
/// Works seamlessly across Android/iOS (real AdMob Adaptive Banner) and
/// Chrome/Edge/Offline mode (`OFFLINE MODE READY` reserved dock with zero layout shift).
class SafeAdaptiveBannerDock extends StatefulWidget {
  const SafeAdaptiveBannerDock({
    super.key,
    required this.adMobService,
    required this.visible,
  });

  final AdMobService adMobService;
  final bool visible;

  @override
  State<SafeAdaptiveBannerDock> createState() => _SafeAdaptiveBannerDockState();
}

class _SafeAdaptiveBannerDockState extends State<SafeAdaptiveBannerDock> {
  double _resolvedHeight = OrbitalSpacing.adDockHeight;

  void _handleResolvedHeight(double height) {
    final double clamped = height.clamp(50.0, 90.0);
    if ((clamped - _resolvedHeight).abs() > 0.5 && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _resolvedHeight = clamped);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.adMobService,
      builder: (BuildContext context, _) {
        return Offstage(
          offstage: !widget.visible,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // 24dp non-clickable safety buffer between lowest button and ad top edge
              const IgnorePointer(
                child: SizedBox(
                  width: double.infinity,
                  height: OrbitalSpacing.dockBuffer,
                ),
              ),
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: OrbitalColors.deepSpaceNavy,
                  border: Border(
                    top: BorderSide(color: OrbitalColors.outline, width: 1.0),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    height: _resolvedHeight,
                    child: widget.adMobService.buildAdaptiveBanner(
                      context: context,
                      onResolvedHeight: _handleResolvedHeight,
                      offlinePlaceholder: const IgnorePointer(
                        child: Center(
                          child: Text(
                            'OFFLINE MODE READY',
                            style: OrbitalTextStyles.labelSm,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
