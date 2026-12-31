import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../art/paint.dart';
import '../art/skin.dart';
import '../audio/sfx.dart';
import '../game/game.dart';
import '../game/level.dart';
import '../game/round.dart';
import '../shop/ads.dart';
import 'kit.dart';
import 'str.dart';

/// Ekran ölçüleri; çizim, dokunma ve testler aynı hesabı kullanır.
class Lay {
  final Size s;
  final Level l;
  late final Rect board, queue, tools;
  late final double cell, band, pod, step;
  late final int rows;
  Lay(this.s, this.l) {
    pod = min(s.width * .135, s.height * .078).clamp(38.0, 60.0);
    band = min(s.width * .088, s.height * .06).clamp(27.0, 44.0);
    tools = Rect.fromLTWH(12, s.height - 60, s.width - 24, 52);
    // Plan yapılabilsin diye sıranın tamamı gösterilir; yer yetmezse önce resim biraz küçülür.
    final side = band + 10, long = l.cols.map((c) => c.length).reduce(max), wide = min((s.width - 12 - side * 2) / l.w, 40.0), least = min(wide, max(15.0, wide * .84));
    final space = tools.top - 10 - 12 - 60 - side * 2 - least * l.h - 8 - pod;
    step = (space / max(1, long - 1)).clamp(max(20.0, pod * .46), pod * .6);
    rows = min(long, max(3, 1 + space ~/ step));
    final qh = pod + (rows - 1) * step + 8;
    queue = Rect.fromLTWH(0, tools.top - 10 - qh, s.width, qh);
    final room = Rect.fromLTRB(6, 60, s.width - 6, queue.top - 12);
    cell = max(6, min(min((room.width - side * 2) / l.w, (room.height - side * 2) / l.h), 40));
    board = Rect.fromCenter(center: room.center, width: cell * l.w, height: cell * l.h);
  }

  Offset at(int c) => board.topLeft + Offset((c % l.w + .5) * cell, (c ~/ l.w + .5) * cell);
  double get gap => min(pod * 1.75, (s.width - 20) / l.cols.length);
  Offset queueAt(int col, int row) => Offset(s.width / 2 + (col - (l.cols.length - 1) / 2) * gap, queue.top + 2 + (row == 0 ? pod / 2 : pod + 3 + (row - .5) * step));

  Rect bar(int side) => switch (side) {
        0 => Rect.fromLTWH(board.left, board.bottom + 7, board.width, band),
        1 => Rect.fromLTWH(board.right + 7, board.top, band, board.height),
        2 => Rect.fromLTWH(board.left, board.top - 7 - band, board.width, band),
        _ => Rect.fromLTWH(board.left - 7 - band, board.top, band, board.height),
      };

  /// Vagonun kenardaki yeri. `cell`: önünde durduğu blok; yoksa kenarın ortası.
  Offset spot(int side, [int c = -1]) {
    final b = bar(side).center;
    if (c < 0) return b;
    return side.isEven ? Offset(at(c).dx, b.dy) : Offset(b.dx, at(c).dy);
  }

  /// Ekrandaki nokta hangi kenarı gösteriyor? Tahtanın dörtte birleri de sayılır.
  int? sideAt(Offset p) {
    if (p.dy > queue.top - 4 || p.dy < 48) return null;
    final v = p - board.center, x = v.dx / (board.width / 2 + band), y = v.dy / (board.height / 2 + band);
    if (max(x.abs(), y.abs()) > 1.7) return null;
    return x.abs() > y.abs() ? (x > 0 ? 1 : 3) : (y > 0 ? 0 : 2);
  }
}

/// Vagona uçan blok.
class _Bit {
  final Offset from;
  final int pod, color;
  final double t0;
  const _Bit(this.from, this.pod, this.color, this.t0);
  static const life = .17;
}

class _Word {
  final String s;
  final Offset at;
  final double t0;
  const _Word(this.s, this.at, this.t0);
}

class PlayScreen extends StatefulWidget {
  final Game g;
  final Sfx sfx;
  final Ads ads;

  /// Günlük bulmacanın günü; boşsa sıradaki bölüm.
  final int? day;
  final Future<void> Function()? askReview;
  const PlayScreen({super.key, required this.g, required this.sfx, required this.ads, this.day, this.askReview});
  @override
  State<PlayScreen> createState() => PlayScreenState();
}

class PlayScreenState extends State<PlayScreen> with SingleTickerProviderStateMixin {
  Game get g => widget.g;
  Skin get skin => skins[g.theme];

  /// Kuralların durumu. Hamle anında işlenir; ekran `v...` alanlarıyla arkasından canlandırır.
  late Round r = g.open(widget.day);
  late int no = g.at;
  late final Ticker _tick = createTicker((e) {
    final now = _base + e.inMicroseconds / 1e6, dt = min(.05, now - t);
    t = now;
    _frame(dt);
  });
  final paint = ValueNotifier(0);
  double t = 0, _base = 0;
  late Lay lay = Lay(const Size(390, 800), r.l);

  // ---- Görünen durum ----
  late List<int> vCells, vLeft;
  final Map<int, (int, int)> vSide = {};
  int vDone = 0;
  final List<Ev> _evs = [];
  double _evAt = 0, _step = .03;
  int _mover = -1, _fulls = 0;
  bool _chained = false;

  final Map<int, Offset> _at = {};
  final Map<int, double> _pulse = {}, _shake = {};
  final Map<int, (Offset, double)> _gone = {};
  final List<_Bit> _bits = [];
  final List<_Word> _words = [];
  final List<Blast> blasts = [];
  final _lockAt = List.filled(4, -9.0);
  double _openAt = -9, _quakeAt = -9, _endAt = 0;
  int _seed = 0;
  bool _moving = false;

  // ---- Sürükleme ----
  /// Sürüklenen ya da dokunularak seçilen vagon ve gösterdiği kenar.
  int? drag, sel, over;
  Offset _pos = Offset.zero, _from = Offset.zero;
  bool _far = false;
  Set<int> preview = const {};

