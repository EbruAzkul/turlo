// ignore_for_file: avoid_print
import 'dart:isolate';
import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/round.dart';
import 'bot.dart';

void main() => test('dağılım', () async {
      final o = await Future.wait([
        for (final n in [2, 3, 5, 7, 10, 14, 18, 25, 35, 50, 80, 120, 160, 200, 280])
          Isolate.run(() {
            final a = <double>[], b = <double>[];
            var bad = 0, no = 0, tiles = 0, pods = 0, colors = 0;
            final t = Stopwatch()..start();
            for (var k = 0; k < 40 && t.elapsedMilliseconds < 40000; k++) {
              final l = candidate(n, k);
              if (l == null) {
                no++;
                continue;
              }
              if (!solves(l)) bad++;
              tiles += l.tiles;
              pods += l.pods.length;
              colors += l.pods.map((p) => p.color).toSet().length;
              a.add(rate(l, obvious, 12));
              b.add(rate(l, careful, 8));
            }
            a.sort();
            b.sort();
            String q(List<double> v) => v.isEmpty ? '-' : [0, .25, .5, .75, 1].map((f) => (v[(f * (v.length - 1)).round()] * 100).round()).join('/');
            final m = a.isEmpty ? 1 : a.length;
            return 'n=$n olmadı $no yanlış $bad | blok ${tiles ~/ m} vagon ${pods ~/ m} renk ${colors ~/ m} | açgözlü ${q(a)} | dikkatli ${q(b)} | ${t.elapsedMilliseconds} ms';
          })
      ]);
      o.forEach(print);
    }, timeout: const Timeout(Duration(minutes: 3)));
