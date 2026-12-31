// Her bölüm için adaylar üretir, zorluk hedefine en yakın olanı picks.dart'a yazar: flutter test tool/pick_test.dart
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/picks.dart';
import 'package:turlo/game/round.dart';

import 'bot.dart';

/// ONLY=10,13 verilirse yalnız o bölümler yeniden seçilir. SEC: bölüm başına en çok süre.
const only = String.fromEnvironment('ONLY');
const total = 300, sec = int.fromEnvironment('SEC', defaultValue: 16), jobs = 14;

/// Tanıtım bölümünde yeni kural bulunur; bekleme sırası ekrana tam sığar.
bool shows(int n, Level l) => l.cols.every((c) => c.length <= 10) && (n != gateFrom || l.gates.any((g) => g > 0)) && (n != rockFrom || l.cells.contains(stone)) && (n != iceFrom || l.pods.any((p) => p.ice > 0));

void main() => test('seç', () async {
      final t = Stopwatch()..start(), list = only.isEmpty ? [for (var n = 1; n <= total; n++) n] : [for (final s in only.split(',')) int.parse(s)];
      final parts = await Future.wait([
        for (var j = 0; j < jobs; j++)
          Isolate.run(() {
            final out = <(int, int, double, double, double, int)>[];
            for (final n in list.indexed.where((e) => e.$1 % jobs == j).map((e) => e.$2)) {
              final wm = goal(n), wc = goalCareful(n), wp = goalPlanner(n), u = Stopwatch()..start();
              var best = -1, bd = 99.0, bm = 0.0, bc = 0.0, bp = 0.0, seen = 0;
              for (var k = 0; bd > .07 && u.elapsedMilliseconds < sec * 1000; k++) {
                final l = candidate(n, k);
                if (l == null || !solves(l) || !shows(n, l)) continue;
                seen++;
                // Ucuz ölçümler önce: çoğu aday burada elenir.
                double miss(double m, double c, double p) => max(0, m - wm) * 1.5 + (n < 4 ? 0 : (c - wc).abs()) + max(0, wp - p) * 1.2;
                if (miss(rate(l, obvious, 6, 900), wc, 1) > bd) continue;
                final m = rate(l, obvious, 20, 100);
                if (miss(m, rate(l, careful, 6, 900), 1) > bd + .15) continue;
                final c = rate(l, careful, 20, 500);
                if (miss(m, c, 1) > bd) continue;
                final p = rate(l, planner, 8, 300);
                if (miss(m, c, p) > bd) continue;
                // Şansla iyi görünen aday başka denemelerle bir kez daha ölçülür.
                final m2 = (m + rate(l, obvious, 40, 4000) * 2) / 3, c2 = (c + rate(l, careful, 20, 4000)) / 2, p2 = (p + rate(l, planner, 8, 4000)) / 2, d = miss(m2, c2, p2);
                if (d < bd) (bd, best, bm, bc, bp) = (d, k, m2, c2, p2);
              }
              out.add((n, best, bm, bc, bp, seen));
            }
            return out;
          })
      ]);
      final all = parts.expand((e) => e).toList()..sort((a, b) => a.$1 - b.$1);
      print('bulunamayan: ${[for (final e in all) if (e.$2 < 0) e.$1]}');
      expect(all.every((e) => e.$2 >= 0), true);
      final now = List.of(picks);
      for (final e in all) {
        now[e.$1 - 1] = e.$2;
        if (only.isNotEmpty || e.$1 <= 30) print('${e.$1}${isHard(e.$1) ? '*' : ''}: bakan ${(e.$3 * 100).round()}/${(goal(e.$1) * 100).round()} bir adım ${(e.$4 * 100).round()}/${(goalCareful(e.$1) * 100).round()} plancı ${(e.$5 * 100).round()}/${(goalPlanner(e.$1) * 100).round()} aday ${e.$6}');
      }
      File('lib/game/picks.dart').writeAsStringSync('/// tool/pick_test.dart üretir; elle değiştirme.\nconst picks = [${now.join(', ')}];\n');
      print('${t.elapsed.inSeconds} sn');
    }, timeout: const Timeout(Duration(minutes: 12)));
