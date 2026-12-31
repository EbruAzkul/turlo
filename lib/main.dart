import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio/sfx.dart';
import 'game/game.dart';
import 'shop/ads.dart';
import 'shop/shop.dart';
import 'ui/home.dart';
import 'ui/str.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Roboto'], await rootBundle.loadString('assets/font/roboto_license.txt'));
  });
  pickLang(ui.PlatformDispatcher.instance.locale);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(TurloApp(prefs: await SharedPreferences.getInstance(), ads: makeAds()));
}

Future<void> _askReview() async {
  try {
    if (!kIsWeb && await InAppReview.instance.isAvailable()) await InAppReview.instance.requestReview();
  } catch (e) {
    debugPrint('değerlendirme: $e');
  }
}

class TurloApp extends StatefulWidget {
  static const mainKey = 'kayit', backupKey = 'kayit_yedek', muteKey = 'sessiz';
  final SharedPreferences prefs;
  final Ads ads;
  final DateTime Function()? now;
  final Random? rng;
  const TurloApp({super.key, required this.prefs, required this.ads, this.now, this.rng});
  @override
  State<TurloApp> createState() => _TurloAppState();
}

class _TurloAppState extends State<TurloApp> with WidgetsBindingObserver {
  final sfx = Sfx();
  late final Game g = _load();
  late final Shop shop = Shop(() {
    if (!g.noAds) g.set(() => g.noAds = true);
  });
  Timer? _save;

  /// Son kayıt bozuksa bir önceki sağlam kayda döner.
  Game _load() {
    for (final k in [TurloApp.mainKey, TurloApp.backupKey]) {
      final raw = widget.prefs.getString(k);
      if (raw == null) continue;
      try {
        final g = Game(now: widget.now, rng: widget.rng)..decode(raw);
        if (k == TurloApp.mainKey) widget.prefs.setString(TurloApp.backupKey, raw);
        return g;
      } catch (_) {
        // Bozuk kayıt: sıradakini dene.
      }
    }
    return Game(now: widget.now, rng: widget.rng);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sfx.muted.value = widget.prefs.getBool(TurloApp.muteKey) ?? false;
    sfx.muted.addListener(() {
      widget.prefs.setBool(TurloApp.muteKey, sfx.muted.value);
      sfx.warm();
    });
    sfx.warm();
    g.onSave = () => _save ??= Timer(const Duration(milliseconds: 200), _flush);
    widget.ads.start().catchError((Object e) => debugPrint('reklam: $e'));
    shop.start();
  }

  void _flush() {
    _save?.cancel();
    _save = null;
    widget.prefs.setString(TurloApp.mainKey, g.encode());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Dönüşte gün değişmiş olabilir: günlük bulmaca yenilensin.
    s == AppLifecycleState.resumed ? setState(() {}) : _flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flush();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Turlo',
        debugShowCheckedModeBanner: false,
        // Telefonun yazı boyu çok büyütülmüşse düğmelerden taşmasın.
        builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: child!),
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B62E0)), fontFamily: 'Roboto', useMaterial3: true),
        home: HomeScreen(Kit(g, sfx, widget.ads, shop, _askReview)),
      );
}
