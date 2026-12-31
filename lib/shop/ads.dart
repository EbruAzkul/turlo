import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ids.dart';

/// Oyunun reklamdan bildiği her şey. Reklam yoksa oyun aynen sürer.
abstract class Ads {
  final ready = ValueNotifier(false);
  Future<void> start() async {}

  /// Ödül hak edildiyse true, yarıda kapatıldıysa false, reklam açılamadıysa null.
  Future<bool?> rewarded();
  Future<bool> interstitial();

  /// Avrupa'da izin tercihini değiştirme düğmesi gösterilmeli mi?
  bool get hasPrivacy => false;
  Future<void> privacy() async {}
}

/// Web denemesi ve testler için: reklam varmış gibi davranır.
class DemoAds extends Ads {
  int full = 0, prizes = 0;
  bool grant = true;
  DemoAds() {
    ready.value = true;
  }
  @override
  Future<bool?> rewarded() async {
    if (grant) prizes++;
    return grant;
  }

  @override
  Future<bool> interstitial() async {
    full++;
    return true;
  }
}

class AdMobAds extends Ads {
  RewardedAd? _reward;
  InterstitialAd? _full;
  bool _started = false, _privacy = false;
  int _rFail = 0, _iFail = 0;

  /// Google bir saatten eski reklamı göstermez; 50 dakikada yenilenir.
  static const _fresh = Duration(minutes: 50);
  Timer? _rOld, _iOld;

  @override
  bool get hasPrivacy => _privacy;

  @override
  Future<void> start() async {
    // Önce izin (UMP), sonra reklam: Avrupa'daki zorunlu sıra budur.
    // Oyun internetsiz açıldıysa bağlantı gelene kadar arada bir yeniden sorulur.
    for (var wait = 20; !_started; wait = wait < 160 ? wait * 2 : 300) {
      try {
        await _consent();
        if (await _begin()) return;
      } catch (e) {
        debugPrint('reklam: $e');
      }
      await Future<void>.delayed(Duration(seconds: wait));
    }
  }

  Future<void> _consent() async {
    final done = Completer<void>();
    void finish() => done.isCompleted ? null : done.complete();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => finish()),
      (_) => finish(),
    );
    await done.future;
  }

  Future<bool> _begin() async {
    if (_started) return true;
    if (!await ConsentInformation.instance.canRequestAds()) return false;
    _started = true;
    _privacy = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;
    await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg));
    await MobileAds.instance.initialize();
    _loadReward();
    _loadFull();
    return true;
  }

  @override
  Future<void> privacy() async => ConsentForm.showPrivacyOptionsForm((_) {});

  /// Yüklenemeyen reklam artan aralıklarla yeniden denenir.
  Duration _wait(int n) => Duration(seconds: 15 * (1 << (n > 5 ? 5 : n)));

  void _loadReward() => RewardedAd.load(
        adUnitId: Ids.rewarded,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (a) {
          _rFail = 0;
          _reward = a;
          ready.value = true;
          _rOld = Timer(_fresh, () {
            _reward?.dispose();
            _reward = null;
            ready.value = false;
            _loadReward();
          });
        }, onAdFailedToLoad: (_) => Timer(_wait(_rFail++), _loadReward)),
      );

  void _loadFull() => InterstitialAd.load(
        adUnitId: Ids.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (a) {
          _iFail = 0;
          _full = a;
          _iOld = Timer(_fresh, () {
            _full?.dispose();
            _full = null;
            _loadFull();
          });
        }, onAdFailedToLoad: (_) => Timer(_wait(_iFail++), _loadFull)),
      );

  FullScreenContentCallback<T> _end<T extends Ad>(void Function(bool shown) f) => FullScreenContentCallback<T>(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          f(true);
        },
        onAdFailedToShowFullScreenContent: (a, _) {
          a.dispose();
          f(false);
        },
      );

  /// Reklamı açar. Kapanma haberi gelmezse oyuna dönülünce sonuç yine verilir; oyun kilitli kalmaz.
  Future<bool> _open(Future<void> Function() show, Completer<bool> out, bool Function() result, void Function() reload) async {
    void end(bool v) {
      if (out.isCompleted) return;
      out.complete(v);
      reload();
    }

    final back = AppLifecycleListener(onResume: () => Timer(const Duration(seconds: 2), () => end(result())));
    try {
      await show();
    } catch (e) {
      debugPrint('reklam açılamadı: $e');
      end(false);
    }
    final v = await out.future;
    back.dispose();
    return v;
  }

  @override
  Future<bool?> rewarded() async {
    final a = _reward;
    if (a == null) return null;
    _rOld?.cancel();
    _reward = null;
    ready.value = false;
    final out = Completer<bool>();
    var won = false;
    var shown = true;
    a.fullScreenContentCallback = _end((s) {
      shown = s;
      if (out.isCompleted) return;
      out.complete(won);
      _loadReward();
    });
    final got = await _open(() => a.show(onUserEarnedReward: (_, _) => won = true), out, () => won, _loadReward);
    return got || shown ? got : null;
  }

  @override
  Future<bool> interstitial() async {
    final a = _full;
    if (a == null) return false;
    _iOld?.cancel();
    _full = null;
    final out = Completer<bool>();
    a.fullScreenContentCallback = _end((s) {
      if (out.isCompleted) return;
      out.complete(s);
      _loadFull();
    });
    return _open(a.show, out, () => true, _loadFull);
  }

}

Ads makeAds() => kIsWeb ? DemoAds() : AdMobAds();
