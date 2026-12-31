import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ids.dart';

/// "Reklamları kaldır" satın alması. Mağaza yoksa `price` boş kalır ve düğme görünmez.
class Shop {
  static const _ch = MethodChannel('turlo/shop');
  final void Function() onRemoveAds;
  final price = ValueNotifier<String?>(null);
  Shop(this.onRemoveAds);

  static bool get _here => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> start() async {
    if (!_here) return;
    _ch.setMethodCallHandler((c) async {
      if (c.method == 'price') price.value = c.arguments as String?;
      if (c.method == 'owned') onRemoveAds();
    });
    await _call('start', Ids.removeAds);
  }

  /// Ödeme ekranı açıldıysa true.
  Future<bool> buy() => _call('buy');

  /// Eski satın alma bulunduysa true.
  Future<bool> restore() => _call('restore');

  Future<bool> _call(String m, [Object? a]) async {
    if (!_here) return false;
    try {
      return await _ch.invokeMethod<bool>(m, a) ?? false;
    } catch (e) {
      debugPrint('mağaza: $e');
      return false;
    }
  }
}
