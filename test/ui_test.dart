import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:turlo/audio/sfx.dart';
import 'package:turlo/game/game.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/round.dart';
import 'package:turlo/main.dart';
import 'package:turlo/shop/ads.dart';
import 'package:turlo/ui/play.dart';
import 'package:turlo/ui/str.dart';

DateTime clock = DateTime(2026, 12, 29, 10);
const phones = [Size(320, 568), Size(360, 640), Size(412, 915), Size(800, 1280), Size(1000, 460)];
late DemoAds ads;

void screen(WidgetTester t, Size s) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = s;
  addTearDown(t.view.reset);
}

Finder lab(String s) => find.byWidgetPredicate((w) => w is Semantics && (w.properties.label ?? '').startsWith(s));
PlayScreenState st(WidgetTester t) => t.state<PlayScreenState>(find.byType(PlayScreen));

Future<void> run(WidgetTester t, [double sec = .5]) async {
  for (var i = 0; i < sec * 20; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Ekran geçişi bitene kadar bekler; süresi Flutter sürümüne göre değişir (3.35: 300 ms, 3.47: 450 ms).
Future<void> page(WidgetTester t) => run(t, 1);

Future<SharedPreferences> app(WidgetTester t, {Map<String, Object> saved = const {}, Size size = const Size(390, 844)}) async {
  screen(t, size);
  SharedPreferences.setMockInitialValues({'sessiz': true, ...saved});
  final p = await SharedPreferences.getInstance();
  await t.pumpWidget(TurloApp(prefs: p, ads: ads, now: () => clock, rng: Random(4)));
  await run(t);
  return p;
}

Widget screenOf(Game g, [int? day]) => MaterialApp(theme: ThemeData(fontFamily: 'Roboto'), home: PlayScreen(g: g, sfx: Sfx()..muted.value = true, ads: ads, day: day));

Future<Game> play(WidgetTester t, void Function(Game) setup, {Size size = const Size(390, 844), int? day}) async {
  screen(t, size);
  final g = Game(rng: Random(2), now: () => clock);
  setup(g);
  await t.pumpWidget(screenOf(g, day));
  await run(t, 1);
  return g;
}

Offset origin(WidgetTester t) => t.getTopLeft(find.descendant(of: find.byType(PlayScreen), matching: find.byType(LayoutBuilder)).first);
Future<void> touch(WidgetTester t, int id) => t.tapAt(origin(t) + st(t).place(id));

/// Vagonu parmakla kenara sürükler; parmak vagonun biraz altındadır.
Future<void> dragTo(WidgetTester t, int id, int side) async {
  final s = st(t), g = await t.startGesture(origin(t) + s.place(id)), to = origin(t) + s.lay.spot(side) + Offset(0, s.lay.pod * .8);
  await t.pump(const Duration(milliseconds: 16));
  for (var i = 1; i <= 4; i++) {
    await g.moveTo(Offset.lerp(origin(t) + s.place(id), to, i / 4)!);
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.moveTo(to);
  await t.pump(const Duration(milliseconds: 16));
  await g.up();
  await t.pump(const Duration(milliseconds: 16));
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 200 && st(t).playing; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
  await run(t, .3);
}

/// Bilinen çözümü parmakla oynar.
Future<void> solve(WidgetTester t, {bool touching = true}) async {
  final s = st(t);
  for (final (id, side) in s.r.l.sol) {
    touching ? await dragTo(t, id, side) : s.go(id, side);
    await settle(t);
  }
  await run(t, 2.5);
}

/// Kilitlenene kadar kötü oynar.
void jam(Round r) {
  for (var seed = 0; seed < 300; seed++) {
    final c = Round(r.l), rng = Random(seed);
    while (!c.stuck && !c.won) {
      c.send(c.ready.toList()[rng.nextInt(c.ready.length)], c.free.toList()[rng.nextInt(c.free.length)]);
    }
    if (c.won || c.free.isNotEmpty) continue;
    c.log.forEach(r.play);
    return;
  }
  fail('kilitlenme bulunamadı');
}

class _SlowAds extends DemoAds {
  final Completer<bool> c;
  _SlowAds(this.c);
  @override
  Future<bool> interstitial() => c.future;
}

class _DeadAds extends DemoAds {
  @override
  Future<bool?> rewarded() async => null;
}

void main() {
  setUpAll(() async => (FontLoader('Roboto')..addFont(rootBundle.load('assets/font/roboto-medium.ttf'))..addFont(rootBundle.load('assets/font/roboto-black.ttf'))).load());
  setUp(() {
    clock = DateTime(2026, 12, 29, 10);
    ads = DemoAds();
    lang = 0;
  });

  testWidgets('ana ekrandan oyuna girilir, sürüklenen vagon kenara gider ve kaydedilir', (t) async {
    final p = await app(t);
    lang = 0;
    await t.tap(find.byIcon(Icons.settings_rounded));
    await page(t);
    await t.tap(find.byIcon(Icons.arrow_back_rounded));
    await page(t);
    await t.tap(lab('Oyna'));
    await run(t, 1);
    final s = st(t), h = s.hint!;
    await dragTo(t, h.$1, h.$2);
    await settle(t);
    expect(s.r.log.single, (Act.send, h.$1, h.$2));
    expect((Game()..decode(p.getString('kayit')!)).open().moves, 1);
  });

  testWidgets('ilk altı bölüm parmakla oynanır, sıradaki açılır', (t) async {
    await play(t, (g) {});
    for (var n = 1; n <= 6; n++) {
      expect(st(t).no, n);
      await solve(t);
      expect(st(t).showWin, true, reason: '$n');
      await t.tap(lab('Sonraki bölüm'));
      await run(t, 1);
    }
    expect((st(t).no, st(t).showWin, ads.full), (7, false, 0));
  });

  testWidgets('zor bölüm de ekranda baştan sona biter; görüntü kurallarla aynı kalır', (t) async {
    await play(t, (g) => g.at = 60);
    final s = st(t);
    for (final (id, side) in s.r.l.sol) {
      await dragTo(t, id, side);
      await settle(t);
      expect((s.vCells.toString(), s.vLeft.toString(), s.vDone), (s.r.cells.toString(), s.r.left.toString(), s.r.done));
      expect({for (final e in s.vSide.entries) e.value.$1: e.key}, {for (var i = 0; i < 4; i++) if (s.r.at[i] >= 0) i: s.r.at[i]});
    }
    await run(t, 2.5);
    expect(s.showWin, true);
    expect(t.takeException(), null);
  });

  testWidgets('beklemeden art arda oynamak da aynı sonucu verir', (t) async {
    await play(t, (g) => g.at = 45);
    for (final (id, side) in st(t).r.l.sol) {
      st(t).go(id, side);
      await t.pump(const Duration(milliseconds: 30));
    }
    await run(t, 5);
    expect(st(t).showWin, true);
  });

  testWidgets('dokunup seçmek ve kenara dokunmak da çalışır; boşa bırakılan vagon döner', (t) async {
    await play(t, (g) => g.at = 12);
    final s = st(t);
    final (id, side) = s.r.l.sol.first;
    await touch(t, id);
    await run(t, .2);
    expect((s.sel, s.r.moves), (id, 0));
    await t.tapAt(origin(t) + s.lay.spot(side));
    await run(t);
    expect((s.sel, s.r.moves), (null, 1));
    await settle(t);
    final (id2, _) = s.r.l.sol[1];
    final g = await t.startGesture(origin(t) + s.place(id2));
    await g.moveBy(const Offset(0, -30));
    await t.pump();
    await g.moveTo(origin(t) + s.lay.queue.center);
    await t.pump();
    await g.up();
    await run(t, 1);
    expect((s.r.moves, s.drag, s.r.isFront(id2)), (1, null, true));
  });

  testWidgets('sürüklerken gösterilen bloklar gerçekten alınanlardır', (t) async {
    await play(t, (g) => g.at = 33);
    final s = st(t);
    for (final (id, side) in s.r.l.sol.take(8)) {
      final g = await t.startGesture(origin(t) + s.place(id));
      await g.moveBy(const Offset(0, -20));
      await g.moveTo(origin(t) + s.lay.spot(side) + Offset(0, s.lay.pod * .8));
      await t.pump();
      final shown = s.preview.toSet(), before = List.of(s.r.cells);
      expect(s.over, side);
      await g.up();
      await t.pump();
      expect(shown.every((c) => before[c] >= 0 && s.r.cells[c] < 0), true);
      await settle(t);
    }
  });

  testWidgets('sıradaki vagon ve kilitli kenar uyarır, hamle saymaz', (t) async {
    await play(t, (g) => g.at = 60);
    final s = st(t);
    await touch(t, s.r.cols.first[1]);
    await run(t, .3);
    expect((s.r.moves, s.note), (0, tr('waitTurn')));
    s.r.at[1] = s.r.l.pods.length - 1;
    s.go(s.r.ready.first, 1);
    expect((s.r.moves, s.note), (0, tr('sideBusy')));
  });

  testWidgets('kilitlenince pencere çıkar; reklam mıknatıs verir, izlenmezse vermez', (t) async {
    final g = await play(t, (g) {
      g.at = 70;
      g.tools = [0, 0, 0];
      jam(g.open());
    });
    expect(find.text('Kilitlendi'), findsOneWidget);
    ads.grant = false;
    await t.tap(lab('Mıknatıs kazan'));
    await run(t);
    expect((g.tools[2], st(t).showStuck), (0, true));
    ads.grant = true;
    await t.tap(lab('Mıknatıs kazan'));
    await run(t);
    expect((g.tools[2], st(t).mode), (1, Tool.magnet));
    await touch(t, g.open().at.first);
    await settle(t);
    expect((g.tools[2], g.open().stuck, st(t).showStuck, st(t).mode), (0, false, false, null));
  });

  testWidgets('mıknatıstan vazgeçilirse kilitlenme penceresi geri gelir', (t) async {
    final g = await play(t, (g) {
      g.at = 70;
      jam(g.open());
    });
    await t.tap(lab('Mıknatıs').last);
    await run(t);
    await t.tap(lab('Mıknatıs').last);
    await run(t);
    expect((st(t).mode, st(t).showStuck, g.tools[2]), (null, true, 1));
  });

  testWidgets('kilitlenince geri alınır; yeniden denemek ücretsizdir ve sayılır', (t) async {
    final g = await play(t, (g) {
      g.at = 70;
      g.seen.addAll(['teachHard', 'teachGate', 'teachIce', 'teachRock']);
      jam(g.open());
    });
    final n = g.open().moves;
    await t.tap(lab('Geri al').last);
    await run(t);
    expect((g.open().moves, g.tools[0], st(t).showStuck, g.open().stuck), (n - 1, 2, false, false));
    await t.tap(lab('Baştan başla'));
    await run(t);
    await t.tap(lab('Baştan başla').last);
    await run(t);
    expect((g.open().moves, g.tries, ads.prizes, g.tools[2]), (0, 2, 0, 1));
    expect(find.textContaining('2. deneme'), findsOneWidget);
  });

  testWidgets('son hamlede kilitlenince rekor ve yüzde gösterilir', (t) async {
    final g = await play(t, (g) => g.at = 25);
    final c = Round(g.open().l);
    jam(c);
    for (final (_, id, side) in c.log) {
      st(t).go(id, side);
      await settle(t);
    }
    await run(t, 1.5);
    expect((st(t).showStuck, g.best), (true, c.percent));
    expect(find.text(tr('cleared', c.percent)), findsOneWidget);
    expect(t.takeException(), null);
  });

  testWidgets('taşıma: bekleyen vagon boş kenara gider; boşa harcanmaz, bitince reklamla kazanılır', (t) async {
    final g = await play(t, (g) => g.at = 40);
    final s = st(t);
    await t.tap(lab('Taşı'));
    await run(t);
    expect((s.mode, g.tools[1]), (null, 1), reason: 'bekleyen vagon yok');
    await t.tap(lab('Geri al'));
    await run(t);
    expect(g.tools[0], 3);
    // Bekleyecek bir hamle bulunur.
    final m = [for (final id in s.r.ready) for (final e in s.r.free) (id, e)].firstWhere((m) => s.r.peek(m.$1, m.$2).length < s.r.left[m.$1]);
    await dragTo(t, m.$1, m.$2);
    await settle(t);
    await t.tap(lab('Taşı'));
    await run(t);
    expect(s.mode, Tool.move);
    final to = s.r.free.first;
    await dragTo(t, m.$1, to);
    await settle(t);
    expect((g.tools[1], s.mode, s.r.log.last), (0, null, (Act.move, m.$1, to)));
    if (s.r.at.every((v) => v < 0)) return;
    await t.tap(lab('Taşı'));
    await run(t);
    await t.tap(lab('2 tane al'));
    await run(t);
    expect((g.tools[1], ads.prizes), (2, 1));
  });

  testWidgets('yenile düğmesi önce sorar', (t) async {
    final g = await play(t, (g) => g.at = 20);
    st(t).go(g.open().l.sol.first.$1, g.open().l.sol.first.$2);
    await settle(t);
    await t.tap(lab('Baştan başla'));
    await run(t);
    await t.tap(lab('Vazgeç'));
    await run(t);
    expect(g.open().moves, 1);
    await t.tap(lab('Baştan başla'));
    await run(t);
    await t.tap(lab('Baştan başla').last);
    await run(t);
    expect((g.open().moves, st(t).ask), (0, false));
  });

  testWidgets('geçiş reklamı yalnız bölüm arasında çıkar; açılırken her şey bekler', (t) async {
    final slow = Completer<bool>();
    ads = _SlowAds(slow);
    final g = await play(t, (g) {
      g.at = 16;
      g.reviewed = true;
      g.ads.wins = 4;
    });
    await solve(t);
    expect((ads.full, st(t).showWin), (0, true));
    await t.tap(lab('Sonraki bölüm'));
    await run(t);
    await t.binding.handlePopRoute();
    await t.tapAt(const Offset(195, 480));
    await run(t);
    final s = st(t);
    expect((s.busy, s.no, find.byType(CircularProgressIndicator).evaluate().length), (true, 16, 1));
    slow.complete(true);
    await run(t);
    expect((s.busy, s.no, g.at, s.showWin, g.ads.wins), (false, 17, 17, false, 0));
  });

  testWidgets('günlük bulmaca takvimden oynanır, seri artar', (t) async {
    await app(t);
    lang = 0;
    await t.tap(find.byIcon(Icons.calendar_month_rounded));
    await page(t);
    await t.tap(lab('Oyna').last);
    await run(t, 1);
    await solve(t);
    expect(find.text('1 gün'), findsOneWidget);
    await t.tap(lab('Tamam'));
    await page(t);
    expect(find.byType(PlayScreen), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('albüm kazanılan resimleri gösterir', (t) async {
    await app(t, saved: {'kayit': (Game()..at = 41).encode()});
    lang = 0;
    await t.tap(find.byIcon(Icons.photo_library_rounded));
    await page(t);
    expect(find.text('Albüm  40/75'), findsOneWidget);
    await t.drag(find.byType(GridView), const Offset(0, -3000));
    await run(t);
    expect(find.text('?'), findsWidgets);
    expect(t.takeException(), null);
  });

  testWidgets('açılamayan ödüllü reklam bildirilir ve ödül vermez', (t) async {
    ads = _DeadAds();
    final g = await play(t, (g) {
      g.at = 20;
      g.tools = [2, 1, 0];
    });
    await t.tap(lab('Mıknatıs'));
    await run(t);
    await t.tap(lab('2 tane al'));
    await run(t);
    expect((g.tools[2], st(t).busy, st(t).note, g.ads.lastFull), (0, false, tr('noAd'), null));
  });

  testWidgets('oyundan çıkıp dönünce kaldığı yerden sürer', (t) async {
    final g = await play(t, (g) => g.at = 30);
    for (final (id, side) in g.open().l.sol.take(4)) {
      st(t).go(id, side);
    }
    final raw = g.encode();
    await t.pumpWidget(const SizedBox());
    final h = Game(now: () => clock)..decode(raw);
    await t.pumpWidget(screenOf(h));
    await run(t, .5);
    expect(h.open().moves, 4);
    expect(st(t).vCells, h.open().cells);
    expect(t.takeException(), null);
  });

  testWidgets('büyük telefon yazısında hiçbir ekran taşmaz', (t) async {
    for (final z in [phones[0], phones[1]]) {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      lang = 2;
      addTearDown(() => lang = 0);
      await app(t, saved: {'kayit': (Game()..at = 120).encode()}, size: z);
      for (final icon in [Icons.settings_rounded, Icons.calendar_month_rounded, Icons.photo_library_rounded, Icons.palette_rounded]) {
        await t.ensureVisible(find.byIcon(icon));
        await t.tap(find.byIcon(icon));
        await page(t);
        expect(t.takeException(), null, reason: '$z $icon');
        await t.tap(find.byIcon(Icons.arrow_back_rounded));
        await page(t);
      }
      await t.ensureVisible(lab(tr('play')).first);
      await t.tap(lab(tr('play')).first);
      await run(t, 1);
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(t.takeException(), null, reason: '$z oyun');
      await t.pumpWidget(const SizedBox());
      await run(t);
    }
  });

  testWidgets('gizlilik metni oyunun içinden açılır', (t) async {
    await app(t);
    lang = 0;
    await t.tap(find.byIcon(Icons.settings_rounded));
    await page(t);
    await t.tap(lab('Gizlilik politikası'));
    await run(t);
    expect(find.textContaining('AdMob'), findsOneWidget);
  });

  testWidgets('bozuk kayıt yedekten döner', (t) async {
    final good = (Game()..at = 33).encode();
    await app(t, saved: {'kayit': '{bozuk', 'kayit_yedek': good});
    expect(find.textContaining('33'), findsWidgets);
  });

  testWidgets('kural açıklaması bir kez çıkar', (t) async {
    final g = await play(t, (g) => g.at = 6);
    expect((st(t).note, g.seen.contains('teachGate')), (tr('teachGate'), true));
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(screenOf(g));
    await run(t);
    expect(st(t).note, null);
  });

  testWidgets('ön vagonun alt kenarından tutmak da onu seçer', (t) async {
    await play(t, (g) => g.at = 28);
    final s = st(t);
    for (final id in s.r.ready.toList()) {
      await t.tapAt(origin(t) + s.place(id) + Offset(0, s.lay.pod * .44));
      await run(t, .2);
      expect(s.sel, id);
      await t.tapAt(origin(t) + s.place(id) + Offset(0, s.lay.pod * .44));
      await run(t, .2);
    }
  });

  testWidgets('boşta kare üretilmez', (t) async {
    await play(t, (g) => g.at = 40);
    await run(t, 6);
    expect(t.binding.hasScheduledFrame, false);
  });

  for (final z in phones) {
    testWidgets('taşma ve çakışma yok ${z.width.toInt()}x${z.height.toInt()}', (t) async {
      for (var l = 0; l < langs.length; l++) {
        ads = DemoAds();
        final g = await play(t, (g) => g.at = l == 0 ? 150 : 70, size: z);
        lang = l;
        g.set(() {});
        await run(t, .2);
        final y = st(t).lay, b = [for (var i = 0; i < 4; i++) y.bar(i)];
        expect(b[2].top >= 55 && b[0].bottom <= y.queue.top - 4, true, reason: '$z $b ${y.queue}');
        expect(b[3].left >= 0 && b[1].right <= z.width, true, reason: '$z $b');
        expect(y.tools.bottom <= z.height && y.pod >= 38, true);
        for (var i = 0; i < 4; i++) {
          expect(y.sideAt(y.spot(i)), i, reason: '$z kenar $i');
        }
        jam(g.open());
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(screenOf(g));
        await run(t);
        expect(find.text(tr('stuck')), findsOneWidget);
        expect(t.takeException(), null);
        await t.pumpWidget(const SizedBox());
        final saved = (Game()..at = 120..streak = 12..lastDaily = Game.dayOf(clock)..theme = 2).encode();
        await app(t, saved: {'kayit': saved}, size: z);
        lang = l;
        for (final icon in [Icons.settings_rounded, Icons.calendar_month_rounded, Icons.photo_library_rounded, Icons.palette_rounded]) {
          await t.ensureVisible(find.byIcon(icon));
          await t.tap(find.byIcon(icon));
          await page(t);
          expect(t.takeException(), null, reason: '$z ${langs[l]} $icon');
          await t.tap(find.byIcon(Icons.arrow_back_rounded));
          await page(t);
        }
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('bölüm sonu paneli küçük ekrana sığar', (t) async {
    for (final z in phones) {
      final g = await play(t, (g) => g.at = 35 - 1, size: z);
      await solve(t, touching: false);
      expect((st(t).showWin, st(t).win!.theme), (true, 3));
      expect(t.takeException(), null);
      expect(g.at, 35);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('hiçbir bölümde blok ya da dokunma yeri çok küçük değil', (t) async {
    for (final z in phones.take(3)) {
      var cell = 99.0, gap = 99.0;
      for (var n = 1; n <= 300; n++) {
        final y = Lay(z, levelFor(n));
        cell = min(cell, y.cell);
        gap = min(gap, y.gap);
      }
      if (z.height > 800) {
        for (var n = 1; n <= 300; n++) {
          final l = levelFor(n), y = Lay(z, l);
          expect(l.cols.every((c) => c.length <= y.rows), true, reason: 'sıra gizli: $n $z');
        }
      }
      debugPrint('$z en küçük blok ${cell.toStringAsFixed(1)}, en dar dokunma ${gap.toStringAsFixed(1)}');
      expect(cell >= 13 && gap >= 48, true, reason: '$z $cell $gap');
    }
  });
}
