import 'dart:math';

import 'picks.dart';
import 'pics.dart';

/// Renk sırası: siyah, beyaz, kırmızı, turuncu, sarı, açık yeşil, yeşil, camgöbeği, mavi, mor, pembe, kahverengi, ten.
const letters = 'KWROYLGCBPMNS', stone = 20;

class Pod {
  final int color, cap;

  /// Bu kadar vagon dolmadan buzu çözülmez.
  final int ice;
  const Pod(this.color, this.cap, {this.ice = 0});
}

/// Kenarlar: 0 alt, 1 sağ, 2 üst, 3 sol.
class Level {
  final int w, h, pic;

  /// Bloklar: -1 boş, 0-12 renk, [stone] taş.
  final List<int> cells;
  final List<Pod> pods;

  /// Vagonların bekleme sıraları; ilk eleman en öndedir.
  final List<List<int>> cols;

  /// Kenarın açılması için dolması gereken vagon sayısı; 0 baştan açık.
  final List<int> gates;

  /// Bölümü bitirdiği bilinen hamleler: (vagon, kenar).
  final List<(int, int)> sol;

  /// Aynadaki bölümde alt ve üst kenar ters yönde taranır; böylece çözüm birebir korunur.
  final bool mirror;
  const Level(this.w, this.h, this.pic, this.cells, this.pods, this.cols, this.gates, this.sol, [this.mirror = false]);
  int get tiles => cells.where((c) => c >= 0).length;
}

/// Bir kenardan içeriye bakan çizgiler.
class Track {
  static final _all = <(int, int, bool), Track>{};
  final int w, h;
  late final List<List<List<int>>> rays;
  factory Track(int w, int h, [bool mirror = false]) => _all[(w, h, mirror)] ??= Track._(w, h, mirror);
  Track._(this.w, this.h, bool mirror) {
    final xs = [for (var x = 0; x < w; x++) mirror ? w - 1 - x : x], ys = [for (var y = h - 1; y >= 0; y--) y];
    rays = [
      [for (final x in xs) [for (var y = h - 1; y >= 0; y--) y * w + x]],
      [for (final y in ys) [for (var x = w - 1; x >= 0; x--) y * w + x]],
      [for (final x in xs) [for (var y = 0; y < h; y++) y * w + x]],
      [for (final y in ys) [for (var x = 0; x < w; x++) y * w + x]],
    ];
  }

  /// Çizgide görünen ilk blok bu renkteyse yerini, değilse -1 verir.
  int look(List<int> cells, int side, int line, int color) {
    for (final c in rays[side][line]) {
      if (cells[c] >= 0) return cells[c] == color ? c : -1;
    }
    return -1;
  }

  /// Toplanan bloğa değen taşlar kırılır.
  List<int> crack(List<int> cells, int c) {
    final x = c % w, y = c ~/ w, out = <int>[];
    for (final (a, b) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]) {
      if (a < 0 || b < 0 || a >= w || b >= h || cells[b * w + a] != stone) continue;
      cells[b * w + a] = -1;
      out.add(b * w + a);
    }
    return out;
  }

  /// Vagon kenar boyunca gidip gelir, önünde kendi rengi oldukça toplar. `cells` değişir.
  /// Dönen: (çizgi, blok, kırılan taşlar).
  List<(int, int, List<int>)> collect(List<int> cells, int side, int color, int cap) {
    final out = <(int, int, List<int>)>[], n = rays[side].length;
    for (var hit = true; hit && out.length < cap;) {
      hit = false;
      for (var i = 0; i < n && out.length < cap; i++) {
        final c = look(cells, side, i, color);
        if (c < 0) continue;
        cells[c] = -1;
        out.add((i, c, crack(cells, c)));
        hit = true;
      }
    }
    return out;
  }

  /// Bu vagon bu kenardan hangi blokları alır?
  List<int> peek(List<int> cells, int side, int color, int cap) => [for (final e in collect(List.of(cells), side, color, cap)) e.$2];
}

// ---- Resimler ----
class _Shape {
  final int color;
  final bool inside;
  final bool Function(double, double) has;
  const _Shape(this.color, this.inside, this.has);
}

bool _poly(List<double> p, double x, double y) {
  var inn = false;
  for (var i = 0, j = p.length - 2; i < p.length; j = i, i += 2) {
    if ((p[i + 1] > y) != (p[j + 1] > y) && x < (p[j] - p[i]) * (y - p[i + 1]) / (p[j + 1] - p[i + 1]) + p[i]) inn = !inn;
  }
  return inn;
}

