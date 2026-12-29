import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';

/// Google's official test ad units. They always work and never pay.
///
/// To earn money, pass your own AdMob units when building a release:
///   --dart-define=AD_BANNER=ca-app-pub-xxx/yyy
///   --dart-define=AD_FULLSCREEN=ca-app-pub-xxx/zzz
/// and put your AdMob *app* ID in AndroidManifest.xml. Debug builds always use
/// test ads, because tapping your own live ads can get an account closed.
abstract final class AdUnits {
  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  static const _banner = String.fromEnvironment('AD_BANNER');
  static const _full = String.fromEnvironment('AD_FULLSCREEN');

  static String get banner => !kDebugMode && _banner.isNotEmpty
      ? _banner
      : _ios
          ? 'ca-app-pub-3940256099942544/2435281174'
          : 'ca-app-pub-3940256099942544/9214589741';

  static String get fullScreen => !kDebugMode && _full.isNotEmpty
      ? _full
      : _ios
          ? 'ca-app-pub-3940256099942544/4411468910'
          : 'ca-app-pub-3940256099942544/1033173712';
}

abstract final class Ads {
  /// True once consent is settled and the ad system is running.
  static final ready = ValueNotifier(false);
  static InterstitialAd? _full;
  static bool _loading = false;
  static DateTime _last = DateTime.now();

  /// The admin can turn ads off for everyone in Settings.
  static bool get on => store.settings.b('adsOn', true);

  static Future<void> start() async {
    if (kIsWeb) return;
    try {
      final asked = Completer<void>();
      void finish() {
        if (!asked.isCompleted) asked.complete();
      }

      // Asks for consent only in countries where the law requires it.
      ConsentInformation.instance.requestConsentInfoUpdate(
          ConsentRequestParameters(),
          () => ConsentForm.loadAndShowConsentFormIfRequired((_) => finish()),
          (_) => finish());
      await asked.future;
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
      _loadFull();
    } catch (e) {
      debugPrint('Ads are not available: $e');
    }
  }

  static void _loadFull() {
    if (!ready.value || !on || _loading || _full != null) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdUnits.fullScreen,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _full = ad;
        },
        onAdFailedToLoad: (_) => _loading = false,
      ),
    );
  }

  /// Called after the user closes a file. Shows a full-screen ad only when
  /// enough minutes have passed, so repair work is not interrupted all day.
  static void maybeFullScreen() {
    if (!ready.value || !on) return;
    final wait = store.settings.n('adMinutes', 3).clamp(1, 1440);
    if (DateTime.now().difference(_last).inMinutes < wait) return;
    final ad = _full;
    if (ad == null) {
      _loadFull();
      return;
    }
    _full = null;
    _last = DateTime.now();
    void next(InterstitialAd ad) {
      ad.dispose();
      _loadFull();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: next,
      onAdFailedToShowFullScreenContent: (ad, _) => next(ad),
    );
    ad.show();
  }
}

/// A labelled banner. Takes no space until an ad has really loaded.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key, this.big = false});
  final bool big;

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Ads.ready.addListener(_load);
    store.addListener(_load);
    _load();
  }

  void _load() {
    if (!mounted) return;
    if (!Ads.on) {
      if (_ad != null) {
        _ad!.dispose();
        setState(() {
          _ad = null;
          _loaded = false;
        });
      }
      return;
    }
    if (!Ads.ready.value || _ad != null) return;
    _ad = BannerAd(
      adUnitId: AdUnits.banner,
      size: widget.big ? AdSize.mediumRectangle : AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted && ad == _ad) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    Ads.ready.removeListener(_load);
    store.removeListener(_load);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      bottom: !widget.big,
      child: Padding(
        padding: EdgeInsets.only(top: widget.big ? 26 : 8, bottom: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Ad', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          SizedBox(
              width: ad.size.width.toDouble(),
              height: ad.size.height.toDouble(),
              child: AdWidget(ad: ad)),
        ]),
      ),
    );
  }
}
