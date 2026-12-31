import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/audio/sfx.dart';
import 'package:turlo/game/game.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/picks.dart';
import 'package:turlo/game/pics.dart';
import 'package:turlo/game/round.dart';
import 'package:turlo/ui/str.dart';

import '../tool/bot.dart';

var clock = DateTime(2026, 12, 29, 10);
Game fresh() => Game(rng: Random(2), now: () => clock);

/// Her renkte tahtadaki blok sayısı, o renkteki vagonların boş yerine eşittir.
void balanced(Round r) {
  final n = <int, int>{};
  for (final v in r.cells) {
    if (v >= 0 && v != stone) n[v] = (n[v] ?? 0) + 1;
  }
  for (var i = 0; i < r.left.length; i++) {
    n[r.l.pods[i].color] = (n[r.l.pods[i].color] ?? 0) - r.left[i];
  }
  expect(n.values.every((v) => v == 0), true);
}

void main() {
  test('ilk 500 bölüm yardımcı kullanmadan bitirilebilir', () {
    for (var n = 1; n <= 500; n++) {
      expect(solves(levelFor(n)), true, reason: 'bölüm $n');
    }
  });

  test('her bölümün vagonları blokları tam karşılar, ölçüler sınırda', () {
    for (var n = 1; n <= 400; n++) {
      final l = levelFor(n);
      balanced(Round(l));
      expect(l.pods.every((p) => p.cap > 0 && p.cap < 100), true, reason: '$n');
      expect(l.w <= 15 && l.h <= 17 && l.cols.length <= 4 && l.pods.length <= 40 && l.cols.every((c) => c.length <= 10), true, reason: '$n');
      expect(l.cols.expand((c) => c).toSet().length, l.pods.length, reason: '$n');
      expect(l.cols.every((c) => c.isEmpty || l.pods[c.first].ice == 0), true, reason: '$n');
      expect(Round(l).free.length >= 2, true, reason: '$n');
    }
    expect(picks.length, 300);
  });

  test('aynı bölüm her açılışta aynıdır; iki yıllık günlük bulmaca çözülebilir', () {
    expect(levelFor(77).cells, levelFor(77).cells);
    expect(levelFor(77).cols, levelFor(77).cols);
    final today = Game.dayOf(clock);
    for (var d = 0; d < 730; d++) {
      expect(solves(dailyFor(today + d)), true, reason: 'gün $d');
    }
  });

  test('bütün resimler okunur ve ilk bölümlerde tekrar etmez', () {
    for (var p = 0; p < pics.length; p++) {
      final g = raster(p, 14, 15);
      expect(g.where((c) => c >= 0).length, greaterThan(50), reason: '$p');
      expect(g.toSet().length, greaterThan(2), reason: '$p');
    }
    expect({for (var n = 1; n <= pics.length; n++) picOf(n)}.length, pics.length);
    for (var turn = 1; turn < 4; turn++) {
      expect({for (var n = 1; n <= pics.length; n++) picOf(turn * pics.length + n)}.length, pics.length, reason: 'tur $turn');
    }
  });

  // 3x3: ortada sarı, çevresi kırmızı.
  Level small(List<Pod> pods, List<List<int>> cols, [List<int> gates = const [0, 0, 0, 0]]) => Level(3, 3, 0, const [2, 2, 2, 2, 4, 2, 2, 2, 2], pods, cols, gates, const []);

  test('vagon baktığı kenardan gördüğü kendi rengini toplar; dolmazsa kenarı kilitler', () {
    final r = Round(small(const [Pod(2, 6), Pod(4, 1), Pod(2, 2)], const [[0], [1], [2]]));
    // Alttan: iki yan sütun tamamen kırmızı, ortada yalnız alttaki görünür.
    expect(r.peek(0, 0).length, 6);
    expect(r.peek(2, 0).length, 2);
    expect(r.peek(1, 0), isEmpty);
    // Sarı şimdilik göremez: kenarda bekler ve kilitler.
    expect(r.send(1, 0).last.what, What.wait);
    expect((r.at[0], r.open(0), r.can(0, 0)), (1, false, false));
    expect(r.send(0, 0), isEmpty);
    expect(r.moves, 1);
    // Kırmızı üstten gidince sarının önü hâlâ kapalı; son kırmızı alttan değil yandan alınır ve zincir sarıyı bitirir.
    r.send(0, 2);
    expect(r.done, 1);
    final e = r.send(2, 1);
    expect((r.won, r.tiles, r.at.every((v) => v < 0)), (true, 0, true));
    expect(e.where((x) => x.what == What.full).map((x) => x.pod).toSet(), {1, 2});
  });

  test('dört kenar kilitlenince ya da vagon kalmayınca bölüm biter', () {
    final r = Round(small(const [Pod(4, 1), Pod(4, 1), Pod(4, 1), Pod(4, 1), Pod(2, 8)], const [[0, 1, 2, 3, 4]]));
    for (var i = 0; i < 4; i++) {
      expect(r.stuck, false);
      r.send(i, i);
    }
    expect((r.stuck, r.won), (true, false));
    final k = Round(small(const [Pod(4, 1)], const [[0]]))..send(0, 0);
    expect(k.stuck, true);
  });

  test('kapalı kenar ve buzlu vagon yeterince vagon dolunca açılır', () {
    final r = Round(small(const [Pod(2, 3), Pod(2, 5), Pod(4, 1, ice: 1)], const [[0, 1], [2]], const [0, 0, 1, 0]));
    expect((r.open(2), r.can(2, 0), r.gateOf(2), r.iceOf(2)), (false, false, 1, 1));
    expect(r.send(0, 2), isEmpty);
    final e = r.send(0, 0).map((x) => x.what);
    expect(e, containsAll([What.gate, What.melt]));
    expect((r.open(2), r.can(2, 0)), (true, true));
  });

  test('geri alma durumu birebir geri getirir', () {
    for (var n = 5; n < 200; n += 13) {
      final l = levelFor(n), rng = Random(n);
      var r = Round(l);
      while (!r.stuck && !r.won) {
        final before = copy(r), id = r.ready.toList()[rng.nextInt(r.ready.length)], s = r.free.toList()[rng.nextInt(r.free.length)];
        r.send(id, s);
        final u = r.undone();
        expect((u.cells.toString(), u.left.toString(), u.at.toString(), u.cols.toString(), u.done), (before.cells.toString(), before.left.toString(), before.at.toString(), before.cols.toString(), before.done));
        balanced(r);
      }
      expect(Round(l).undone().moves, 0);
    }
  });

  test('mıknatıs ve taşıma dengeyi bozmaz, kilidi açar', () {
    var seen = 0;
    for (var n = 12; n < 200; n += 3) {
      final r = Round(levelFor(n)), rng = Random(n);
      while (!r.stuck && !r.won) {
        r.send(r.ready.toList()[rng.nextInt(r.ready.length)], r.free.toList()[rng.nextInt(r.free.length)]);
      }
      final id = r.at.firstWhere((v) => v >= 0, orElse: () => -1);
      if (r.won || id < 0) continue;
      seen++;
      expect(r.magnet(id), isNotEmpty);
      expect((r.left[id], r.at.contains(id)), (0, false));
      balanced(r);
      final o = r.at.firstWhere((v) => v >= 0, orElse: () => -1);
      if (o < 0 || r.free.isEmpty) continue;
      expect(r.move(o, r.free.first), isNotEmpty);
      balanced(r);
    }
    expect(seen, greaterThan(20));
  });

  test('yarım bölüm kaydedilip birebir sürer', () {
    for (final n in [5, 24, 63, 140]) {
      final g = fresh()..at = n, r = g.open();
      for (final (id, s) in r.l.sol.take(r.l.sol.length ~/ 2)) {
        r.send(id, s);
      }
      final h = fresh()..decode(g.encode()), q = h.open();
      expect('${q.cells} ${q.at} ${q.left} ${q.moves}', '${r.cells} ${r.at} ${r.left} ${r.moves}', reason: '$n');
      for (final (id, s) in r.l.sol.skip(r.l.sol.length ~/ 2)) {
        q.send(id, s);
      }
      expect(q.won, true);
    }
  });

  test('deneme sayısı ve rekor tutulur, bölüm geçilince sıfırlanır', () {
    final g = fresh()..at = 12;
    g.open().send(g.open().ready.first, 0);
    g.lost(40);
    g.restart();
    expect((g.tries, g.best >= 40), (2, true));
    g.restart();
    expect(g.tries, 2, reason: 'hamlesiz yenileme deneme sayılmaz');
    final h = fresh()..decode(g.encode());
    expect((h.tries, h.best), (g.tries, g.best));
    g.finish();
    expect((g.tries, g.best), (1, 0));
  });

  test('2.0 kaydı: bölüm numarası ve yardımcılar kalır, yarım bölüm yenisiyle başlar', () {
    final g = fresh()..at = 23..tools = [4, 2, 5];
    g.open().send(g.open().ready.first, g.open().free.first);
    final j = jsonDecode(g.encode()) as Map<String, dynamic>;
    j['v'] = 2;
    j.remove('sn');
    j['be'] = 80;
    final h = fresh()..decode(jsonEncode(j));
    expect((h.at, h.tools.join(), h.open().moves, h.best, h.tries, h.seen.isEmpty), (23, '425', 0, 0, 1, true));
  });

  test('yeni kurallar tanıtıldıkları bölümde gerçekten vardır', () {
    expect(levelFor(gateFrom).gates.any((g) => g > 0), true);
    expect(levelFor(rockFrom).cells.contains(stone), true);
    expect(levelFor(iceFrom).pods.any((p) => p.ice > 0), true);
  });

  test('eski sürümün kaydı: bölümler baştan, ayarlar ve seri kalır', () {
    final j = jsonDecode((fresh()..at = 40..streak = 6..noAds = true..vibrate = false).encode()) as Map<String, dynamic>;
    j['v'] = 1;
    j.remove('tr');
    j.remove('be');
    j['l'] = [40, {'c': [1]}];
    final h = fresh()..decode(jsonEncode(j));
    expect((h.at, h.streak, h.noAds, h.vibrate, h.open().moves), (1, 6, true, false, 0));
  });

  test('bozuk yarım bölüm ilerlemeyi silmez, bozuk kayıt hata verir', () {
    final g = fresh()..at = 30;
    g.open().send(g.open().ready.first, g.open().free.first);
    final j = jsonDecode(g.encode()) as Map<String, dynamic>;
    ((j['l'] as List)[1] as List)[0] = 999;
    final h = fresh()..decode(jsonEncode(j));
    expect((h.at, h.open().moves), (30, 0));
    expect(() => fresh().decode('{"at":0}'), throwsA(anything));
    expect(() => fresh().decode('çöp'), throwsFormatException);
  });

  test('bölüm bitince ilerler, sandık her beş bölümde bir açılır, resim albüme girer', () {
    final g = fresh();
    expect(g.owned(0), 0);
    final chests = <int>[];
    for (var i = 0; i < 20; i++) {
      final w = g.finish();
      if (w.chest.isNotEmpty) chests.add(g.at - 1);
    }
    expect(chests, [5, 10, 15, 20]);
    expect((g.owned(0), g.owned(19), g.owned(20)), (1, 1, 0));
    g.at = pics.length * 2 + 1;
    expect([for (var p = 0; p < pics.length; p++) g.owned(p)].every((n) => n == 2), true);
    expect(g.tools.every((n) => n > 2), true);
    expect(g.blocks, greaterThan(500));
  });

  test('günlük bulmaca serisi: art arda günler sayar, kaçırılan gün sıfırlar', () {
    clock = DateTime(2026, 12, 29, 10);
    final g = fresh();
    expect(g.finish(g.today).streak, true);
    clock = clock.add(const Duration(days: 1));
    g.finish(g.today);
    expect((g.liveStreak, g.bestStreak), (2, 2));
    expect(g.finish(g.today - 5).streak, false);
    clock = clock.add(const Duration(days: 3));
    expect(g.liveStreak, 0);
    g.finish(g.today);
    expect((g.liveStreak, g.bestStreak), (1, 2));
    clock = DateTime(2026, 12, 29, 10);
  });

  test('geçiş reklamı: 15. bölümden önce yok, sonra beş bölümde ve dört dakikada en çok bir', () {
    clock = DateTime(2026, 12, 29, 10);
    final g = fresh();
    while (g.at < 14) {
      g.finish();
      expect(g.wantsInterstitial, false, reason: 'bölüm ${g.at}');
    }
    g.finish();
    expect((g.at, g.wantsInterstitial), (15, true));
    g.ads.shown(clock);
    clock = clock.add(const Duration(minutes: 9));
    for (var i = 0; i < 4; i++) {
      g.finish();
      expect(g.wantsInterstitial, false);
    }
    g.finish();
    expect(g.wantsInterstitial, true);
    g.ads.shown(clock);
    for (var i = 0; i < 9; i++) {
      g.finish();
    }
    clock = clock.add(const Duration(seconds: 239));
    expect(g.wantsInterstitial, false);
    clock = clock.add(const Duration(seconds: 1));
    expect(g.wantsInterstitial, true);
    g.noAds = true;
    expect(g.wantsInterstitial, false);
    clock = DateTime(2026, 12, 29, 10);
  });

  test('bölümler zorlaşır: düşünmeden oynayan elenir, düşünen geçebilir', () {
    double band(int a, int b, bool Function(Level, int) f, {bool hard = false}) {
      final v = [for (var n = a; n <= b; n++) if (!hard || isHard(n)) rate(levelFor(n), f, 14, 9000)];
      return v.reduce((x, y) => x + y) / v.length;
    }

    // 1-3 ısınma; sonra bakarak oynayan hızla elenir, plan yapan geçer.
    expect(band(1, 3, obvious), 1);
    final v = [band(4, 5, obvious), band(6, 9, obvious), band(11, 30, obvious), band(81, 100, obvious), band(201, 220, obvious)];
    expect(v[0] < .7 && v[1] < .3 && v[2] < .08 && v[3] < .05 && v[4] < .05, true, reason: '$v');
    expect(band(10, 120, obvious, hard: true) < .04, true);
    final c = [band(4, 9, careful), band(11, 30, careful), band(81, 100, careful)];
    expect(c[0] > .5 && c[1] < c[0] && c[1] < .5 && c[2] < c[1] && c[2] < .25, true, reason: '$c');
    expect(band(4, 24, planner) > .75, true);
  });

  test('her sesin dosyası var, kullanılmayan dosya yok', () {
    expect({for (final f in Directory('assets/sfx').listSync()) f.path.split(RegExp(r'[\\/]')).last}, {for (final n in Sfx.names) '$n.wav'});
  });

  test('altı dilde bütün metinler dolu', () {
    for (lang = 0; lang < langs.length; lang++) {
      for (final k in allKeys) {
        expect(tr(k).trim(), isNotEmpty, reason: '$k ${langs[lang]}');
      }
      expect((tr('colors').split(',').length, tr('cheer').split(',').length, tr('skins').split(',').length, tr('months').split(',').length, tr('week').split(',').length), (13, 4, 5, 12, 7), reason: langs[lang]);
    }
    lang = 0;
  });
}
