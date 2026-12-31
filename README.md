# Turlo

Vagonların bir resmin dört kenarına yerleştirildiği sıra bulmacası (Flutter, Android). Vagon baktığı kenardan gördüğü kendi rengini toplar; dolarsa gider, dolmazsa o kenarı kilitler. Dört kenar da kilitlenirse bölüm biter.

- `lib/game/`: kurallar (`round.dart`), resimler (`pics.dart`), bölüm üretimi (`level.dart`), kayıt ve reklam kuralları (`game.dart`)
- `lib/art/`, `lib/ui/`: çizim ve ekranlar; altı dil `lib/ui/str.dart` içinde
- `lib/shop/`: reklam ve satın alma; kimlikler `ids.dart`

Çalıştırma (Flutter 3.35 ile yazıldı): `flutter pub get`, sonra `flutter run`

Sınama: `flutter test`

`lib/game/picks.dart` elle değiştirilmez. Resimler ya da üretim kuralları değişirse zorluk yeniden ölçülerek üretilir:
`flutter test tool/pick_test.dart`. Sonuç `flutter test tool/tune_test.dart` ile görülür.
Yalnız birkaç bölüm için: `flutter test tool/pick_test.dart --dart-define=ONLY=10,24`.

Yayın adımları: `YAYIN.md`
