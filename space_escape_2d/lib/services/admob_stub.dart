import 'package:flutter/widgets.dart';

/// Web-safe stub when `dart:io` is unavailable (Chrome / Edge desktop preview).
/// Real AdMob + UMP SDK is loaded automatically on Android/iOS via `admob_mobile.dart`.
abstract class PlatformAdAdapter {
  bool get isSupported => false;
  bool get isSdkInitialized => false;
  bool get isPrivacyOptionsRequired => false;

  void initializeInBackground(VoidCallback onChanged) {}

  Future<void> showPrivacyOptionsForm(VoidCallback onChanged) async {}

  Widget buildAdaptiveBanner({
    required BuildContext context,
    required String adUnitId,
    required ValueChanged<double> onResolvedHeight,
    required Widget offlinePlaceholder,
  }) {
    return offlinePlaceholder;
  }

  void dispose() {}
}

PlatformAdAdapter createPlatformAdAdapter() => _WebStubAdAdapter();

class _WebStubAdAdapter extends PlatformAdAdapter {}