  String? note;
  double _noteUntil = 0;
  bool showStuck = false, busy = false, ask = false, record = false;
  Win? win;
  int _tries = 1;
  bool _doubled = false, showWin = false;
  Tool? offer, mode;
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: () {
    Tiles.drop();
    PodArt.drop();
    paint.value++;
  });

  int get tutorial => widget.day == null && no <= 5 ? no : 0;
  bool get playing => _evs.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _life;
    _sync();
    _intro();
    _wake();
  }

  @override
  void dispose() {
    _life.dispose();
    _tick.dispose();
    paint.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_tick.isActive) {
      _base = t;
      _tick.start();
    }
  }

  /// Görüntüyü kurallara eşitler; bekleyen canlandırmalar atlanır.
  void _sync() {
    _evs.clear();
    vCells = List.of(r.cells);
    vLeft = List.of(r.left);
    vDone = r.done;
    vSide.clear();
    for (var i = 0; i < 4; i++) {
      if (r.at[i] >= 0) vSide[r.at[i]] = (i, -1);
    }
  }

  void _intro() {
    _openAt = t;
    showStuck = r.stuck;
    if (r.moves > 0 || tutorial > 0) return;
    // Her açıklama yalnız ilk karşılaşmada çıkar; aynı bölümde tek açıklama gösterilir.
    for (final (key, met) in [
      ('teachHard', widget.day == null && isHard(no)),
      ('teachGate', r.l.gates.any((k) => k > 0)),
      ('teachIce', r.l.pods.any((p) => p.ice > 0)),
      ('teachRock', r.l.cells.contains(stone)),
    ]) {
      if (!met || g.seen.contains(key)) continue;
      g.seen.add(key);
      return say(tr(key), 5);
    }
  }

  bool get _closed => busy || r.won || showStuck || ask || offer != null || win != null;

  void _frame(double dt) {
    while (_evs.isNotEmpty && t >= _evAt) {
      final e = _evs.removeAt(0);
      _evAt = max(_evAt, t - .05) + _show(e);
      if (_evs.isEmpty) _endAt = t + .45;
    }
    if (_evs.isEmpty && t >= _endAt) {
      if (win != null && !showWin) {
        widget.sfx.play('kazandi');
        setState(() => showWin = true);
      } else if (r.stuck && !showStuck && mode == null && !ask && offer == null && !busy) {
        _quakeAt = t;
        _buzz(HapticFeedback.heavyImpact);
        widget.sfx.play('takildi');
        setState(() => showStuck = true);
      }
    }
    _moving = false;
    void slide(int id, Offset to, double k) {
      final a = _at[id];
      if (a == null || (a - to).distance < .4) {
        _at[id] = to;
        return;
      }
      _at[id] = a + (to - a) * (1 - exp(-dt * k));
      _moving = true;
    }

    for (final e in vSide.entries) {
      if (e.key != drag) slide(e.key, lay.spot(e.value.$1, e.value.$2), 24);
    }
    for (var c = 0; c < r.cols.length; c++) {
      for (var i = 0; i < r.cols[c].length; i++) {
        final id = r.cols[c][i];
        if (id != drag) slide(id, lay.queueAt(c, i), 15);
      }
    }
    _bits.removeWhere((b) {
      if (t < b.t0 + _Bit.life) return false;
      _pulse[b.pod] = t;
      return true;
    });
    blasts.removeWhere((b) => t > b.t0 + Blast.life);
    _words.removeWhere((b) => t > b.t0 + 1.1);
    _gone.removeWhere((_, v) => t > v.$2 + .3);
    _shake.removeWhere((_, v) => t > v + .35);
    _pulse.removeWhere((_, v) => t > v + .15);
    if (note != null && t > _noteUntil) setState(() => note = null);
    paint.value++;
    final live = _evs.isNotEmpty || t < _endAt || _bits.isNotEmpty || blasts.isNotEmpty || _words.isNotEmpty || _gone.isNotEmpty || _shake.isNotEmpty || _pulse.isNotEmpty || _moving ||
        t < _openAt + .7 || t < _quakeAt + .4 || _lockAt.any((a) => t < a + .6) || note != null || drag != null || sel != null || mode != null || hint != null;
    // Boşta kare üretilmez: telefon ısınmasın, pil bitmesin.
    if (!live) _tick.stop();
  }

  void say(String s, [double sec = 2.4]) {
    _noteUntil = t + sec;
    _wake();
    if (mounted && note != s) setState(() => note = s);
  }

  void _buzz(Future<void> Function() f) => g.vibrate ? f() : null;

  /// İlk iki bölümde elin gösterdiği hamle.
  (int, int)? get hint {
    if (tutorial == 0 || tutorial > 2 || _closed || drag != null || playing || r.stuck) return null;
    final m = r.moves;
    if (m < r.l.sol.length && r.can(r.l.sol[m].$1, r.l.sol[m].$2) && r.log.indexed.every((e) => (e.$2.$2, e.$2.$3) == r.l.sol[e.$1])) return r.l.sol[m];
    (int, int)? best;
    var most = -1;
    for (final id in r.ready) {
      for (final s in r.free) {
        final n = r.peek(id, s).length;
        if (n > most) {
          most = n;
          best = (id, s);
        }
      }
    }
    return best;
  }

  Offset place(int id) => _gone[id]?.$1 ?? _at[id] ?? lay.board.center;

  /// Olayı ekranda gösterir, sonrakine kadar beklenecek süreyi verir.
  double _show(Ev e) {
    final color = r.l.pods[e.pod].color;
    switch (e.what) {
      case What.go:
        vSide[e.pod] = (e.side, r.track.rays[e.side].first.first);
        widget.sfx.play('kalk');
        return .13;
      case What.take:
        vCells[e.cell] = -1;
        vLeft[e.pod]--;
        if (e.side >= 0) vSide[e.pod] = (e.side, e.cell);
        _bits.add(_Bit(lay.at(e.cell), e.pod, color, t));
        final cap = r.l.pods[e.pod].cap;
        widget.sfx.play('al${((cap - vLeft[e.pod]) * 12 / cap).ceil().clamp(1, 12)}');
        if (e.pod != _mover && !_chained) {
          _chained = true;
          _words.add(_Word(tr('chain'), lay.board.center, t));
        }
        return _step;
      case What.crack:
        vCells[e.cell] = -1;
        blasts.add(Blast(lay.at(e.cell), t, lay.cell * .7, rock, 9, _seed++));
        widget.sfx.play('tas');
        return 0;
      case What.full:
        _fulls++;
        vDone++;
        final at = e.side >= 0 ? lay.spot(e.side, vSide[e.pod]?.$2 ?? -1) : _at[e.pod] ?? lay.board.center;
        vSide.remove(e.pod);
        _gone[e.pod] = (at, t + _Bit.life);
        blasts.add(Blast(at, t + _Bit.life, lay.pod * .5, paints[color], 34, _seed++));
        widget.sfx.play('dolu${min(4, _fulls)}');
        _buzz(HapticFeedback.mediumImpact);
        if (_fulls >= 2 && !r.won) _words.add(_Word(tr('cheer').split(',')[min(3, _fulls - 2)], lay.board.center - Offset(0, lay.cell * 2), t + .1));
        setState(() {});
        return .16;
      case What.wait:
        vSide[e.pod] = (e.side, -1);
        _lockAt[e.side] = t;
        widget.sfx.play('park');
        return .1;
      case What.melt:
        blasts.add(Blast(place(e.pod), t, lay.pod * .5, const Color(0xFFBFEBFF), 24, _seed++));
        widget.sfx.play('buz');
        return .05;
      case What.gate:
        blasts.add(Blast(lay.spot(e.side), t, lay.pod * .6, skin.accent, 30, _seed++));
        widget.sfx.play('sontur');
        return .05;
    }
  }

  void _run(List<Ev> evs, int mover) {
    if (evs.isEmpty) return;
    _evs.addAll(evs);
    _evAt = t;
    // Vagon biraz geri dönerken de toplar; büyük lokmalar oyunu bekletmesin.
    _step = min(.034, 1.3 / max(1, evs.where((e) => e.what == What.take).length));
    _mover = mover;
    _fulls = 0;
    _chained = false;
    if (r.won) {
      _tries = g.tries;
      win = g.finish(widget.day);
    } else if (r.stuck) {
      record = widget.day == null && r.percent > g.best;
      if (widget.day == null) g.lost(r.percent);
    }
    // Kaydeder ve ekranı bir kez yeniler.
    g.changed();
    _wake();
  }

  // ---- Dokunma ----
  int? pick(Offset p) {
    int? best;
    var bd = max(24.0, lay.pod * .66);
    void look(int id, Offset m, [double far = 0]) {
      // Vagon yerine kayarken hem göründüğü hem gideceği yer sayılır.
      final now = _at[id] ?? m, d = min(max((m.dx - p.dx).abs(), (m.dy - p.dy).abs()), max((now.dx - p.dx).abs(), (now.dy - p.dy).abs())) + far;
      if (d < bd) {
        bd = d;
        best = id;
      }
    }

    for (var i = 0; i < 4; i++) {
      if (r.at[i] >= 0) look(r.at[i], lay.spot(i));
    }
    for (var c = 0; c < r.cols.length; c++) {
      for (var i = 0; i < min(lay.rows, r.cols[c].length); i++) {
        look(r.cols[c][i], lay.queueAt(c, i), i == 0 ? 0 : lay.pod * .22);
      }
    }
    return best;
  }

  void _down(PointerDownEvent e) {
    if (_closed || drag != null || r.stuck && mode == null) return;
    final id = pick(e.localPosition), waiting = id != null && r.at.contains(id);
    _wake();
    if (mode == Tool.magnet) {
      if (id != null && (waiting || r.isFront(id))) _magnet(id);
      return;
    }
    // Seçili vagon varken kenara dokunmak yeter.
    if (sel != null && (id == null || waiting && mode == null)) {
      final s = lay.sideAt(e.localPosition), was = sel!;
      _drop();
      if (s != null) go(was, s);
      return;
    }
    if (id == null) return;
    if (mode == Tool.move ? !waiting : waiting) return;
    if (mode == null && !(r.isFront(id) && r.iceOf(id) == 0)) {
      _shake[id] = t;
      widget.sfx.play('engel');
      return say(tr(r.isFront(id) ? 'teachIce' : 'waitTurn'));
    }
    // Yalnız çizimi ilgilendirir; ekran yeniden kurulmaz.
    if (sel != null) setState(() => sel = null);
    drag = id;
    _from = _pos = e.localPosition;
    _far = false;
    over = null;
    preview = const {};
    _buzz(HapticFeedback.selectionClick);
  }

  void _drag(PointerMoveEvent e) {
    if (drag == null) return;
    _pos = e.localPosition;
    if (!_far && (_pos - _from).distance > 10) {
      _far = true;
      if (playing) _sync();
    }
    if (_far) _hover(lay.sideAt(_lifted));
  }

  /// Vagon parmağın altında kaybolmasın diye biraz yukarıda durur.
  Offset get _lifted => _pos - Offset(0, lay.pod * .8);

  void _hover(int? s) {
    if (s == over) return;
    over = s;
    preview = s != null && _free(s) ? r.peek(drag!, s).toSet() : const {};
    if (s != null) _buzz(HapticFeedback.selectionClick);
  }

  bool _free(int s) => r.open(s);

  void _up(PointerEvent e) {
    final id = drag;
    if (id == null) return;
    final s = over, far = _far && e is PointerUpEvent;
    if (_far) _at[id] = _lifted;
    _drop();
    if (far) {
      if (s != null) go(id, s);
    } else if (e is PointerUpEvent) {
      // Kısa dokunuş: vagon seçilir, sonra kenara dokunulur.
      setState(() => sel = id);
    }
  }

  void _drop() {
    if (sel != null) setState(() => sel = null);
    drag = over = null;
    preview = const {};
  }

  /// Vagonu kenara gönderir ya da taşıma yardımcısıyla taşır.
  void go(int id, int side) {
    if (_closed) return;
    _wake();
    if (!_free(side)) {
      _shake[id] = t;
      _lockAt[side] = t;
      widget.sfx.play('engel');
      return say(tr(r.gateOf(side) > 0 ? 'teachGate' : 'sideBusy'));
    }
    if (playing) _sync();
    if (mode == Tool.move) {
      final evs = r.move(id, side);
      if (evs.isEmpty) return;
      mode = null;
      g.spend(Tool.move);
      return _run(evs, id);
    }
    _run(r.send(id, side), id);
  }

  // ---- Yardımcılar ----
  static String toolName(Tool x) => tr(x.name);
  static Widget toolIcon(Tool x, double size, Color color) => x == Tool.magnet ? CustomPaint(size: Size.square(size), painter: _Magnet(color)) : Icon(x == Tool.undo ? Icons.undo_rounded : Icons.open_with_rounded, size: size, color: color);

  bool get _canMove => r.at.any((id) => id >= 0) && r.free.isNotEmpty;

  void use(Tool x) {
    if (busy || r.won || win != null) return;
    _wake();
    if (mode != null) {
      final same = mode == x;
      _drop();
      setState(() {
        mode = note = null;
        showStuck = r.stuck;
      });
      if (same) return;
    }
    // Boş yere harcanmasın: önce işe yarayacak mı diye bakılır.
    if (x == Tool.undo && r.moves == 0) return say(tr('noUndo'));
    if (x == Tool.move && !_canMove) return say(tr('noWait'));
    if (g.tools[x.index] == 0) {
      setState(() => offer = x);
      return;
    }
    if (playing) _sync();
    if (x == Tool.undo) {
      g.spend(x);
      r = g.put(r.undone(), widget.day);
      _sync();
      widget.sfx.play('kalk');
      setState(() => showStuck = false);
      return;
    }
    widget.sfx.play('dugme');
    setState(() {
      mode = x;
      sel = null;
      showStuck = false;
    });
  }

  void _magnet(int id) {
    if (playing) _sync();
    final evs = r.magnet(id);
    if (evs.isEmpty) return;
    setState(() => mode = null);
    g.spend(Tool.magnet);
    _run(evs, id);
  }

  Future<bool> _watch() async {
    if (busy) return false;
    if (!widget.ads.ready.value) {
      say(tr('noAd'));
      return false;
    }
    setState(() => busy = true);
    final ok = await widget.ads.rewarded();
    // Açılamayan reklam sayılmaz; oyuncu ne olduğunu bilsin.
    if (ok != null) g.ads.shown(g.now());
    if (mounted) setState(() => busy = false);
    _wakeIf();
    if (ok == null && mounted) say(tr('noAd'));
    return ok == true && mounted;
  }

  void _wakeIf() => mounted ? _wake() : null;

  Future<void> _offerAd() async {
    final x = offer!;
    if (!await _watch()) return;
    g.reward([x, x]);
    widget.sfx.play('hediye');
    setState(() => offer = null);
    _wake();
  }

  /// Kilitlenince reklamla kazanılan mıknatıs hemen kullanılır.
  Future<void> _magnetAd() async {
    if (!await _watch()) return;
    g.reward([Tool.magnet]);
    widget.sfx.play('hediye');
    use(Tool.magnet);
  }

  Future<void> _doubleAd() async {
    if (_doubled || !await _watch()) return;
    g.reward(win!.chest);
    widget.sfx.play('hediye');
    setState(() => _doubled = true);
  }

  void _restart() {
    r = g.restart(widget.day);
    _begin();
  }

  void _begin() {
    for (final m in [_at, _pulse, _shake, _gone]) {
      m.clear();
    }
    _bits.clear();
    _words.clear();
    blasts.clear();
    _lockAt.fillRange(0, 4, -9);
    note = win = offer = mode = drag = sel = over = null;
    preview = const {};
    _endAt = 0;
    ask = _doubled = showWin = record = false;
    no = g.at;
    lay = Lay(lay.s, r.l);
    _sync();
    _intro();
    _wake();
    setState(() {});
  }

  Future<void> _next() async {
    if (busy) return;
    if (!g.reviewed && g.at > Game.reviewAt && widget.askReview != null) {
      g.set(() => g.reviewed = true);
      await widget.askReview!();
    } else if (g.wantsInterstitial) {
      setState(() => busy = true);
      if (await widget.ads.interstitial()) g.ads.shown(g.now());
      if (!mounted) return;
      setState(() => busy = false);
    }
    if (!mounted) return;
    if (widget.day != null) return Navigator.of(context).pop();
    r = g.open();
    _begin();
  }

  // ---- Görünüm ----
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: g,
        // Reklam açılırken geri tuşu çalışmaz; yoksa reklam oyunun dışında açılır.
        builder: (context, _) => PopScope(
          canPop: !busy,
          child: Sheet(
            skin,
            child: LayoutBuilder(builder: (context, box) {
              if (lay.s != box.biggest || lay.l != r.l) {
                lay = Lay(box.biggest, r.l);
                _at.clear();
                _wake();
              }
              return Stack(children: [
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _down,
                    onPointerMove: _drag,
                    onPointerUp: _up,
                    onPointerCancel: _up,
                    child: RepaintBoundary(child: CustomPaint(painter: _PlayPainter(this))),
                  ),
                ),
                for (final id in r.ready) _voice(id),
                if (sel != null)
                  for (final s in r.free) _voiceSide(s),
                Positioned(left: 12, right: 12, top: 8, child: _top()),
                Positioned.fromRect(rect: lay.tools, child: tutorial > 0 ? _coach() : _tools()),
                if (showStuck && offer == null) Positioned.fill(child: _stuck()),
                if (ask) Positioned.fill(child: _askAgain()),
                if (offer != null) Positioned.fill(child: _offer()),
                if (showWin) Positioned.fill(child: _won()),
                if (busy) Positioned.fill(child: ColoredBox(color: const Color(0x99000000), child: Center(child: CircularProgressIndicator(color: skin.accent)))),
              ]);
            }),
          ),
        ),
      );

  /// Ekran okuyucu için gönderilebilen vagonlar ve boş kenarlar.
  Widget _voice(int id) => Positioned.fromRect(
        rect: Rect.fromCenter(center: lay.queueAt(r.cols.indexWhere((e) => e.isNotEmpty && e.first == id), 0), width: lay.pod, height: lay.pod),
        child: IgnorePointer(
            child: Semantics(
                button: true, selected: sel == id, label: '${tr('colors').split(',')[r.l.pods[id].color]} ${r.left[id]}', onTap: () => _closed || mode != null ? null : setState(() => sel = id), child: const SizedBox.expand())),
      );

  Widget _voiceSide(int s) => Positioned.fromRect(
        rect: lay.bar(s),
        child: IgnorePointer(
            child: Semantics(
                button: true,
                label: tr('sides').split(',')[s],
                onTap: () {
                  final id = sel!;
                  _drop();
                  go(id, s);
                },
                child: const SizedBox.expand())),
      );

  Widget _top() {
    final hard = widget.day == null && isHard(no), text = mode != null ? tr(mode == Tool.move ? 'moveHow' : 'magnetHow') : note;
    return Row(children: [
      IconPush(skin, Icons.arrow_back_rounded, tr('back'), () => Navigator.of(context).pop()),
      Expanded(
        child: text != null
            ? Container(
                height: 46,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: skin.accent, borderRadius: BorderRadius.circular(14)),
                child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 230, child: Text(text, textAlign: TextAlign.center, maxLines: 3, style: txt(14, skin.onAccent)))),
              )
            : Column(children: [
                FittedBox(
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(widget.day == null ? '${tr('level')} $no' : dayLabel(DateTime.fromMillisecondsSinceEpoch(widget.day! * 86400000, isUtc: true)), style: txt(21, skin.text)),
                    if (hard) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFE0304A), borderRadius: BorderRadius.circular(8)),
                        child: Text(tr('hard'), style: txt(13, const Color(0xFFFFFFFF))),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 3),
                if (widget.day == null && g.tries > 1 && win == null)
                  FittedBox(child: Text('${tr('attempt', g.tries)}${g.best > 0 ? ' · ${tr('bestOf', g.best)}' : ''}', style: txt(13, skin.soft, w: FontWeight.w500)))
                else
                  Padding(padding: const EdgeInsets.only(top: 2), child: SizedBox(width: 130, child: Bar(skin, vDone / r.l.pods.length, height: 7))),
              ]),
      ),
      IconPush(skin, Icons.refresh_rounded, tr('again'), () => _closed || r.moves == 0 ? null : setState(() => ask = true)),
    ]);
  }

  Widget _coach() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(tr(no == 1 && r.moves > 0 ? 'teach2' : 'teach$no'), textAlign: TextAlign.center, style: txt(17, skin.text)),
        ),
      );

  Color get _num => skin.accent;

  Widget _tools() => Row(children: [
        for (final x in Tool.values) ...[
          if (x.index > 0) const SizedBox(width: 10),
          Expanded(
            child: Push(
              label: '${toolName(x)}, ${g.tools[x.index]}',
              onTap: () => use(x),
              height: double.infinity,
              color: mode == x ? skin.accent : skin.button,
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(children: [
                    toolIcon(x, 23, mode == x ? skin.onAccent : skin.text),
                    const SizedBox(width: 6),
                    Text(mode == x ? tr('close') : toolName(x), style: txt(15, mode == x ? skin.onAccent : skin.text)),
                    if (mode != x) ...[
                      const SizedBox(width: 7),
                      g.tools[x.index] > 0 ? Text('${g.tools[x.index]}', style: txt(17, _num)) : Icon(Icons.play_circle_fill_rounded, size: 21, color: _num),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]);

  Widget _main(String label, VoidCallback f, {String? sub, IconData? icon}) => Push(
        label: sub == null ? label : '$label, $sub',
        onTap: f,
        color: skin.accent,
        height: 60,
        width: double.infinity,
        radius: 16,
        child: FittedBox(
          child: Row(children: [
            if (icon != null) ...[Icon(icon, size: 28, color: skin.onAccent), const SizedBox(width: 10)],
            Column(children: [
              Text(label, style: txt(20, skin.onAccent)),
              if (sub != null) Text(sub, style: txt(13, skin.onAccent, w: FontWeight.w500)),
            ]),
          ]),
        ),
      );

  Widget _side(String label, VoidCallback f) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Push(label: label, onTap: f, color: skin.button, height: 50, width: double.infinity, radius: 16, child: FittedBox(child: Text(label, style: txt(16.5, skin.text)))));

  Widget _ifAd(Widget Function() f) => ValueListenableBuilder(valueListenable: widget.ads.ready, builder: (_, ok, _) => ok ? f() : const SizedBox.shrink());

  /// Kilitlenince önce ücretsiz yol, en altta isteğe bağlı reklam.
  Widget _stuck() {
    final p = r.percent;
    return Dialogue(skin, children: [
      CustomPaint(size: const Size(120, 120), painter: FramePainter(r.l.w, r.l.h, [for (var i = 0; i < r.cells.length; i++) r.cells[i] < 0 ? r.l.cells[i] : -1], rank: 1, symbols: g.symbols)),
      const SizedBox(height: 8),
      Text(tr('stuck'), textAlign: TextAlign.center, style: txt(26, skin.text)),
      const SizedBox(height: 4),
      Text(tr('cleared', p), textAlign: TextAlign.center, style: txt(16, skin.soft, w: FontWeight.w500)),
      if (widget.day == null && (record && g.tries > 1 || g.best > p)) ...[
        const SizedBox(height: 4),
        Text(record && g.best <= p ? tr('newBest') : tr('bestOf', g.best), style: txt(17, _num)),
      ],
      const SizedBox(height: 16),
      _main(tr('retry'), _restart),
      if (g.tools[Tool.undo.index] > 0) _side('${tr('undo')} (${g.tools[Tool.undo.index]})', () => use(Tool.undo)),
      if (g.tools[Tool.magnet.index] > 0)
        _side('${tr('magnet')} (${g.tools[Tool.magnet.index]})', () => use(Tool.magnet))
      else
        _ifAd(() => _side('${tr('getMagnet')} · ${tr('watch')}', _magnetAd)),
    ]);
  }

  Widget _askAgain() => Dialogue(skin, children: [
        Text('${tr('again')}?', textAlign: TextAlign.center, style: txt(24, skin.text)),
        const SizedBox(height: 18),
        _main(tr('again'), _restart),
        _side(tr('close'), () {
          setState(() => ask = false);
          _wake();
        }),
      ]);

  Widget _offer() => Dialogue(skin, children: [
        toolIcon(offer!, 52, _num),
        const SizedBox(height: 6),
        Text(tr('need', toolName(offer!)), textAlign: TextAlign.center, style: txt(23, skin.text)),
        const SizedBox(height: 18),
        ValueListenableBuilder(
            valueListenable: widget.ads.ready,
            builder: (_, ok, _) => Opacity(opacity: ok ? 1 : .5, child: _main(tr('getTwo'), _offerAd, sub: ok ? tr('watch') : tr('noAd'), icon: Icons.play_circle_fill_rounded))),
        _side(tr('close'), () {
          setState(() => offer = null);
          _wake();
        }),
      ]);

  Widget _won() {
    final w = win!, step = g.chestStep == 0 ? Game.chestEvery : g.chestStep;
    return Dialogue(skin, children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        builder: (_, q, _) => CustomPaint(size: const Size(168, 168), painter: FramePainter(r.l.w, r.l.h, r.l.cells, show: q, rank: w.daily ? 2 : g.owned(r.l.pic), symbols: g.symbols)),
      ),
      const SizedBox(height: 10),
      Text(w.daily ? tr('dailyDone') : tr('won', no), textAlign: TextAlign.center, style: txt(24, skin.text)),
      if (!w.daily && (_tries > 1 || isHard(no))) ...[
        const SizedBox(height: 4),
        Text(_tries > 1 ? tr('beaten', _tries) : tr('firstTry'), textAlign: TextAlign.center, style: txt(17, _num)),
      ],
      if (w.streak) ...[
        const SizedBox(height: 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_fire_department_rounded, color: _num, size: 26),
          const SizedBox(width: 4),
          Text('${g.liveStreak} ${tr('days')}', style: txt(19, skin.text)),
        ]),
      ],
      if (!w.daily) ...[
        const SizedBox(height: 12),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < Game.chestEvery; i++)
            Container(
                width: 32, height: 9, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: i < step ? skin.accent : skin.button, borderRadius: BorderRadius.circular(5))),
        ]),
        const SizedBox(height: 7),
        Text(w.chest.isNotEmpty ? tr('chest') : tr('chestIn', Game.chestEvery - g.chestStep), style: txt(14.5, skin.soft, w: FontWeight.w500)),
      ],
      if (w.chest.isNotEmpty) ...[
        const SizedBox(height: 10),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (final x in w.chest)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              child: Column(children: [toolIcon(x, 34, _num), Text('+${_doubled ? 2 : 1}', style: txt(18, skin.text))]),
            ),
        ]),
      ],
      if (w.theme != null) ...[
        const SizedBox(height: 12),
        Text('${tr('newTheme')}: ${skinName(w.theme!)}', textAlign: TextAlign.center, style: txt(16, _num)),
        if (g.theme != w.theme) _side(tr('use'), () => g.set(() => g.theme = w.theme!)),
      ],
      const SizedBox(height: 16),
      _main(w.daily ? tr('ok') : tr('next'), _next),
      if (w.chest.isNotEmpty && !_doubled) _ifAd(() => _side('${tr('double')} · ${tr('watch')}', _doubleAd)),
    ]);
  }
}

