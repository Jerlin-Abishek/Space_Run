import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/space_escape_game.dart';
import 'services/admob_service.dart';
import 'services/audio_service.dart';
import 'services/local_storage_service.dart';
import 'theme/orbital_theme.dart';
import 'ui/ad_banner_dock.dart';
import 'ui/overlays.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: OrbitalColors.deepSpaceNavy,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final LocalStorageService storage = LocalStorageService();
  await storage.initialize();

  final GameAudioService audio = GameAudioService(storage);
  unawaited(audio.initialize());

  final AdMobService adMob = AdMobService();
  adMob.initializeInBackground();

  runApp(
    SpaceEscapeApp(
      storage: storage,
      audio: audio,
      adMob: adMob,
    ),
  );
}

class SpaceEscapeApp extends StatefulWidget {
  const SpaceEscapeApp({
    super.key,
    required this.storage,
    required this.audio,
    required this.adMob,
  });

  final LocalStorageService storage;
  final GameAudioService audio;
  final AdMobService adMob;

  @override
  State<SpaceEscapeApp> createState() => _SpaceEscapeAppState();
}

class _SpaceEscapeAppState extends State<SpaceEscapeApp>
    with WidgetsBindingObserver {
  late final SpaceEscapeGame _game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = SpaceEscapeGame(
      storage: widget.storage,
      audio: widget.audio,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_game.screenNotifier.value == ActiveOverlayScreen.playingHud) {
        _game.pauseRun();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(widget.audio.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Space Escape',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: OrbitalColors.deepSpaceNavy,
      ),
      home: Scaffold(
        backgroundColor: OrbitalColors.deepSpaceNavy,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460.0),
            child: ValueListenableBuilder<ActiveOverlayScreen>(
              valueListenable: _game.screenNotifier,
              builder: (
                BuildContext context,
                ActiveOverlayScreen activeScreen,
                _,
              ) {
                final bool showBottomAdDock =
                    activeScreen == ActiveOverlayScreen.mainMenu ||
                    activeScreen == ActiveOverlayScreen.gameOver;

                return Column(
                  children: <Widget>[
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          // RepaintBoundary isolates the 60 FPS Flame canvas from Flutter HUD updates
                          RepaintBoundary(
                            child: GameWidget<SpaceEscapeGame>(game: _game),
                          ),
                          RepaintBoundary(
                            child: _buildScreenOverlay(activeScreen),
                          ),
                        ],
                      ),
                    ),
                    SafeAdaptiveBannerDock(
                      adMobService: widget.adMob,
                      visible: showBottomAdDock,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScreenOverlay(ActiveOverlayScreen screen) {
    switch (screen) {
      case ActiveOverlayScreen.mainMenu:
        return MainMenuOverlay(
          game: _game,
          storage: widget.storage,
        );
      case ActiveOverlayScreen.playingHud:
        return ActiveGameplayHud(game: _game);
      case ActiveOverlayScreen.paused:
        return PauseOverlay(
          game: _game,
          storage: widget.storage,
        );
      case ActiveOverlayScreen.gameOver:
        return GameOverOverlay(
          game: _game,
          storage: widget.storage,
        );
      case ActiveOverlayScreen.hangar:
        return HangarOverlay(
          game: _game,
          storage: widget.storage,
        );
      case ActiveOverlayScreen.fieldGuide:
        return FieldGuideOverlay(game: _game);
      case ActiveOverlayScreen.settings:
        return SettingsOverlay(
          game: _game,
          storage: widget.storage,
          adMobService: widget.adMob,
        );
    }
  }
}
