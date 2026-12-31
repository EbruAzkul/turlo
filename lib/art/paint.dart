import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' hide TextStyle;

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../game/level.dart';
import 'skin.dart';

const white = Color(0xFFFFFFFF), ink = Color(0xFF1B1633);

Color blockColor(int v) => v == stone ? rock : paints[v];

/// Renk ayırt etmeyi kolaylaştıran on üç işaret.
void drawMark(Canvas c, Offset m, double r, int i, Color color) {
  final f = Paint()..color = color, s = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = r * .5;
  Path poly(int n, double a, [double k = 1]) => Path()..addPolygon([for (var j = 0; j < n; j++) m + Offset.fromDirection(a + j * 2 * pi / n, r * (j.isOdd ? k : 1))], true);
  switch (i) {
    case 0:
      c.drawCircle(m, r * .75, f);
    case 1:
      c.drawCircle(m, r * .7, s);
    case 2:
      c.drawPath(poly(3, -pi / 2), f);
    case 3:
      c.drawRect(Rect.fromCircle(center: m, radius: r * .7), f);
    case 4:
      c.drawPath(poly(10, -pi / 2, .45), f);
    case 5:
      c.drawPath(poly(4, 0), f);
    case 6:
      c.drawLine(m - Offset(r * .8, 0), m + Offset(r * .8, 0), s);
      c.drawLine(m - Offset(0, r * .8), m + Offset(0, r * .8), s);
    case 7:
      c.drawLine(m - Offset(r * .8, 0), m + Offset(r * .8, 0), s);
    case 8:
      c.drawLine(m - Offset(0, r * .8), m + Offset(0, r * .8), s);
    case 9:
      c.drawLine(m - Offset(r * .65, r * .65), m + Offset(r * .65, r * .65), s);
      c.drawLine(m + Offset(-r * .65, r * .65), m + Offset(r * .65, -r * .65), s);
    case 10:
      c.drawPath(poly(3, pi / 2), f);
    case 11:
      c.drawCircle(m - Offset(r * .55, 0), r * .4, f);
      c.drawCircle(m + Offset(r * .55, 0), r * .4, f);
    default:
      c.drawPath(Path()..addPolygon([m + Offset(-r * .8, r * .4), m - Offset(0, r * .5), m + Offset(r * .8, r * .4)], false), s);
  }
}

Color inkOn(Color c) => c.computeLuminance() > .36 ? ink : white;

/// Bütün blokların hazır resmi; tahta her karede bundan tek çağrıyla çizilir.
class Tiles {
  static const px = 48.0;
  static final _im = <bool, Image>{};

  /// Arka plandan dönünce ekran kartı resmi silmiş olabilir.
  static void drop() {
    for (final i in _im.values) {
      i.dispose();
    }
    _im.clear();
  }

  static Image of(bool symbols) => _im[symbols] ??= _make(symbols);

  static Image _make(bool symbols) {
    final r = PictureRecorder(), c = Canvas(r);
    for (var i = 0; i < 14; i++) {
      final v = i == 13 ? stone : i, color = blockColor(v), o = Offset(i * px, 0);
      final all = RRect.fromRectAndRadius(o + const Offset(2, 2) & const Size(px - 4, px - 4), const Radius.circular(9));
      c.drawRRect(all, Paint()..color = v == 1 ? const Color(0xFFB4BCE0) : v == 0 ? const Color(0xFF15102A) : mix(color, ink, .36));
      final top = RRect.fromRectAndRadius(o + const Offset(2, 2) & const Size(px - 4, px - 10), const Radius.circular(9));
      c.drawRRect(top, Paint()..shader = Gradient.linear(o, o + const Offset(0, px), [mix(color, white, v == 0 ? .16 : .2), color]));
      c.drawRRect(RRect.fromRectAndRadius(o + const Offset(7, 6) & const Size(px - 14, 7), const Radius.circular(4)), Paint()..color = white.withValues(alpha: v == 0 ? .2 : .42));
      if (v == stone) {
        final p = Paint()
          ..color = const Color(0xFF5B6480)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5;
        c.drawPath(Path()..addPolygon([o + const Offset(12, 14), o + const Offset(22, 23), o + const Offset(17, 32), o + const Offset(29, 38)], false), p);
        c.drawPath(Path()..addPolygon([o + const Offset(22, 23), o + const Offset(36, 18)], false), p);
      } else if (symbols) {
        drawMark(c, o + const Offset(px / 2, px / 2 - 1), 12, i, inkOn(color).withValues(alpha: .8));
      }
    }
    final p = r.endRecording(), im = p.toImageSync((px * 14).round(), px.round());
    p.dispose();
    return im;
  }
}