double _seg(double x, double y, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy, t = l == 0 ? 0.0 : (((x - ax) * dx + (y - ay) * dy) / l).clamp(0.0, 1.0);
  final ex = x - ax - dx * t, ey = y - ay - dy * t;
  return sqrt(ex * ex + ey * ey);
}

List<_Shape> _parse(String src) {
  final out = <_Shape>[];
  for (final line in src.split(';')) {
    final t = line.trim().split(' '), cmd = t[0], k = letters.indexOf(t[1]), v = [for (final s in t.skip(2)) double.parse(s)];
    final f = switch (cmd[cmd.length - 1]) {
      'c' => (double x, double y) => (x - v[0]) * (x - v[0]) + (y - v[1]) * (y - v[1]) <= v[2] * v[2],
      'e' => () {
          final a = (v.length > 4 ? v[4] : 0) * pi / 180, c = cos(a), s = sin(a);
          return (double x, double y) {
            final dx = x - v[0], dy = y - v[1], p = (dx * c + dy * s) / v[2], q = (dy * c - dx * s) / v[3];
            return p * p + q * q <= 1;
          };
        }(),
      'r' => (double x, double y) => x >= v[0] && x <= v[2] && y >= v[1] && y <= v[3],
      'p' => (double x, double y) => _poly(v, x, y),
      's' => () {
          final n = v[4].round(), p = [for (var i = 0; i < n * 2; i++) ...[v[0] + sin(pi * i / n) * v[2 + i % 2], v[1] - cos(pi * i / n) * v[2 + i % 2]]];
          return (double x, double y) => _poly(p, x, y);
        }(),
      'l' => (double x, double y) {
          for (var i = 1; i + 3 < v.length; i += 2) {
            if (_seg(x, y, v[i], v[i + 1], v[i + 2], v[i + 3]) <= v[0] / 2) return true;
          }
          return false;
        },
      'a' => (double x, double y) {
          final dx = x - v[0], dy = y - v[1], r = sqrt(dx * dx + dy * dy);
          if (r < v[2] || r > v[3]) return false;
          var a = atan2(dy, dx) * 180 / pi;
          while (a < v[4]) {
            a += 360;
          }
          return a <= v[5];
        },
      _ => throw FormatException(line),
    };
    out.add(_Shape(k, cmd.contains('i'), f));
    if (cmd.contains('m')) out.add(_Shape(k, cmd.contains('i'), (x, y) => f(100 - x, y)));
  }
  return out;
}

/// Resmi bloklara çevirir; -1 boş.
List<int> raster(int pic, int w, int h) {
  final s = _parse(pics[pic]), out = List.filled(w * h, -1);
  const q = 4;
  for (var i = 0; i < out.length; i++) {
    final n = List.filled(14, 0);
    for (var k = 0; k < q * q; k++) {
      final x = (i % w + (k % q + .5) / q) * 100 / w, y = (i ~/ w + (k ~/ q + .5) / q) * 100 / h;
      var c = -1;
      for (final a in s) {
        if ((!a.inside || c >= 0) && a.has(x, y)) c = a.color;
      }
      n[c + 1]++;
    }
    var b = 0;
    for (var c = 1; c < 14; c++) {
      if (n[c] > n[b]) b = c;
    }
    out[i] = b - 1;
  }
  return out;
}

// ---- Bölüm üretimi ----
class Spec {
  /// park: çözümde aynı anda bekleyen vagon hedefi. wait: vagonun hemen dolmayacak boyda seçilme olasılığı.
  final int w, colors, least, cols, park, lo, hi, ice, gates, stones, back;
  final double wait;
  const Spec(this.w, this.colors, this.cols, this.park, this.lo, this.hi, this.wait, {this.least = 1, this.ice = 0, this.gates = 0, this.stones = 0, this.back = 0});
}

/// Her beşinci bölüm paradokstur: göze ilk çarpan hamlelerle geçilemez.
bool isHard(int n) => n >= 10 && n % 5 == 0;

int picOf(int n) {
  final i = (n - 1) % pics.length, turn = (n - 1) ~/ pics.length;
  return turn == 0 ? i : (i * [1, 13, 22, 31, 44, 53, 62][turn % 7] + turn * 17) % pics.length;
}

/// Verilen noktalar arasında düz çizgiyle değişen eğri.
double curve(num n, List<(int, double)> at) {
  var v = at.first.$2;
  for (var i = 1; i < at.length; i++) {
    final (a, x) = at[i - 1];
    final (b, y) = at[i];
    if (n > a) v = x + (y - x) * min(1, (n - a) / (b - a));
  }
  return v;
}

/// Yeni kuralların ilk göründüğü bölümler: sonradan açılan kenar, taş, buz.
const gateFrom = 6, rockFrom = 8, iceFrom = 12;

