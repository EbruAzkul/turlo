/// ---------------------------------------------------------------------------
/// GELİR AYARLARI: yayından önce yalnız bu dosya ve AndroidManifest.xml'deki
/// AdMob uygulama kimliği değişir. Şu an Google'ın herkese açık TEST kimlikleri
/// yazılıdır: test reklamı gösterir, para kazandırmaz.
/// ---------------------------------------------------------------------------
class Ids {
  static const testMode = true;

  // AdMob > Uygulamalar > Reklam birimleri sayfasından alınan kimlikler.
  static const _android = ('GECIS_KIMLIGI', 'ODULLU_KIMLIGI');

  static const _testAndroid = ('ca-app-pub-3940256099942544/1033173712', 'ca-app-pub-3940256099942544/5224354917');

  static (String, String) get _now => testMode ? _testAndroid : _android;
  static String get interstitial => _now.$1;
  static String get rewarded => _now.$2;

  /// Play Console > Tek seferlik ürünler bölümünde aynı kimlikle açılır.
  static const removeAds = 'remove_ads';

  /// Oyundaki gizlilik ekranının altında görünen iletişim adresi. Yayından önce doldur.
  static const contact = '';
}