/// Tek seferde çizilecek blokları biriktirir.
class TileBatch {
  final Float32List _x, _r;
  int n = 0;
  TileBatch(int cap)
      : _x = Float32List(cap * 4),
        _r = Float32List(cap * 4);

  void add(int v, Offset m, double size, [double turn = 0]) {
    if (n * 4 >= _x.length || size <= 0) return;
    final k = size / Tiles.px, a = cos(turn) * k, b = sin(turn) * k, i = n * 4, h = Tiles.px / 2;
    _x[i] = a;
    _x[i + 1] = b;
    _x[i + 2] = m.dx - a * h + b * h;
    _x[i + 3] = m.dy - b * h - a * h;
    _r[i] = (v == stone ? 13 : v) * Tiles.px;
    _r[i + 1] = 0;
    _r[i + 2] = _r[i] + Tiles.px;
    _r[i + 3] = Tiles.px;
    n++;
  }

  void draw(Canvas c, bool symbols) {
    if (n == 0) return;
    c.drawRawAtlas(Tiles.of(symbols), Float32List.sublistView(_x, 0, n * 4), Float32List.sublistView(_r, 0, n * 4), null, null, null, Paint()..filterQuality = FilterQuality.medium);
  }
}

/// Hazır resim, `box` içine ortalanır. `show`: blokların kaçta kaçı yerleşti.
void drawPic(Canvas c, Rect box, int w, int h, List<int> cells, {double show = 1, bool symbols = false}) {
  final u = min(box.width / w, box.height / h), o = box.center - Offset(w * u / 2, h * u / 2), b = TileBatch(cells.length);
  for (var i = 0; i < cells.length; i++) {
    if (cells[i] < 0) continue;
    final x = i % w, y = i ~/ w, k = show >= 1 ? 1.0 : ((show * 1.35 - (x + y) / (w + h)) / .35).clamp(0.0, 1.0);
    if (k > 0) b.add(cells[i], o + Offset((x + .5) * u, (y + .5) * u - (1 - k) * u * 3), u * (k < 1 ? sin(k * pi * .62) / sin(pi * .62) : 1));
  }
  b.draw(c, symbols);
}

final _texts = <(String, int), TextPainter>{};

/// Sık kullanılan kısa yazılar yeniden ölçülmez.
void drawText(Canvas c, String s, Offset m, double size, Color color) {
  final key = (s, color.toARGB32());
  if (_texts.length > 400) {
    for (final t in _texts.values) {
      t.dispose();
    }
    _texts.clear();
  }
  final t = _texts[key] ??= TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: s, style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w900, fontSize: 28, height: 1, color: color)))..layout();
  c.save();
  c.translate(m.dx, m.dy);
  c.scale(size / 28);
  t.paint(c, Offset(-t.width / 2, -t.height / 2));
  c.restore();
}

/// Vagonların hazır resimleri: gövde bir kez çizilir, her karede yalnız resim ve sayı basılır.
class PodArt {
  static const px = 120.0, box = 180.0;
  static final _im = <(int, int, bool, bool, bool), Image>{};

  static void drop() {
    for (final i in _im.values) {
      i.dispose();
    }
    _im.clear();
  }

  static Image of(int color, int aim, bool symbols, bool dim, bool ice) => _im[(color, aim, symbols, dim, ice)] ??= () {
        final r = PictureRecorder();
        _body(Canvas(r), const Offset(box / 2, box / 2), px, color, aim, symbols, dim, ice);
        final p = r.endRecording(), im = p.toImageSync(box.round(), box.round());
        p.dispose();
        return im;
      }();