/// Bölümler büyüdükçe değil, boş kenar azaldıkça zorlaşır: 4. bölümden sonra çözüm neredeyse bütün kenarları doldurur.
Spec specFor(int n) {
  if (n == 1) return const Spec(7, 1, 1, 0, 8, 14, 0);
  if (n == 2) return const Spec(8, 3, 2, 1, 6, 16, .3);
  if (n == 3) return const Spec(9, 3, 2, 2, 6, 16, .6);
  final step = min(1.0, curve(n, const [(4, .1), (6, .35), (10, .55), (20, .8), (40, .92), (120, 1)]) + (isHard(n) ? .06 : 0));
  int mix(num a, num b) => (a + (b - a) * step).round();
  return Spec(
    mix(9, 13), mix(4, 8), n > 20 && n % 6 == 1 ? 2 : n > 12 && n % 4 == 3 ? 4 : 3, n < 6 ? 3 : 4, mix(4, 7), mix(14, 24), .95,
    least: mix(4, 7),
    gates: n < gateFrom ? 0 : n % 3 == 1 ? 1 : 2,
    stones: n == rockFrom || n > rockFrom && (n % 4 == 0 || n % 4 == 3) ? mix(1, 3) : 0,
    ice: n == iceFrom || n > iceFrom && n % 3 != 1 ? mix(1, 3) : 0,
    back: n == 4 ? 0 : const [2, 9, 4, 8, 3, 7, 6, 9, 5, 8][(n * 7 + n ~/ 10) % 10],
  );
}

const _pale = [7, 12, 1, 10, 5, 8, 9, 4];

/// Resmin boş yerlerini desenle doldurur.
void _fill(List<int> c, int w, int h, int kind, Random r) {
  if (kind == 0) return;
  final n = List.filled(14, 0);
  for (final v in c) {
    n[v + 1]++;
  }
  // Resmin ana renklerine yakın tonlar en sona kalır; resim arka planda kaybolmasın.
  final top = [for (var i = 0; i < 13; i++) if (n[i + 1] > 0) i]..sort((a, b) => n[b + 1] != n[a + 1] ? n[b + 1] - n[a + 1] : a - b);
  bool close(int q) => top.take(2).any((m) => _tone[m]!.contains(q) || _tone[q]!.contains(m));
  final all = [for (final q in _pale) if (n[q + 1] == 0) q]..shuffle(r), free = [...all.where((q) => !close(q)), ...all.where(close)];
  final a = free.isEmpty ? 7 : free[0], b = free.length < 2 ? 12 : free[1], third = free.length < 3 ? b : free[2];
  for (var i = 0; i < c.length; i++) {
    if (c[i] >= 0) continue;
    final x = i % w, y = i ~/ w, e = [x, y, w - 1 - x, h - 1 - y].reduce(min), dx = (x + .5) / w - .5, dy = (y + .5) / h - .5;
    c[i] = switch (kind) {
      1 => a,
      2 => y > h * .64 ? b : a,
      3 => (x + y) ~/ 3 % 2 == 0 ? a : b,
      4 => (x ~/ 3 + y ~/ 3) % 2 == 0 ? a : b,
      5 => e ~/ 2 % 2 == 0 ? a : b,
      6 => dx * dx + dy * dy < .26 ? a : -1,
      7 => x ~/ 3 % 2 == 0 ? a : b,
      8 => e < 2 ? third : y > h * .6 ? b : a,
      _ => (x + y) ~/ 4 % 3 == 0 ? a : (x + y) ~/ 4 % 3 == 1 ? b : third,
    };
  }
}

/// Yakın tonlar: büyük bir renk alanı gölgelenirken kullanılır.
const _tone = {2: [10, 3], 3: [4, 2], 4: [3, 5], 5: [6, 4], 6: [5, 7], 7: [8, 1], 8: [7, 9], 9: [10, 8], 10: [9, 2], 11: [12, 3], 12: [11, 4], 1: [7, 12], 0: [8, 9]};