class _Magnet extends CustomPainter {
  final Color color;
  const _Magnet(this.color);
  @override
  void paint(Canvas c, Size z) {
    final u = z.width, m = Offset(u * .5, u * .5), r = u * .27, p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .2;
    c.drawPath(
        Path()
          ..moveTo(m.dx - r, u * .32)
          ..lineTo(m.dx - r, m.dy + u * .06)
          ..arcTo(Rect.fromCircle(center: m + Offset(0, u * .06), radius: r), pi, -pi, false)
          ..lineTo(m.dx + r, u * .32),
        p);
    for (final x in [-r, r]) {
      c.drawRect(Rect.fromCenter(center: Offset(m.dx + x, u * .19), width: u * .2, height: u * .13), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Magnet o) => o.color != color;
}

/// Albümdeki çerçeveli resim. rank: resim kaç kez tamamlandı (bronz, gümüş, altın, elmas).
class FramePainter extends CustomPainter {
  final int w, h, rank;
  final List<int> cells;
  final double show;
  final bool symbols;
  const FramePainter(this.w, this.h, this.cells, {this.show = 1, this.rank = 1, this.symbols = false});
  static const metals = [Color(0xFF6E76A8), Color(0xFFD98B4F), Color(0xFFD5DCEB), Color(0xFFFFC92E), Color(0xFF6FE3F5)];
  @override
  void paint(Canvas c, Size z) {
    final box = Offset.zero & z, m = metals[min(4, rank)], u = z.shortestSide;
    c.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(u * .1)), Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [mix(m, white, .45), m, mix(m, ink, .3)]).createShader(box));
    c.drawRRect(RRect.fromRectAndRadius(box.deflate(u * .055), Radius.circular(u * .06)), Paint()..color = const Color(0xFF46519E));
    if (rank > 0) drawPic(c, box.deflate(u * .1), w, h, cells, show: show, symbols: symbols);
  }

  @override
  bool shouldRepaint(FramePainter o) => o.show != show || o.rank != rank || o.cells != cells;
}

