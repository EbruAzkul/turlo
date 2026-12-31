# Turlo: yayın ve gelir planı

Bu dosyadaki adımların hepsi senin hesaplarınla yapılır. Hesap açma, sözleşme onayı, banka bilgisi ve şifre adımlarını senin yerine kimse yapmamalı.

## 1. Şu anki durum
- `Turlo.apk` deneme sürümüdür. Reklamlar Google'ın **test** reklamlarıdır, para kazandırmaz.
- "Reklamları kaldır" düğmesi, ürün Play Console'da açılana kadar görünmez.

## 2. Play Console hesabı
1. https://play.google.com/console adresinden geliştirici hesabı aç (tek seferlik kayıt ücreti vardır, kimlik doğrulaması istenir).
2. Yeni kişisel hesaplarda yayından önce **en az 12 kişinin 14 gün aralıksız katıldığı kapalı test** zorunludur.
   Kaynak: https://support.google.com/googleplay/android-developer/answer/14151465
3. 12 yerine 15-20 kişi topla; biri çıkarsa süre bozulmasın.

## 3. AdMob hesabı ve kimlikler
1. https://admob.google.com adresinde hesap aç, uygulama olarak Turlo'yu ekle (Android).
2. İki reklam birimi oluştur: Geçiş reklamı, Ödüllü. Gizlilik ekranında görünecek iletişim adresini de aynı dosyadaki `contact` satırına yaz.
3. AdMob > Gizlilik ve mesajlaşma bölümünde Avrupa (GDPR) mesajını yayınla. Oyun bu izin formunu kendisi gösterir.
4. Kimlikleri yaz:
   - `lib/shop/ids.dart`: `_android` satırına üç kimlik, `testMode = false`
   - `android/app/src/main/AndroidManifest.xml`: `APPLICATION_ID` değerine uygulama kimliği (içinde `~` olan)
5. Web sitene `app-ads.txt` koy, içeriğini AdMob verir. Eksikse gelir düşebilir.
6. **Kendi gerçek reklamlarına asla tıklama, kimseden tıklamasını isteme.** AdMob hesabı kapanır.

## 4. "Reklamları kaldır" ürünü
Play Console > Para kazanma > Tek seferlik ürünler: ürün kimliği `remove_ads`. Fiyatı sen belirlersin; oyun fiyatı mağazadan okur.

## 5. İmza ve yükleme dosyası
1. İmza anahtarını üret (şifreyi sen belirle, dosyayı ve şifreyi iki ayrı yerde sakla):
   `keytool -genkey -v -keystore android/turlo.jks -keyalg RSA -keysize 2048 -validity 10000 -alias turlo`
2. `android/key.properties` dosyası oluştur:
   ```
   storeFile=turlo.jks
   storePassword=...
   keyAlias=turlo
   keyPassword=...
   ```
3. `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab` dosyasını Play Console'a yükle.
4. Her yeni yüklemede `pubspec.yaml` içindeki `version: 2.1.0+3` satırının sonundaki sayıyı artır.

Uygulama kimliği `com.turlo.turlo` ilk yüklemeden sonra **değiştirilemez**. Yayından önce "Turlo" adını marka sorgusunda da kontrol et; ben yalnız genel bir arama yaptım, bu adda bir oyun çıkmadı.

## 6. Mağaza formları
| Form | Cevap |
|---|---|
| Hedef kitle | 13 yaş ve üzeri (çocuklara yönelik değil) |
| Reklam içeriyor mu | Evet |
| Uygulama içi satın alma | Evet |
| Reklam kimliği (AD_ID) | Evet, reklam amacıyla |
| Veri güvenliği | Google Mobile Ads: yaklaşık konum (IP'den), cihaz kimliği, uygulama etkileşimi, tanılama verileri. Reklam, analiz ve sahtekârlık önleme için. Aktarımda şifreli. |
| Hesap | Yok. Oyun ilerlemesi telefonda durur. |
| Gizlilik politikası | `magaza/gizlilik.html` dosyasındaki [KÖŞELİ] yerleri doldurup bir web adresine koy |

Veri güvenliği cevaplarını göndermeden önce Google'ın güncel listesiyle karşılaştır: https://developers.google.com/admob/android/privacy/play-data-disclosure

Metinler `magaza/metin.md`, ikon `magaza/ikon-512.png`, üst görsel `magaza/one-cikan-1024x500.png`, ekran görüntüleri `magaza/ekran-*.png`.

## 7. Günde 100 dolar hesabı
Reklam kuralları (`lib/game/game.dart`, `AdRules`): sürekli alt reklam (banner) yok; bölüm arası reklam 15. bölümden sonra, en az 5 bölümde ve 4 dakikada bir; ödüllü reklam yalnız oyuncu isterse.

Varsayım: günlük oyuncu başına 3 bölüm arası, 1 ödüllü reklam. Bu sayılar tahmindir, gerçek veri gelince değişir.

| Oyuncular nerede | Oyuncu başına günlük | 100 dolar için günlük oyuncu |
|---|---|---|
| Türkiye | yaklaşık 0,006 $ | yaklaşık 17.000 |
| Karışık | yaklaşık 0,011-0,02 $ | yaklaşık 5.000-9.000 |
| ABD | yaklaşık 0,05 $ | yaklaşık 1.900 |

Kaynaklar: https://www.appadrevenue.com/guides/mobile-ad-ecpm-by-country (2024), https://www.revenuelab.fyi/blog/admob-ecpm-benchmarks-2026 (örnek değerler).

Bu yüzden oyun altı dilde hazırlandı: aynı oyuncu sayısı yurt dışında kat kat fazla kazandırır.

## 8. Yayından sonra: devam mı, tamam mı
| Ölçü | Zayıf | Umut verici |
|---|---|---|
| Ertesi gün dönen | %22 ve altı | %30 üstü |
| 7. gün dönen | %4 altı | %6-7 üstü |

Kaynak: https://gamedevreports.substack.com/p/gameanalytics-mobile-and-pc-game

1. Önce para harcamadan yayınla. TikTok, Reels ve Shorts için 10-15 saniyelik oynanış videoları çek; tek hamleyle başlayan zincirler ve son boş kenarla kurtulan bölümler en iyi malzemedir.
2. İlk 200-300 oyuncuda bu iki sayıya bak. "Zayıf" ise reklama para harcama; önce oyunu düzelt.
3. "Umut verici" ise az bütçeyle reklam dene. ABD'de bir yükleme kabaca 1,5-3 dolar, oyuncu başı kazanç bunun altında kalırsa durdur.

**Garanti yoktur.** Bu tür oyunların çoğu günde 100 dolara ulaşamaz. Bu plan şansı artırır, sonucu garanti etmez.
