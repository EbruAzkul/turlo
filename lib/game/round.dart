import 'dart:math';

import 'level.dart';

enum What { go, take, crack, full, wait, melt, gate }

/// Hamlenin sonucunda sırayla olan şeyler; ekran bunları canlandırır.
class Ev {
  final What what;
  final int pod, side, line, cell;
  const Ev(this.what, this.pod, {this.side = -1, this.line = -1, this.cell = -1});
}

enum Act { send, move, magnet }

/// Oynanan bölüm. Şans ve süre yoktur: aynı hamleler her zaman aynı sonucu verir.
/// Vagon bir kenara gönderilir, oradan gördüğü kendi rengini toplar. Dolarsa gider;
/// dolmazsa orada bekler ve kenarı kilitler. Önü sonradan açılırsa kendiliğinden toplar.
class Round {
  final Level l;
  final Track track;
  final List<int> cells, left;
  final List<List<int>> cols;

  /// Kenarda bekleyen vagon; -1 boş.
  final at = [-1, -1, -1, -1];

  /// Kenardaki vagonlar, yeniden eskiye.
  final List<int> _order = [];
  final List<(Act, int, int)> log = [];
  int done = 0;

  Round(this.l)
      : track = Track(l.w, l.h, l.mirror),
        cells = List.of(l.cells),
        left = [for (final p in l.pods) p.cap],
        cols = [for (final c in l.cols) List.of(c)];

  /// Aynı durumdan başlayan bağımsız kopya; ileriyi denemek için.
  Round.of(Round r)
      : l = r.l,
        track = r.track,
        cells = List.of(r.cells),
        left = List.of(r.left),
        cols = [for (final c in r.cols) List.of(c)],
        done = r.done {
    at.setAll(0, r.at);
    _order.addAll(r._order);
    log.addAll(r.log);
  }

  bool get won => done == l.pods.length;
  int get moves => log.length;
  int get tiles => cells.where((c) => c >= 0).length;

  /// Resmin yüzde kaçı temizlendi?
  int get percent => 100 - (tiles * 100 / l.tiles).ceil();
  int iceOf(int id) => max(0, l.pods[id].ice - done);
  int gateOf(int side) => max(0, l.gates[side] - done);
  bool isFront(int id) => cols.any((c) => c.isNotEmpty && c.first == id);
  Iterable<int> get ready => [for (final c in cols) if (c.isNotEmpty && iceOf(c.first) == 0) c.first];
  bool open(int side) => at[side] < 0 && gateOf(side) == 0;
  Iterable<int> get free => [for (var i = 0; i < 4; i++) if (open(i)) i];

  /// Yapılacak hamle kalmadı.
  bool get stuck => !won && (free.isEmpty || ready.isEmpty);
  List<int> peek(int id, int side) => track.peek(cells, side, l.pods[id].color, left[id]);

  bool can(int id, int side) => open(side) && isFront(id) && iceOf(id) == 0;

  List<Ev> send(int id, int side) {
    if (!can(id, side)) return const [];
    log.add((Act.send, id, side));
    cols.firstWhere((c) => c.isNotEmpty && c.first == id).removeAt(0);
    return _place(id, side);
  }

  /// Yardımcı: bekleyen vagonu boş bir kenara taşır.
  List<Ev> move(int id, int side) {
    if (!at.contains(id) || !open(side)) return const [];
    log.add((Act.move, id, side));
    at[at.indexOf(id)] = -1;
    _order.remove(id);
    return _place(id, side);
  }

  List<Ev> _place(int id, int side) {
    at[side] = id;
    _order.insert(0, id);
    final out = [Ev(What.go, id, side: side)];
    _settle(out);
    if (at[side] == id) out.add(Ev(What.wait, id, side: side));
    return out;
  }

  /// Yardımcı: vagon kalan bloklarını nerede olursa olsun toplar. En dıştakiler önce gelir.
  List<Ev> magnet(int id) {
    if (won || !at.contains(id) && !isFront(id)) return const [];
    log.add((Act.magnet, id, 0));
    final color = l.pods[id].color, side = at.indexOf(id), out = <Ev>[];
    int depth(int i) => [i % l.w, i ~/ l.w, l.w - 1 - i % l.w, l.h - 1 - i ~/ l.w].reduce(min);
    final all = [for (var i = 0; i < cells.length; i++) if (cells[i] == color) i]..sort((a, b) => depth(a) != depth(b) ? depth(a) - depth(b) : a - b);
    for (final c in all.take(left[id])) {
      cells[c] = -1;
      out.add(Ev(What.take, id, side: side, cell: c));
      for (final k in track.crack(cells, c)) {
        out.add(Ev(What.crack, id, cell: k));
      }
    }
    left[id] = 0;
    if (side < 0) cols.firstWhere((c) => c.isNotEmpty && c.first == id).removeAt(0);
    _full(id, side, out);
    _settle(out);
    return out;
  }

  /// Kenardaki vagonlar, hiçbiri toplayamayana kadar sırayla toplar.
  void _settle(List<Ev> out) {
    for (var hit = true; hit;) {
      hit = false;
      for (final id in List.of(_order)) {
        final side = at.indexOf(id);
        for (final (line, c, cracks) in track.collect(cells, side, l.pods[id].color, left[id])) {
          hit = true;
          left[id]--;
          out.add(Ev(What.take, id, side: side, line: line, cell: c));
          for (final k in cracks) {
            out.add(Ev(What.crack, id, cell: k));
          }
        }
        if (left[id] == 0) _full(id, side, out);
      }
    }
  }

  void _full(int id, int side, List<Ev> out) {
    if (side >= 0) at[side] = -1;
    _order.remove(id);
    done++;
    out.add(Ev(What.full, id, side: side));
    for (var i = 0; i < 4; i++) {
      if (l.gates[i] == done) out.add(Ev(What.gate, id, side: i));
    }
    for (final c in cols) {
      for (final p in c) {
        if (l.pods[p].ice == done) out.add(Ev(What.melt, p));
      }
    }
  }

  void play((Act, int, int) m) {
    final n = log.length;
    switch (m.$1) {
      case Act.send:
        send(m.$2, m.$3);
      case Act.move:
        move(m.$2, m.$3);
      case Act.magnet:
        magnet(m.$2);
    }
    if (log.length == n) throw const FormatException('hamle');
  }

  /// Son hamle yapılmamış gibi yeniden kurulmuş bölüm.
  Round undone() {
    final r = Round(l);
    log.take(max(0, log.length - 1)).forEach(r.play);
    return r;
  }

  List<int> toJson() => [for (final (a, id, s) in log) a.index * 1000 + id * 4 + s];

  static Round load(Level l, List<int> j) {
    final r = Round(l);
    for (final v in j) {
      r.play((Act.values[v ~/ 1000], v % 1000 ~/ 4, v % 4));
    }
    return r;
  }
}

/// Kayıtlı çözüm bölümü gerçekten bitiriyor mu?
bool solves(Level l) {
  final r = Round(l);
  for (final (id, s) in l.sol) {
    if (r.send(id, s).isEmpty) return false;
  }
  return r.won && r.tiles == 0;
}