class _PlayPainter extends CustomPainter {
  final PlayScreenState v;
  _PlayPainter(this.v) : super(repaint: v.paint);
  static const good = Color(0xFF4FE08D), warn = Color(0xFFFFA63D), bad = Color(0xFFFF4A5C);
  static final _hand = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
          text: String.fromCharCode(Icons.touch_app_rounded.codePoint),
          style: TextStyle(fontFamily: Icons.touch_app_rounded.fontFamily, fontSize: 52, color: white, shadows: const [Shadow(blurRadius: 6, color: Color(0xAA000000), offset: Offset(0, 2))])))
    ..layout();

  @override
  void paint(Canvas c, Size size) {
    final y = v.lay, l = v.r.l, s = v.skin, t = v.t, u = y.cell, sym = v.g.symbols;
    final q = (t - v._quakeAt) / .3;
    c.save();
    if (q > 0 && q < 1) c.translate(sin(q * 31) * 5 * (1 - q), cos(q * 25) * 5 * (1 - q));
    for (var i = 0; i < 4; i++) {
      _bar(c, y, s, i, t);
    }
    c.drawRRect(RRect.fromRectAndRadius(y.board.inflate(4), const Radius.circular(7)), Paint()..color = s.board);

    // Bloklar: bölüm açılırken köşeden köşeye belirir; alınacaklar sürüklerken parlar.
    final open = (t - v._openAt) / .6, tiles = TileBatch(v.vCells.length), dim = v.preview.isNotEmpty;
    for (var i = 0; i < v.vCells.length; i++) {
      if (v.vCells[i] < 0) continue;
      final k = open >= 1 ? 1.0 : ((open * 1.5 - (i % l.w + i ~/ l.w) / (l.w + l.h)) / .5).clamp(0.0, 1.0);
      if (k > 0) tiles.add(v.vCells[i], y.at(i), u * (.4 + .6 * Curves.easeOutBack.transform(k)));
    }
    tiles.draw(c, sym);
    if (dim) {
      c.drawRect(y.board, Paint()..color = ink.withValues(alpha: .5));
      final hit = TileBatch(v.preview.length), z = u * (1.06 + .05 * sin(t * 9));
      for (final i in v.preview) {
        hit.add(v.vCells[i] < 0 ? v.r.cells[i] : v.vCells[i], y.at(i), z);
      }
      hit.draw(c, sym);
      final p = Paint()
        ..color = white.withValues(alpha: .9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, u * .08);
      for (final i in v.preview) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: y.at(i), width: u, height: u), Radius.circular(u * .2)), p);
      }
    }

    _queue(c, y, s, t, sym);
    for (final e in v.vSide.entries) {
      if (e.key == v.drag && v._far) continue;
      _pod(c, e.key, v.place(e.key) + _shake(e.key), y.band + 8, sym, aim: e.value.$1);
      if (v.mode != null) _ring(c, v.place(e.key), y.band + 14, s, t);
    }
    for (final e in v._gone.entries) {
      final k = ((t - e.value.$2) / .13).clamp(0.0, 1.0);
      if (k < 1) drawPod(c, e.value.$1, (y.band + 8) * (1 + .35 * k), l.pods[e.key].color, 0, symbols: sym);
    }

    final bits = TileBatch(v._bits.length);
    for (final b in v._bits) {
      final k = ((t - b.t0) / _Bit.life).clamp(0.0, 1.0), e = k * k * (3 - 2 * k), m = v.place(b.pod), d = b.from - m, to = m + d / max(1, d.distance) * y.band * .5;
      bits.add(b.color, Offset.lerp(b.from, to, e)!, u * (1.15 - .7 * k), k * 2.4);
    }
    bits.draw(c, sym);
    drawBlasts(c, v.blasts, t);
    _dragged(c, y, sym);
    _guide(c, y, t);
    for (final w in v._words) {
      final k = (t - w.t0) / 1.1;
      if (k < 0) continue;
      final z = Curves.easeOutBack.transform(min(1, k * 4)), a = k > .7 ? (1 - k) / .3 : 1.0, big = min(46.0, y.board.width * .16);
      c.save();
      c.translate(w.at.dx, w.at.dy - k * 24);
      c.scale(max(.01, z));
      c.rotate(-.05);
      final tp = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: w.s, style: txt(big, white.withValues(alpha: a.clamp(0, 1))).copyWith(shadows: [for (final o in const [Offset(-2, 0), Offset(2, 0), Offset(0, -2), Offset(0, 4)]) Shadow(offset: o, color: ink.withValues(alpha: a.clamp(0, 1)))])))..layout();
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      tp.dispose();
      c.restore();
    }
    c.restore();
  }

  /// Kenar: boşsa davet eder, bekleyen vagon varsa kilitlidir, kapalıysa sayısını gösterir.
  void _bar(Canvas c, Lay y, Skin s, int i, double t) {
    final b = y.bar(i), rr = RRect.fromRectAndRadius(b, Radius.circular(y.band * .42)), gate = max(0, v.r.l.gates[i] - v.vDone), here = v.vSide.entries.where((e) => e.value.$1 == i && e.value.$2 < 0), busy = here.isNotEmpty;
    final active = (v.drag != null && v._far) || v.sel != null, hot = v.over == i, free = v.r.open(i), id = v.drag ?? v.sel;
    c.drawRRect(rr.shift(const Offset(0, 3)), Paint()..color = ink.withValues(alpha: .22));
    c.drawRRect(rr, Paint()..color = busy ? mix(s.dot, paints[v.r.l.pods[here.first.key].color], .38) : gate > 0 ? mix(s.dot, ink, .35) : s.dot);
    var line = s.frame, w = 2.0;
    if (busy) line = mix(s.frame, bad, .75);
    if (active && free) line = mix(s.frame, s.accent, .55 + .45 * sin(t * 6));
    if (hot && id != null) {
      // Yeşil: dolup gider. Turuncu: kalır ve kenarı kilitler.
      line = !free ? bad : v.preview.length >= v.r.left[id] ? good : warn;
      w = 4;
      c.drawRRect(rr, Paint()..color = line.withValues(alpha: .35));
    }
    final flash = 1 - ((t - v._lockAt[i]) / .5).clamp(0.0, 1.0);
    if (flash > 0) {
      line = mix(line, bad, flash);
      w += 3 * flash;
    }
    c.drawRRect(rr, Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = w);
    if (gate > 0) {
      c.save();
      c.clipRRect(rr);
      final p = Paint()
        ..color = s.frame.withValues(alpha: .35)
        ..strokeWidth = 5;
      for (var k = -y.band; k < b.longestSide + y.band; k += 15) {
        final a = i.isEven ? Offset(b.left + k, b.bottom) : Offset(b.left, b.top + k + y.band), d = Offset(y.band, -y.band);
        c.drawLine(a, a + d, p);
      }
      c.restore();
      final m = b.center, z = y.band * .5, body = RRect.fromRectAndRadius(Rect.fromCenter(center: m + Offset(0, z * .2), width: z * 1.5, height: z * 1.25), Radius.circular(z * .25));
      c.drawArc(Rect.fromCenter(center: m - Offset(0, z * .45), width: z * .85, height: z * .95), pi, pi, false, Paint()
        ..color = s.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = z * .22);
      c.drawRRect(body, Paint()..color = s.accent);
      drawText(c, '$gate', m + Offset(0, z * .22), z * .95, inkOn(s.accent));
    } else if (!busy && !hot) {
      // İçeriye bakan küçük oklar.
      final d = PodArt.aims[i], n = Offset(-d.dy, d.dx), k = y.band * .15, p = Paint()
        ..color = mix(s.dot, active && free ? s.accent : s.frame, .8)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = max(2, y.band * .09);
      for (final f in const [-.3, 0.0, .3]) {
        final m = b.center + n * b.longestSide * f;
        c.drawPath(Path()..addPolygon([m - d * k * .6 + n * k * 1.3, m + d * k * .6, m - d * k * .6 - n * k * 1.3], false), p);
      }
    }
  }

  Offset _shake(int id) {
    final a = v._shake[id];
    if (a == null) return Offset.zero;
    final q = (v.t - a) / .35;
    return Offset(sin(q * 28) * 5 * (1 - q), 0);
  }

  void _pod(Canvas c, int id, Offset m, double z, bool sym, {int aim = -1, bool dim = false}) {
    final p = v.r.l.pods[id], a = v._pulse[id], k = a == null ? 1.0 : 1 + .1 * sin(((v.t - a) / .15).clamp(0.0, 1.0) * pi);
    drawPod(c, m, z * k, p.color, v.vLeft[id], aim: aim, symbols: sym, ice: max(0, p.ice - v.vDone), dim: dim);
  }

  void _ring(Canvas c, Offset m, double z, Skin s, double t) => c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: m, width: z + 4 * sin(t * 6), height: z + 4 * sin(t * 6)), Radius.circular(z * .32)),
      Paint()
        ..color = s.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5);

  void _queue(Canvas c, Lay y, Skin s, double t, bool sym) {
    final r = v.r;
    for (var i = 0; i < r.cols.length; i++) {
      final q = r.cols[i];
      for (var j = min(q.length, y.rows) - 1; j >= 0; j--) {
        if (q[j] == v.drag && v._far) continue;
        final m = v._at[q[j]] ?? y.queueAt(i, j), z = j == 0 ? y.pod : y.step * .95;
        _pod(c, q[j], m + _shake(q[j]), z, sym, dim: j > 0);
        if (q[j] == v.sel || v.mode == Tool.magnet && j == 0) _ring(c, m, z + 9, s, t);
      }
      final more = q.length - y.rows;
      if (more > 0) drawText(c, '+$more', y.queueAt(i, y.rows - 1) + Offset(y.pod * .52, y.pod * .1), y.pod * .27, s.text);
    }
  }

  /// Parmaktaki vagon ve sonucu: dolacaksa yeşil onay, kalacaksa turuncu kalan sayı.
  void _dragged(Canvas c, Lay y, bool sym) {
    final id = v.drag;
    if (id == null || !v._far) return;
    final m = v._lifted, s = v.over, free = s != null && v.r.open(s);
    _pod(c, id, m, y.pod * 1.12, sym, aim: s ?? -1);
    if (s == null) return;
    final rest = v.r.left[id] - v.preview.length, col = !free ? bad : rest == 0 ? good : warn, o = m + Offset(y.pod * .58, -y.pod * .58), z = y.pod * .32;
    c.drawCircle(o, z + 2.5, Paint()..color = white);
    c.drawCircle(o, z, Paint()..color = col);
    final p = Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = z * .28;
    if (!free) {
      c.drawLine(o - Offset(z * .4, z * .4), o + Offset(z * .4, z * .4), p);
      c.drawLine(o - Offset(-z * .4, z * .4), o + Offset(-z * .4, z * .4), p);
    } else if (rest == 0) {
      c.drawPath(Path()..addPolygon([o + Offset(-z * .45, 0), o + Offset(-z * .1, z * .38), o + Offset(z * .48, -z * .35)], false), p);
    } else {
      drawText(c, '$rest', o, z * 1.05, ink);
    }
  }

  /// İlk bölümlerde yolu gösteren el.
  void _guide(Canvas c, Lay y, double t) {
    final h = v.hint;
    if (h == null) return;
    final k = t % 1.8 / 1.8, e = Curves.easeInOut.transform((k * 1.5 - .15).clamp(0.0, 1.0)), a = v.place(h.$1), b = y.spot(h.$2), m = Offset.lerp(a, b, e)!;
    if (e > 0) drawPod(c, m, y.pod * .9, v.r.l.pods[h.$1].color, v.vLeft[h.$1], aim: h.$2);
    _hand.paint(c, m - const Offset(12, 4));
  }

  @override
  bool shouldRepaint(_PlayPainter o) => true;
}
