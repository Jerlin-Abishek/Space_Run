import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'admob_stub.dart';
export 'admob_stub.dart' show PlatformAdAdapter;

PlatformAdAdapter createPlatformAdAdapter() => _MobileAdMobAdapter();

class _MobileAdMobAdapter extends PlatformAdAdapter {
  bool _supported = false;
  bool _initialized = false;
  bool _privacyRequired = false;

  @override
  bool get isSupported => _supported;

  @override
  bool get isSdkInitialized => _initialized;

  @override
  bool get isPrivacyOptionsRequired => _privacyRequired;

  @override
  void initializeInBackground(VoidCallback onChanged) {
    _supported = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!_supported) return;

    final ConsentRequestParameters params = ConsentRequestParameters();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        ConsentForm.loadAndShowConsentFormIfRequired((FormError? _) async {
          await _refreshPrivacy(onChanged);
          _initSdk(onChanged);
        });
      },
      (FormError _) {
        _initSdk(onChanged);
      },
    );
  }

  void _initSdk(VoidCallback onChanged) {
    if (_initialized) return;
    _initialized = true;
    unawaited(
      MobileAds.instance.initialize().then((_) {
        onChanged();
      }).catchError((Object _) {}),
    );
  }

  Future<void> _refreshPrivacy(VoidCallback onChanged) async {
    try {
      final PrivacyOptionsRequirementStatus status = await ConsentInformation
          .instance
          .getPrivacyOptionsRequirementStatus();
      _privacyRequired = status == PrivacyOptionsRequirementStatus.required;
      onChanged();
    } catch (_) {}
  }

  @override
  Future<void> showPrivacyOptionsForm(VoidCallback onChanged) async {
    if (!_supported) return;
    ConsentForm.showPrivacyOptionsForm((FormError? _) {
      unawaited(_refreshPrivacy(onChanged));
    });
  }

  @override
  Widget buildAdaptiveBanner({
    required BuildContext context,
    required String adUnitId,
    required ValueChanged<double> onResolvedHeight,
    required Widget offlinePlaceholder,
  }) {
    if (!_supported || !_initialized) {
      return offlinePlaceholder;
    }
    return _MobileBannerHost(
      adUnitId: adUnitId,
      onResolvedHeight: onResolvedHeight,
      offlinePlaceholder: offlinePlaceholder,
    );
  }
}

class _MobileBannerHost extends StatefulWidget {
  const _MobileBannerHost({
    required this.adUnitId,
    required this.onResolvedHeight,
    required this.offlinePlaceholder,
  });

  final String adUnitId;
  final ValueChanged<double> onResolvedHeight;
  final Widget offlinePlaceholder;

  @override
  State<_MobileBannerHost> createState() => _MobileBannerHostState();
}

class _MobileBannerHostState extends State<_MobileBannerHost> {
  BannerAd? _bannerAd;
  bool _loadingAttempted = false;
  int? _lastLoadedWidth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoad();
  }

  Future<void> _maybeLoad() async {
    final int width = MediaQuery.sizeOf(context).width.truncate();
    if (width <= 0) return;
    if (_loadingAttempted && _lastLoadedWidth == width && _bannerAd != null) {
      return;
    }
    _loadingAttempted = true;
    _lastLoadedWidth = width;

    final AnchoredAdaptiveBannerAdSize? adaptive =
        await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted) return;

    final AdSize resolvedSize =
        (adaptive != null && adaptive.height <= 70) ? adaptive : AdSize.banner;
    widget.onResolvedHeight(resolvedSize.height.toDouble());

    _bannerAd?.dispose();
    _bannerAd = null;

    final BannerAd ad = BannerAd(
      size: resolvedSize,
      adUnitId: widget.adUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad loadedAd) {
          if (!mounted) {
            loadedAd.dispose();
            return;
          }
          setState(() {
            _bannerAd = loadedAd as BannerAd;
          });
        },
        onAdFailedToLoad: (Ad failedAd, LoadAdError error) {
          failedAd.dispose();
          if (mounted) {
            setState(() {
              _bannerAd = null;
            });
          }
        },
      ),
    );
    await ad.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BannerAd? ad = _bannerAd;
    if (ad == null) return widget.offlinePlaceholder;
    return Center(
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

