// Bölümlerin toplu görünümü: flutter test tool/bolum_test.dart --dart-define=OUT=C:/... --dart-define=FROM=1 --dart-define=STEP=1
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide paints;
import 'package:turlo/art/skin.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/picks.dart';

void main() => testWidgets('bölümler', (t) async {
      const from = int.fromEnvironment('FROM', defaultValue: 1), step = int.fromEnvironment('STEP', defaultValue: 1), across = 13;
      final r = PictureRecorder(), c = Canvas(r)..drawColor(const Color(0xFF46519E), BlendMode.src);
      for (var p = 0; p < 78; p++) {
        final n = from + p * step, l = n <= picks.length ? levelFor(n) : [for (var k = 0; k < 9; k++) candidate(n, k)].nonNulls.first, u = 150 / (l.w > l.h ? l.w : l.h);
        final o = Offset(p % across * 162 + 8, p ~/ across * 172 + 8);
        for (var i = 0; i < l.cells.length; i++) {
          if (l.cells[i] >= 0) c.drawRRect(RRect.fromRectAndRadius(o + Offset(i % l.w * u, i ~/ l.w * u) & Size(u - .8, u - .8), const Radius.circular(2)), Paint()..color = l.cells[i] == stone ? rock : paints[l.cells[i]]);
        }
      }
      await t.runAsync(() async {
        final b = await (await r.endRecording().toImage(across * 162 + 8, 6 * 172 + 8)).toByteData(format: ImageByteFormat.png);
        File(const String.fromEnvironment('OUT')).writeAsBytesSync(b!.buffer.asUint8List());
      });
    });
