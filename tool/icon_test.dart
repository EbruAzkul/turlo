// Uygulama ikonları ve mağaza görseli: flutter test tool/icon_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/art/skin.dart';
import 'package:turlo/ui/home.dart';
import 'package:turlo/ui/kit.dart';
import 'dart:ui' as ui;

Future<void> save(String path, int w, int h, void Function(Canvas) f) async {
  final r = ui.PictureRecorder();
  f(Canvas(r));
  final b = await (await r.endRecording().toImage(w, h)).toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(b!.buffer.asUint8List());
}

void ground(Canvas c, Size z) => c.drawRect(Offset.zero & z, Paint()..shader = const RadialGradient(colors: [Color(0xFF8FA5FF), Color(0xFF4A45C9)], radius: .8).createShader(Offset.zero & z));

Future<void> icon(String path, int n) => save(path, n, n, (c) {
      ground(c, Size.square(n.toDouble()));
      LogoPainter(skins[0], name: false).paint(c, Size.square(n.toDouble()));
    });

void main() => testWidgets('ikon', (t) async {
      await t.runAsync(() async {
        await (FontLoader('Roboto')..addFont(rootBundle.load('assets/font/roboto-black.ttf'))).load();
        for (final (d, n) in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]) {
          await icon('android/app/src/main/res/mipmap-$d/ic_launcher.png', n);
        }
        for (final n in [192, 512]) {
          await icon('web/icons/Icon-$n.png', n);
          await icon('web/icons/Icon-maskable-$n.png', n);
        }
        await icon('web/favicon.png', 32);
        await icon('magaza/ikon-512.png', 512);
        await save('magaza/one-cikan-1024x500.png', 1024, 500, (c) {
          ground(c, const Size(1024, 500));
          c.save();
          c.translate(560, 20);
          LogoPainter(skins[0], name: false).paint(c, const Size(460, 460));
          c.restore();
          final tp = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: 'TURLO', style: txt(150, const Color(0xFFFFFFFF), gap: 6)))..layout();
          tp.paint(c, const Offset(56, 160));
        });
      });
    });
