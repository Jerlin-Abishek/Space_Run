import 'package:flutter_test/flutter_test.dart';
import 'package:space_escape_2d/main.dart';
import 'package:space_escape_2d/services/admob_service.dart';
import 'package:space_escape_2d/services/audio_service.dart';
import 'package:space_escape_2d/services/local_storage_service.dart';

void main() {
  testWidgets(
      'Renders Main Menu, opens Hangar Bay, and starts 3D orbital flight cleanly',
      (WidgetTester tester) async {
    final LocalStorageService storage = LocalStorageService();
    final GameAudioService audio = GameAudioService(storage);
    final AdMobService adMob = AdMobService();

    await tester.pumpWidget(
      SpaceEscapeApp(
        storage: storage,
        audio: audio,
        adMob: adMob,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('SPACE ESCAPE'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('STARFIGHTER HANGAR'), findsOneWidget);
    expect(find.text('OFFLINE MODE READY'), findsOneWidget);

    // Open Starfighter Hangar and launch flight from Hangar
    await tester.tap(find.text('STARFIGHTER HANGAR'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('HANGAR BAY'), findsOneWidget);
    expect(find.text('OVERDRIVE REACTOR'), findsOneWidget);

    await tester.tap(find.text('LAUNCH FLIGHT'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('PHASE: CYAN'), findsOneWidget);
    expect(find.text('OFFLINE MODE READY'), findsNothing);
  });
}
