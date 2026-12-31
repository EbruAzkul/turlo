// Ses efektlerini üretir: dart run tool/make_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 22050;

void wav(String name, double sec, double Function(double t) f) {
  final n = (sec * rate).round(), d = ByteData(44 + n * 2);
  void s(int o, String v) {
    for (var i = 0; i < v.length; i++) {
      d.setUint8(o + i, v.codeUnitAt(i));
    }
  }

  s(0, 'RIFF');
  d.setUint32(4, 36 + n * 2, Endian.little);
  s(8, 'WAVEfmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little);
  d.setUint16(22, 1, Endian.little);
  d.setUint32(24, rate, Endian.little);
  d.setUint32(28, rate * 2, Endian.little);
  d.setUint16(32, 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  s(36, 'data');
  d.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    final t = i / rate, edge = min(1.0, (n - i) / (rate * .02));
    d.setInt16(44 + i * 2, (f(t).clamp(-1.0, 1.0) * edge * 30000).round(), Endian.little);
  }
  File('assets/sfx/$name.wav').writeAsBytesSync(d.buffer.asUint8List());
}

double tone(double f, double t) => sin(2 * pi * f * t);

/// Telli saz tınısı.
double pluck(double f, double t, [double decay = 7]) =>
    t < 0 ? 0 : exp(-t * decay) * min(1, t * 400) * (tone(f, t) * .6 + tone(f * 2, t) * .25 * exp(-t * 6) + tone(f * 3, t) * .15 * exp(-t * 12));

void main() {
  final r = Random(9);
  double noise() => r.nextDouble() * 2 - 1;
  double Function(double) soft() {
    var y = 0.0;
    return (k) => y += (noise() - y) * k;
  }

  final n1 = soft(), n2 = soft(), n3 = soft(), n4 = soft();
  // Bloklar toplandıkça beşli dizide yükselen kısa damlalar.
  const scale = [392.0, 440.0, 523.3, 587.3, 659.3, 784.0, 880.0, 1046.5, 1174.7, 1318.5, 1568.0, 1760.0];
  for (var i = 0; i < 12; i++) {
    final f = scale[i];
    wav('al${i + 1}', .13, (t) => exp(-t * 34) * min(1, t * 900) * (tone(f * (1 + .25 * exp(-t * 90)), t) * .42 + tone(f * 2, t) * .1));
  }
  wav('kalk', .22, (t) => sin(pi * min(1, t / .22)) * (n1(.1 + t * 1.2) * .6 + tone(240 + t * 900, t) * .16));
  wav('engel', .16, (t) => exp(-t * 34) * (tone(150, t) * .7 + n2(.3) * .5));
  wav('park', .24, (t) => exp(-t * 24) * (tone(262, t) * .4 + tone(392, t) * .25) + (t < .05 ? 0 : exp(-(t - .05) * 60) * n2(.25) * .3));
  wav('tas', .3, (t) => exp(-t * 24) * n3(.35) * 1.1 + exp(-t * 60) * tone(180, t) * .4);
  wav('buz', .6, (t) => [for (var k = 0; k < 5; k++) (k * .05, 1500.0 + k * 370)].fold(0.0, (a, g) => a + (t < g.$1 ? 0 : exp(-(t - g.$1) * 18) * tone(g.$2, t) * .14)) + exp(-t * 40) * n4(.5) * .4);
  // Dolan vagon: üst üste geldikçe tizleşen parlak akor.
  for (var i = 0; i < 4; i++) {
    final f = [523.3, 587.3, 659.3, 784.0][i];
    wav('dolu${i + 1}', .6, (t) => [(1.0, .0), (1.26, .035), (1.5, .07), (2.0, .11)].fold(0.0, (a, g) => a + pluck(f * g.$1, t - g.$2, 7) * .3) + exp(-t * 26) * tone(130, t) * .3);
  }
  wav('sontur', .8, (t) => [(523.3, .0), (659.3, .09), (784.0, .18), (1046.5, .27)].fold(0.0, (a, g) => a + pluck(g.$1, t - g.$2, 6) * .34));
  wav('dugme', .07, (t) => exp(-t * 70) * tone(520, t) * .4);
  wav('hediye', .9, (t) => (pluck(587.3, t, 5) + pluck(740, t - .08, 5) + pluck(880, t - .16, 5) + pluck(1174.7, t - .26, 4)) * .42);
  wav('kazandi', 1.7, (t) => (pluck(261.6, t, 2.4) + pluck(523.3, t, 3) + pluck(659.3, t - .12, 3) + pluck(784, t - .24, 3) + pluck(1046.5, t - .38, 2.2) * 1.2) * .36);
  wav('takildi', .8, (t) => (pluck(293.7, t, 5) + pluck(233.1, t - .17, 4)) * .5);
}
