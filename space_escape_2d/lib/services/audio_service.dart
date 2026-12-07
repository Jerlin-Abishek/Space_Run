import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'local_storage_service.dart';

/// Zero-stutter pooled audio & haptic controller optimized for both Web/Windows & Android.
///
/// Why this eliminates Windows/Chrome lag:
/// - Never creates fresh HTML5 `<audio>` DOM instances mid-flight (`FlameAudio.play` on Web
///   causes main-thread stalls when spammed during lane swipes or rapid pickups).
/// - Uses pre-allocated `AudioPool` instances with monotonic micro-cooldowns (`65-95ms`).
/// - Starts Web BGM only after the first user interaction to respect Chrome autoplay policy.
class GameAudioService {
  GameAudioService(this._storage);

  final LocalStorageService _storage;

  final List<AudioPool> _shardPools = <AudioPool>[];
  final Map<String, AudioPool> _sfxPools = <String, AudioPool>{};
  final Map<String, int> _lastPlayedMs = <String, int>{};
  final Stopwatch _clock = Stopwatch()..start();

  int _shardVariantCursor = 0;
  bool _initialized = false;
  bool _bgmPlaying = false;
  bool _userInteracted = false;

  static const List<String> _pooledClips = <String>[
    'lane_swipe.wav',
    'phase_shift.wav',
    'gate_pass.wav',
    'shield_up.wav',
    'warp_engage.wav',
    'hull_hit.wav',
    'close_call.wav',
    'button_click.wav',
    'game_over.wav',
  ];

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await FlameAudio.bgm.initialize();
      await FlameAudio.audioCache.loadAll(<String>[
        'shard_1.wav',
        'shard_2.wav',
        'shard_3.wav',
        ..._pooledClips,
        'bgm_space_loop.wav',
      ]);

      for (final String shardClip in <String>[
        'shard_1.wav',
        'shard_2.wav',
        'shard_3.wav',
      ]) {
        _shardPools.add(
          await FlameAudio.createPool(shardClip, minPlayers: 1, maxPlayers: 3),
        );
      }

      for (final String clip in _pooledClips) {
        _sfxPools[clip] = await FlameAudio.createPool(
          clip,
          minPlayers: 1,
          maxPlayers: 2,
        );
      }

      _initialized = true;
      // On Android/iOS start BGM immediately; on Chrome/Web wait for first click.
      if (!kIsWeb && _storage.musicEnabled) {
        await syncBgmState(shouldPlay: true);
      }
    } catch (_) {
      // Fail gracefully on headless test runners.
    }
  }

  /// Unlocks Web Audio BGM cleanly on first user tap/key press.
  void notifyUserInteraction() {
    if (_userInteracted) return;
    _userInteracted = true;
    if (_storage.musicEnabled && !_bgmPlaying) {
      unawaited(syncBgmState(shouldPlay: true));
    }
  }

  Future<void> syncBgmState({required bool shouldPlay}) async {
    if (!_initialized) return;
    if (kIsWeb && !_userInteracted && shouldPlay) return;
    try {
      if (shouldPlay && _storage.musicEnabled) {
        if (!_bgmPlaying) {
          _bgmPlaying = true;
          await FlameAudio.bgm.play('bgm_space_loop.wav', volume: 0.28);
        }
      } else {
        if (_bgmPlaying) {
          _bgmPlaying = false;
          await FlameAudio.bgm.stop();
        }
      }
    } catch (_) {
      _bgmPlaying = false;
    }
  }

  bool _allowAfterCooldown(String key, int minIntervalMs) {
    final int now = _clock.elapsedMilliseconds;
    final int prev = _lastPlayedMs[key] ?? -9999;
    if (now - prev < minIntervalMs) return false;
    _lastPlayedMs[key] = now;
    return true;
  }

  void playShardPickup() {
    if (!_storage.soundEnabled || !_initialized) return;
    if (!_allowAfterCooldown('shard', 55)) return;
    if (_shardPools.isNotEmpty) {
      final AudioPool pool =
          _shardPools[_shardVariantCursor % _shardPools.length];
      _shardVariantCursor++;
      unawaited(pool.start(volume: 0.48));
    }
  }

  void playLaneSwipe() {
    _playPooled('lane_swipe.wav', volume: 0.24, cooldownMs: 95);
  }

  void playPhaseShift() {
    _playPooled('phase_shift.wav', volume: 0.38, cooldownMs: 85);
    _lightHaptic();
  }

  void playGateMatch() {
    _playPooled('gate_pass.wav', volume: 0.58, cooldownMs: 90);
    _lightHaptic();
  }

  void playCloseCall() {
    _playPooled('close_call.wav', volume: 0.50, cooldownMs: 110);
    _lightHaptic();
  }

  void playShieldUp() {
    _playPooled('shield_up.wav', volume: 0.60, cooldownMs: 120);
    _mediumHaptic();
  }

  void playWarpEngage() {
    _playPooled('warp_engage.wav', volume: 0.68, cooldownMs: 200);
    _mediumHaptic();
  }

  void playHullHit() {
    _playPooled('hull_hit.wav', volume: 0.80, cooldownMs: 140);
    _heavyHaptic();
  }

  void playGameOver() {
    _playPooled('game_over.wav', volume: 0.78, cooldownMs: 300);
    _heavyHaptic();
  }

  void playButtonClick() {
    notifyUserInteraction();
    _playPooled('button_click.wav', volume: 0.45, cooldownMs: 65);
    if (_storage.hapticsEnabled && !kIsWeb) {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  void _playPooled(
    String clip, {
    required double volume,
    required int cooldownMs,
  }) {
    if (!_storage.soundEnabled || !_initialized) return;
    if (!_allowAfterCooldown(clip, cooldownMs)) return;
    final AudioPool? pool = _sfxPools[clip];
    if (pool != null) {
      unawaited(pool.start(volume: volume));
    }
  }

  void _lightHaptic() {
    if (_storage.hapticsEnabled && !kIsWeb) {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _mediumHaptic() {
    if (_storage.hapticsEnabled && !kIsWeb) {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  void _heavyHaptic() {
    if (_storage.hapticsEnabled && !kIsWeb) {
      unawaited(HapticFeedback.heavyImpact());
    }
  }

  Future<void> dispose() async {
    if (!_initialized) return;
    try {
      for (final AudioPool pool in _shardPools) {
        await pool.dispose();
      }
      _shardPools.clear();
      for (final AudioPool pool in _sfxPools.values) {
        await pool.dispose();
      }
      _sfxPools.clear();
      await FlameAudio.bgm.dispose();
    } catch (_) {}
  }
}