/// Renk sayısı az kalmışsa en geniş alanların sağ alt yanını yakın tonla gölgeler.
void _shade(List<int> c, int w, int h, int least, Random r) {
  for (var turn = 0; turn < 9; turn++) {
    final n = <int, List<int>>{};
    for (var i = 0; i < c.length; i++) {
      if (c[i] >= 0) (n[c[i]] ??= []).add(i);
    }
    if (n.length >= least) return;
    final by = n.keys.toList()..sort((a, b) => n[b]!.length != n[a]!.length ? n[b]!.length - n[a]!.length : a - b);
    var hit = false;
    for (final k in by) {
      final t = _tone[k]!.where((q) => !n.containsKey(q));
      if (t.isEmpty || n[k]!.length < 14) continue;
      final list = n[k]!..sort((a, b) => (a % w + a ~/ w) != (b % w + b ~/ w) ? (a % w + a ~/ w) - (b % w + b ~/ w) : a - b);
      final cut = list[(list.length * (.55 + r.nextDouble() * .15)).floor()], edge = cut % w + cut ~/ w;
      for (final i in list) {
        if (i % w + i ~/ w > edge) c[i] = t.first;
      }
      hit = c.contains(t.first);
      if (hit) break;
    }
    if (!hit) return;
  }
}

/// Çok az geçen renkleri komşusuna katar, renk sayısını sınırlar.
void _merge(List<int> c, int w, int limit) {
  while (true) {
    final n = <int, int>{};
    for (final v in c) {
      if (v >= 0) n[v] = (n[v] ?? 0) + 1;
    }
    final least = n.keys.reduce((a, b) => n[a]! < n[b]! || n[a]! == n[b]! && a < b ? a : b);
    if (n.length == 1 || n.length <= limit && n[least]! >= 3) return;
    final near = <int, int>{};
    for (var i = 0; i < c.length; i++) {
      if (c[i] != least) continue;
      for (final j in [if (i % w > 0) i - 1, if (i % w < w - 1) i + 1, i - w, i + w]) {
        if (j >= 0 && j < c.length && c[j] >= 0 && c[j] != least) near[c[j]] = (near[c[j]] ?? 0) + 1;
      }
    }
    final to = near.isEmpty ? n.keys.firstWhere((k) => k != least) : near.keys.reduce((a, b) => near[a]! >= near[b]! ? a : b);
    for (var i = 0; i < c.length; i++) {
      if (c[i] == least) c[i] = to;
    }
  }
}

/// Bölümün k. adayı; üretilemezse null.
Level? candidate(int n, int k) => build(specFor(n), picOf(n), Random(n * 7919 + k * 104729));

class _Open {
  final int id, side, max;

  /// Bu kadar toplamadan kapanmaz; kapanınca boyu topladığı kadar olur.
  int want, got = 0;
  _Open(this.id, this.side, this.max, this.want);
}

