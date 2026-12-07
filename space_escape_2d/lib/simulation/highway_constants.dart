/// Core logical coordinates and balanced speed constants for Space Escape 2D.
///
/// Locked to a 360x800 virtual viewport with 3 discrete lanes at x = 60, 180, 300.
class HighwayConstants {
  HighwayConstants._();

  static const double viewportWidth = 360.0;
  static const double viewportHeight = 800.0;

  static const int laneCount = 3;
  static const double laneWidth = 120.0;
  static const List<double> laneCenters = <double>[60.0, 180.0, 300.0];

  /// Vertical Y coordinate of the starfighter center on the 360x800 highway.
  /// Positioned at y=536 so the 3D Chomper Bot has a clear chase runway directly behind!
  static const double playerY = 536.0;

  /// Spawn line above the top orbital horizon and recycle line below bottom edge.
  static const double spawnY = -72.0;
  static const double recycleY = 864.0;

  /// Visual dimensions vs forgiving hitbox dimensions (20% smaller than wingtips).
  static const double entityVisualSize = 56.0;
  static const double playerHitHalfHeight = 20.0;
  static const double obstacleHitHalfHeight = 21.0;
  static const double gateHitHalfHeight = 14.0;
  static const double pickupHitHalfHeight = 22.0;

  /// Controls & smooth 3D roll banking feel.
  static const double laneSwitchDuration = 0.14;
  static const double swipeThresholdUnits = 24.0;
  static const double maxBankAngleRadians = 0.24;

  /// Fair procedural wave-spawning parameters (Blueprint Section C).
  static const double thumbReactionTime = 0.25;
  static const double safetyClearance = 40.0;

  /// Balanced, readable scroll speed curve (px/s on the 360x800 logical canvas).
  /// Ramps smoothly over 140 seconds of flight so gameplay feels fluid, never frantic.
  static const double minScrollSpeed = 215.0;
  static const double maxScrollSpeed = 435.0;
  static const double speedRampDurationSeconds = 140.0;
  static const double overdriveBonusSpeed = 95.0;

  /// Cosmic Leviathan proximity tension ("The Gravity Chase").
  static const double maxChaseDistance = 100.0;
  static const double hitChasePenalty = 36.0;
  static const double shardChasePushback = 3.5;
  static const double gateMatchPushback = 9.0;
  static const double closeCallPushback = 6.0;
  static const double warpCellPushback = 52.0;

  /// Overdrive Warp gauge & base duration.
  static const int shardsForOverdrive = 22;
  static const double overdriveDuration = 4.0;

  /// Juice / tactile timers.
  static const double hitstopDuration = 0.045;
  static const double hitFlashDuration = 0.12;
  static const double cameraShakeDuration = 0.20;
  static const double postHitGraceDuration = 0.65;

  /// Calculates the minimum safe vertical gap (px) between consecutive obstacle waves
  /// based on current scroll speed and required lane switches (1 or 2 lanes).
  static double minSafeVerticalGap({
    required double scrollSpeed,
    required int requiredLaneSwitches,
  }) {
    final int clampedSwitches = requiredLaneSwitches.clamp(1, 2);
    final double totalMoveWindow =
        thumbReactionTime + (laneSwitchDuration * clampedSwitches);
    return (totalMoveWindow * scrollSpeed) + entityVisualSize + safetyClearance;
  }
}
