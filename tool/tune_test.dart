// Seçilmiş bölümlerin ölçümü: flutter test tool/tune_test.dart
// ignore_for_file: avoid_print
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/game/level.dart';

import 'bot.dart';

void main() => test('ölç', () async {
      final o = (await Future.wait([
        for (var j = 0; j < 12; j++)
          Isolate.run(() => [
                for (var n = 1 + j; n <= 330; n += 12)
                  () {
                    final t = Stopwatch()..start(), l = levelFor(n), ms = t.elapsedMilliseconds;
                    return (n, l.tiles, l.pods.length, l.pods.map((p) => p.color).toSet().length, rate(l, obvious, 20, 7000), rate(l, careful, 12, 7000), rate(l, planner, 5, 7000), ms);
                  }()
              ])
      ]))
          .expand((e) => e)
          .toList()
        ..sort((a, b) => a.$1 - b.$1);
      for (final (a, b) in [(1, 3), (4, 5), (6, 9), (10, 19), (20, 39), (40, 69), (70, 99), (100, 149), (150, 199), (200, 249), (250, 300), (301, 330)]) {
        final v = o.where((e) => e.$1 >= a && e.$1 <= b).toList();
        String avg(num Function((int, int, int, int, double, double, double, int)) f) => (v.map(f).reduce((x, y) => x + y) / v.length).toStringAsFixed(0);
        print('bölüm $a-$b: blok ${avg((e) => e.$2)}, vagon ${avg((e) => e.$3)}, renk ${avg((e) => e.$4)} | bakan %${avg((e) => e.$5 * 100)} bir adım düşünen %${avg((e) => e.$6 * 100)} plancı %${avg((e) => e.$7 * 100)} | üretim en çok ${v.map((e) => e.$8).reduce((x, y) => x > y ? x : y)} ms');
      }
      print('kolay kalan: ${[for (final e in o) if (e.$5 > goal(e.$1) + .2) '${e.$1}(${(e.$5 * 100).round()})'].join(', ')}');
      print('haksız kalan: ${[for (final e in o) if (e.$7 < .2) '${e.$1}(${(e.$7 * 100).round()})'].join(', ')}');
      print('kısa kalan: ${[for (final e in o) if (e.$1 > 20 && e.$3 < 8) '${e.$1}(${e.$3})'].join(', ')}');
    }, timeout: const Timeout(Duration(minutes: 5)));