  static void _body(Canvas c, Offset m, double z, int color, int aim, bool symbols, bool dim, bool ice) {
    final base = paints[color], r = Radius.circular(z * .3), text = inkOn(base), b = Rect.fromCenter(center: m, width: z, height: z);
    c.drawRRect(RRect.fromRectAndRadius(b.shift(Offset(0, z * .07)), r), Paint()..color = ink.withValues(alpha: .3));
    if (aim >= 0) {
      final d = aims[aim], side = Offset(-d.dy, d.dx) * z * .2, tip = m + d * z * .62;
      c.drawPath(Path()..addPolygon([m + side * 1.5, tip + side, tip - side, m - side * 1.5], true), Paint()..color = mix(base, ink, .45));
    }
    c.drawRRect(RRect.fromRectAndRadius(b, r), Paint()..color = color == 1 ? const Color(0xFFAEB7DE) : mix(base, ink, .42));
    final face = Rect.fromLTWH(b.left + z * .05, b.top + z * .04, z * .9, z * .83);
    c.drawRRect(RRect.fromRectAndRadius(face, Radius.circular(z * .26)), Paint()..shader = Gradient.linear(face.topCenter, face.bottomCenter, [mix(base, white, color == 0 ? .2 : .3), base]));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(face.left + z * .13, face.top + z * .06, z * .64, z * .12), Radius.circular(z * .06)), Paint()..color = white.withValues(alpha: .45));
    if (symbols && !ice) drawMark(c, m + Offset(0, z * .27), z * .1, color, text);
    if (dim) c.drawRRect(RRect.fromRectAndRadius(b, r), Paint()..color = ink.withValues(alpha: dimmed));
    if (!ice) return;
    c.drawRRect(RRect.fromRectAndRadius(b.inflate(z * .03), r), Paint()..shader = Gradient.linear(b.topLeft, b.bottomRight, const [Color(0xD9DDF6FF), Color(0x997FCBF5)]));
    c.drawRRect(RRect.fromRectAndRadius(b.inflate(z * .02), r), Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = z * .05);
    final p = Paint()
      ..color = const Color(0xFF3B7FC4)
      ..strokeWidth = z * .05
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final d = Offset.fromDirection(i * pi / 3 + pi / 6, z * .13), k = m - Offset(0, z * .22);
      c.drawLine(k - d, k + d, p);
    }
  }

  static const dimmed = .1;

  /// Kenarların içeriye bakan yönü: alt, sağ, üst, sol.
  static const aims = [Offset(0, -1), Offset(-1, 0), Offset(0, 1), Offset(1, 0)];
}

/// Vagon. `aim`: bulunduğu kenar; sırada bekliyorsa -1.
void drawPod(Canvas c, Offset m, double z, int color, int left, {int aim = -1, bool symbols = false, int ice = 0, bool dim = false}) {
  final k = z / PodArt.px * PodArt.box;
  c.drawImageRect(PodArt.of(color, aim, symbols, dim, ice > 0), const Rect.fromLTWH(0, 0, PodArt.box, PodArt.box), Rect.fromCenter(center: m, width: k, height: k), Paint()..filterQuality = FilterQuality.medium);
  if (ice > 0) return drawText(c, '$ice', m + Offset(0, z * .16), z * .44, const Color(0xFF1D4F8A));
  final text = inkOn(paints[color]);
  drawText(c, '$left', m + Offset(0, symbols ? -z * .06 : z * .03), z * .46, dim ? mix(text, ink, PodArt.dimmed) : text);
}

/// Patlayan parça topluluğu.
class Blast {
  final Offset at;
  final double t0, size;
  final Color color;
  final int n, seed;
  const Blast(this.at, this.t0, this.size, this.color, this.n, this.seed);
  static const life = .8;
}

void drawBlasts(Canvas c, List<Blast> l, double t) {
  for (final b in l) {
    final q = (t - b.t0) / Blast.life;
    if (q < 0 || q > 1) continue;
    final ring = min(1.0, q * 2.6);
    if (ring < 1 && b.n > 12) {
      final e = 1 - pow(1 - ring, 3).toDouble(), r = b.size * (.7 + 1.3 * e);
      c.drawCircle(b.at, r, Paint()
        ..color = white.withValues(alpha: .9 * (1 - ring))
        ..style = PaintingStyle.stroke
        ..strokeWidth = b.size * .22 * (1 - ring));
    }
    final r = Random(b.seed), pos = Float32List(b.n * 12), col = Int32List(b.n * 6), s = t - b.t0;
    var p = 0, k = 0;
    for (var i = 0; i < b.n; i++) {
      final a = r.nextDouble() * pi * 2, v = b.size * (1.6 + r.nextDouble() * 5.2), z = b.size * (.08 + r.nextDouble() * .16) * (1 - q * .6), d = v * (1 - exp(-3.2 * s)) / 3.2 + b.size * .3;
      final x = b.at.dx + cos(a) * d, y = b.at.dy + sin(a) * d + b.size * 4.5 * s * s, w = r.nextDouble() * 6 + s * (r.nextDouble() - .5) * 22, li = r.nextDouble();
      final cc = (li > .6 ? mix(b.color, white, .6) : li < .2 ? mix(b.color, ink, .25) : b.color).withValues(alpha: (1 - q * q).clamp(0, 1)).toARGB32();
      final e = [for (var j = 0; j < 4; j++) Offset(x + cos(w + j * pi / 2) * z, y + sin(w + j * pi / 2) * z * .75)];
      for (final j in const [0, 1, 2, 0, 2, 3]) {
        pos[p++] = e[j].dx;
        pos[p++] = e[j].dy;
        col[k++] = cc;
      }
    }
    final v = Vertices.raw(VertexMode.triangles, pos, colors: col);
    c.drawVertices(v, BlendMode.dst, Paint());
    v.dispose();
  }
}