Level? build(Spec s, int pic, Random r) {
  var w = s.w, h = (s.w * 1.06).round(), c = raster(pic, w, h);
  if (s.back == 0) {
    // Boş kenarlar atılır, bloklar ekranda büyür.
    final f = [for (var i = 0; i < c.length; i++) if (c[i] >= 0) i];
    final x0 = f.map((i) => i % w).reduce(min), x1 = f.map((i) => i % w).reduce(max), y0 = f.first ~/ w, y1 = f.last ~/ w;
    c = [for (var y = y0; y <= y1; y++) for (var x = x0; x <= x1; x++) c[y * w + x]];
    w = x1 - x0 + 1;
    h = y1 - y0 + 1;
  }
  _fill(c, w, h, s.back, r);
  _merge(c, w, s.colors);
  _shade(c, w, h, s.least, r);
  for (var i = 0, t = 0; i < s.stones && t < 200; t++) {
    final x = 1 + r.nextInt(w - 2), y = 1 + r.nextInt(h - 2), wide = r.nextBool(), two = [y * w + x, wide ? y * w + x + 1 : (y + 1) * w + x];
    if (two.any((q) => c[q] < 0 || c[q] == stone)) continue;
    for (final q in two) {
      c[q] = stone;
    }
    i++;
  }
  // Bölüm çözümüyle birlikte kurulur: vagonun boyu, kenarı terk ettiği anda topladığı blok kadardır.
  final track = Track(w, h), sim = List.of(c), color = <int>[], cap = <int>[], sol = <(int, int)>[], doneAt = <int>[], open = <_Open>[], used = List.filled(4, -1);
  var done = 0;
  int rest(int q) => sim.where((v) => v == q).length;
  bool settle() {
    for (var hit = true; hit;) {
      hit = false;
      for (final o in List.of(open)) {
        final n = track.collect(sim, o.side, color[o.id], o.max - o.got).length;
        o.got += n;
        hit |= n > 0;
        if (o.got == o.max) {
          cap[o.id] = o.got;
          open.remove(o);
          done++;
        }
      }
    }
    // Rengi biten vagon kapanır; hiç toplayamadıysa bu aday geçersizdir.
    for (final o in List.of(open)) {
      if (o.got >= o.want && o.got > 0 || !sim.contains(color[o.id])) {
        if (o.got == 0) return false;
        cap[o.id] = o.got;
        open.remove(o);
        done++;
      }
    }
    return true;
  }

  for (var guard = 0; guard < 200 && (open.isNotEmpty || sim.any((v) => v >= 0)); guard++) {
    final free = [for (var i = 0; i < 4; i++) if (open.every((o) => o.side != i)) i];
    if (free.isEmpty || open.length >= s.park && r.nextDouble() < .75) {
      // Kenarlar doldu: en çok toplamış vagonla yetinilir.
      final o = open.where((o) => o.got > 0).toList()..sort((a, b) => b.got != a.got ? b.got - a.got : a.id - b.id);
      if (o.isEmpty) {
        if (free.isEmpty) return null;
      } else {
        o.first.want = 1;
        if (!settle()) return null;
        continue;
      }
    }
    final see = <(int, int, int)>[];
    for (final q in sim.where((v) => v >= 0 && v != stone).toSet()) {
      for (final i in free) {
        see.add((q, i, track.peek(sim, i, q, 99).length));
      }
    }
    if (see.isEmpty) return null;
    final slow = open.length < min(3, s.park) && r.nextDouble() < s.wait;
    // Bekleyecek vagon az blok gören yere, çabuk dolacak vagon çok blok gören yere gider.
    final pick = [for (final e in see) if (slow ? e.$3 < rest(e.$1) && e.$3 < s.hi : e.$3 >= min(s.lo, rest(e.$1))) e];
    if (pick.isEmpty) {
      if (slow) continue;
      final some = see.where((e) => e.$3 > 0).toList();
      if (some.isEmpty) return null;
      pick.addAll(some);
    }
    final (q, side, g) = pick[r.nextInt(pick.length)];
    final all = rest(q);
    var most = min(all, s.lo + r.nextInt(s.hi - s.lo + 1));
    if (slow) most = min(all, max(most, g + 2 + r.nextInt(7)));
    if (all - most < s.lo) most = all;
    final id = color.length;
    color.add(q);
    cap.add(0);
    doneAt.add(done);
    if (used[side] < 0) used[side] = done;
    sol.add((id, side));
    open.insert(0, _Open(id, side, most, slow ? min(most, g + 1 + r.nextInt(6)) : max(1, min(g, most))));
    if (!settle()) return null;
  }
  if (open.isNotEmpty || sim.any((v) => v >= 0) || color.length > 40) return null;

  final pods = [for (var i = 0; i < color.length; i++) Pod(color[i], cap[i])], cols = List.generate(s.cols, (_) => <int>[]);
  for (var i = 0; i < pods.length; i++) {
    final low = cols.map((e) => e.length).reduce(min), ok = [for (final e in cols) if (e.length < low + 2) e];
    ok[r.nextInt(ok.length)].add(i);
  }
  final ids = [for (final e in cols) ...e.skip(1)]..shuffle(r);
  var ice = s.ice;
  for (final i in ids) {
    if (ice == 0) break;
    if (doneAt[i] < 2) continue;
    pods[i] = Pod(pods[i].color, pods[i].cap, ice: doneAt[i] - r.nextInt(2));
    ice--;
  }
  // En geç kullanılan kenarlar kapalı başlar.
  final gates = List.filled(4, 0), late = [0, 1, 2, 3]..sort((a, b) => (used[b] < 0 ? 5 : used[b]) - (used[a] < 0 ? 5 : used[a]));
  for (final i in late.take(s.gates)) {
    final k = used[i] < 0 ? 5 : used[i];
    if (k >= 2) gates[i] = min(k, pods.length - 1);
  }
  return Level(w, h, pic, c, pods, cols, gates, sol);
}

/// Tablodaki bölümler ölçülerek seçildi; sonrası aynı zorlukta aynadaki eşleriyle sürer.
Level levelFor(int n) {
  final len = picks.length;
  if (n <= len) return candidate(n, picks[n - 1])!;
  final from = len - 99 + (n - len - 1) % 100;
  return flip(candidate(from, picks[from - 1])!);
}

/// Pazartesi kolay, pazar zor.
Level dailyFor(int day) => flip(levelFor(16 + (day + 3) % 7 * 12 + day ~/ 7 % 12));

/// Aynadaki eşi: aynı zorluk, başka görünüm.
Level flip(Level l) => Level(l.w, l.h, l.pic, [for (var i = 0; i < l.cells.length; i++) l.cells[i ~/ l.w * l.w + l.w - 1 - i % l.w]], l.pods, l.cols, [l.gates[0], l.gates[3], l.gates[2], l.gates[1]],
    [for (final (id, s) in l.sol) (id, s.isOdd ? 4 - s : s)], !l.mirror);
