import 'dart:math';

import 'package:turlo/game/level.dart';
import 'package:turlo/game/round.dart';

Round copy(Round r) => Round.of(r);

/// Göze ilk çarpanı yapan oyuncu: dolduran hamle varsa onu, yoksa en çok toplayanı seçer. `noise`: rastgele oynama olasılığı.
bool obvious(Level l, int seed, [double noise = 0]) {
  final rng = Random(seed), r = Round(l);
  while (!r.won && !r.stuck) {
    final o = [for (final id in r.ready) for (final s in r.free) (id, s, r.peek(id, s).length / r.left[id] + rng.nextDouble() * .05)];
    final b = rng.nextDouble() < noise ? o[rng.nextInt(o.length)] : o.reduce((a, b) => a.$3 >= b.$3 ? a : b);
    r.send(b.$1, b.$2);
  }
  return r.won;
}

/// Konum ne kadar iyi: bekleyen vagon kenar kapatır, dolmasına az kalan daha az kötüdür.
double value(Round r) {
  if (r.won) return 1000;
  if (r.stuck) return -1000;
  var v = r.done * 3.0;
  for (final id in r.at) {
    if (id >= 0) v -= 4 + 3 * r.left[id] / r.l.pods[id].cap;
  }
  var best = 0.0;
  for (final id in r.ready) {
    for (final s in r.free) {
      best = max(best, r.peek(id, s).length / r.left[id]);
    }
  }
  return v + best * 4;
}

/// Zincirleri de hesaba katarak bir hamle sonrasını düşünen oyuncu.
bool careful(Level l, int seed, [double noise = 0]) {
  final rng = Random(seed), r = Round(l);
  while (!r.won && !r.stuck) {
    final o = [for (final id in r.ready) for (final s in r.free) (id, s)];
    if (rng.nextDouble() < noise) {
      final (id, s) = o[rng.nextInt(o.length)];
      r.send(id, s);
      continue;
    }
    var best = o.first, bv = -1e9;
    for (final (id, s) in o) {
      final v = value(copy(r)..send(id, s)) + rng.nextDouble();
      if (v > bv) {
        bv = v;
        best = (id, s);
      }
    }
    r.send(best.$1, best.$2);
  }
  return r.won;
}

/// Gerçekten plan yapan oyuncu: her hamlede en iyi görünen [wide] yolu [deep] hamle ileriye kadar dener.
bool planner(Level l, int seed, {int deep = 3, int wide = 6}) {
  final rng = Random(seed), r = Round(l);
  while (!r.won && !r.stuck) {
    var front = <(double, Round)>[(0, r)];
    for (var d = 0; d < deep; d++) {
      final next = <(double, Round)>[];
      for (final (v, q) in front) {
        if (q.won || q.stuck) {
          if (q.won) next.add((v, q));
          continue;
        }
        for (final id in q.ready) {
          for (final s in q.free) {
            final c = Round.of(q)..send(id, s);
            next.add((value(c) + rng.nextDouble(), c));
          }
        }
      }
      if (next.isEmpty) return false;
      next.sort((a, b) => b.$1.compareTo(a.$1));
      front = next.take(wide).toList();
    }
    final (_, id, s) = front.first.$2.log[r.log.length];
    r.send(id, s);
  }
  return r.won;
}

double rate(Level l, bool Function(Level, int) f, int n, [int from = 0]) => [for (var s = from; s < from + n; s++) f(l, s)].where((w) => w).length / n;

/// Göze ilk çarpanı yapan en çok bu kadar geçebilir. Oyuncular saçmalamaz: ölçümde rastgele hamle yoktur.
double goal(int n) => isHard(n) ? 0 : curve(n, const [(3, 1), (4, .7), (5, .5), (6, .3), (8, .15), (12, .05), (25, 0)]);

/// Yalnız bir hamle sonrasını düşünenin hedefi.
double goalCareful(int n) => (curve(n, const [(3, 1), (4, .9), (5, .8), (6, .7), (10, .5), (15, .35), (25, .2), (50, .12), (120, .06)]) + (isHard(n) ? -.2 : n > 10 && n % 5 == 1 ? .15 : 0)).clamp(0, 1);

/// Üç hamle ileriyi planlayan en az bu kadar geçebilmeli: bölüm zor ama haklıdır.
double goalPlanner(int n) => curve(n, const [(4, 1), (10, .9), (30, .8), (100, .6), (300, .4)]);
