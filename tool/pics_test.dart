// Resimlerin toplu görünümü: flutter test tool/pics_test.dart --dart-define=OUT=C:/... --dart-define=W=14
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide paints;
import 'package:turlo/art/skin.dart';
import 'package:turlo/game/level.dart';
import 'package:turlo/game/pics.dart';

void main() => testWidgets('resimler', (t) async {
      const w = int.fromEnvironment('W', defaultValue: 14), h = w * 106 ~/ 100, u = 150 / w, across = 13;
      final r = PictureRecorder(), c = Canvas(r)..drawColor(const Color(0xFF46519E), BlendMode.src);
      for (var p = 0; p < pics.length; p++) {
        final o = Offset(p % across * 162 + 8, p ~/ across * 172 + 8), g = raster(p, w, h);
        for (var i = 0; i < g.length; i++) {
          if (g[i] >= 0) c.drawRRect(RRect.fromRectAndRadius(o + Offset(i % w * u, i ~/ w * u) & Size(u - .8, u - .8), const Radius.circular(2)), Paint()..color = paints[g[i]]);
        }
      }
      await t.runAsync(() async {
        final b = await (await r.endRecording().toImage(across * 162 + 8, (pics.length / across).ceil() * 172 + 8)).toByteData(format: ImageByteFormat.png);
        File(const String.fromEnvironment('OUT')).writeAsBytesSync(b!.buffer.asUint8List());
      });
    });
