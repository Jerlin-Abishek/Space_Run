import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'admob_stub.dart' if (dart.library.io) 'admob_mobile.dart';

/// Policy-safe, 100% offline-friendly Google AdMob & UMP Privacy manager.
///
/// Automatically uses native `google_mobile_ads` on Android/iOS and a clean
/// zero-dependency offline stub on Chrome / Edge web previews!
class AdMobService extends ChangeNotifier {
  static const String _productionAndroidBannerId =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/9214589741';

  final PlatformAdAdapter _adapter = createPlatformAdAdapter();

  bool get isSupported => _adapter.isSupported;
  bool get isSdkInitialized => _adapter.isSdkInitialized;
  bool get isPrivacyOptionsRequired => _adapter.isPrivacyOptionsRequired;

  String get bannerAdUnitId =>
      kReleaseMode ? _productionAndroidBannerId : _testAndroidBannerId;

  void initializeInBackground() {
    _adapter.initializeInBackground(notifyListeners);
  }

  Future<void> showPrivacyOptionsForm() async {
    await _adapter.showPrivacyOptionsForm(notifyListeners);
  }

  Widget buildAdaptiveBanner({
    required BuildContext context,
    required ValueChanged<double> onResolvedHeight,
    required Widget offlinePlaceholder,
  }) {
    return _adapter.buildAdaptiveBanner(
      context: context,
      adUnitId: bannerAdUnitId,
      onResolvedHeight: onResolvedHeight,
      offlinePlaceholder: offlinePlaceholder,
    );
  }
}
