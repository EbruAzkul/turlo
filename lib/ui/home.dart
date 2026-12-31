import 'dart:math';

import 'package:flutter/material.dart';

import '../art/paint.dart';
import '../art/skin.dart';
import '../audio/sfx.dart';
import '../game/game.dart';
import '../game/level.dart';
import '../game/pics.dart';
import '../shop/ads.dart';
import '../shop/ids.dart';
import '../shop/shop.dart';
import 'kit.dart';
import 'play.dart';
import 'str.dart';

/// Ekranların ortak kullandığı parçalar.
class Kit {
  final Game g;
  final Sfx sfx;
  final Ads ads;
  final Shop shop;
  final Future<void> Function()? askReview;
  const Kit(this.g, this.sfx, this.ads, this.shop, [this.askReview]);

  void go(BuildContext c, Widget w) {
    sfx.play('dugme');
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));
  }

  Widget play([int? day]) => PlayScreen(g: g, sfx: sfx, ads: ads, day: day, askReview: askReview);
}

Color gold(Skin s) => s.accent;

class HomeScreen extends StatelessWidget {
  final Kit k;
  const HomeScreen(this.k, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: k.g,
        builder: (context, _) {
          final g = k.g, s = skins[g.theme], done = g.dailies.contains(g.today);
          return Sheet(
            s,
            child: LayoutBuilder(builder: (context, box) {
              final art = min(box.maxWidth * .92, max(120.0, box.maxHeight - 380));
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
                    child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Row(children: [
                        if (g.liveStreak > 0) ...[
                          Icon(Icons.local_fire_department_rounded, size: 27, color: gold(s)),
                          const SizedBox(width: 4),
                          Text('${g.liveStreak} ${tr('days')}', style: txt(19, s.text)),
                        ],
                        const Spacer(),
                        IconPush(s, Icons.settings_rounded, tr('settings'), () => k.go(context, SettingsScreen(k))),
                      ]),
                      RepaintBoundary(child: CustomPaint(size: Size(art, art * .92), painter: LogoPainter(s))),
                      Column(children: [
                        Push(
                          label: '${tr('play')}, ${tr('level')} ${g.at}',
                          onTap: () => k.go(context, k.play()),
                          color: s.accent,
                          radius: 22,
                          height: 82,
                          width: double.infinity,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(tr('play'), style: txt(28, s.onAccent)),
                            Text('${tr('level')} ${g.at}${isHard(g.at) ? ' · ${tr('hard')}' : ''}', style: txt(16, s.onAccent, w: FontWeight.w500)),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        Push(
                          label: tr(done ? 'dailyDone' : 'daily'),
                          onTap: () => k.go(context, DailyScreen(k)),
                          color: s.button,
                          border: s.frame,
                          radius: 20,
                          height: 66,
                          width: double.infinity,
                          child: FittedBox(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(children: [
                                Icon(done ? Icons.check_circle_rounded : Icons.calendar_month_rounded, size: 28, color: gold(s)),
                                const SizedBox(width: 10),
                                Text(tr(done ? 'dailyDone' : 'daily'), style: txt(19, s.text)),
                              ]),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(children: [
                          for (final (key, count, page) in [('album', '${min(pics.length, g.at - 1)}/${pics.length}', () => AlbumScreen(k)), ('themes', '${Game.themeAt.where((b) => g.at >= b).length}/${skins.length}', () => ThemeScreen(k))]) ...[
                            if (key == 'themes') const SizedBox(width: 12),
                            Expanded(
                              child: Push(
                                label: tr(key),
                                onTap: () => k.go(context, page()),
                                color: s.button,
                                radius: 16,
                                height: 54,
                                child: FittedBox(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Row(children: [
                                      Icon(key == 'album' ? Icons.photo_library_rounded : Icons.palette_rounded, size: 23, color: gold(s)),
                                      const SizedBox(width: 8),
                                      Text('${tr(key)}  $count', style: txt(16.5, s.text)),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ]),
                      ]),
                    ]),
                  ),
                ),
              );
            }),
          );
        },
      );
}

/// Ad ve oyunun kendisi: raydaki vagonların ortasında blok blok bir kalp.
class LogoPainter extends CustomPainter {
  final Skin s;
  final bool name;
  const LogoPainter(this.s, {this.name = true});
  static final _heart = raster(0, 11, 11);
  @override
  void paint(Canvas c, Size z) {
    final w = z.width, side = name ? min(w * .74, z.height * .74) : w * .9, box = Rect.fromCenter(center: Offset(w / 2, name ? side / 2 : z.height / 2), width: side, height: side), band = side * .15;
    final d = box.deflate(band * .62), rr = RRect.fromRectAndRadius(d, Radius.circular(side * .2));
    Paint line(Color q, double k) => Paint()
      ..color = q
      ..style = PaintingStyle.stroke
      ..strokeWidth = k;
    c.drawRRect(rr.shift(Offset(0, side * .02)), line(ink.withValues(alpha: .3), band));
    c.drawRRect(rr, line(mix(s.dot, s.frame, .45), band));
    c.drawRRect(rr, line(s.dot, band * .82));
    c.drawRRect(rr.deflate(band * .5), Paint()..color = s.board);
    drawPic(c, d.deflate(band * .8), 11, 11, _heart);
    final u = side * .205;
    drawPod(c, Offset(d.left, d.center.dy + side * .12), u, 8, 24, aim: 3);
    drawPod(c, Offset(d.right, d.center.dy - side * .14), u, 4, 12, aim: 1);
    drawPod(c, Offset(d.center.dx + side * .06, d.bottom), u, 2, 36, aim: 0);
    if (!name) return;
    final tp = TextPainter(textDirection: TextDirection.ltr, text: TextSpan(text: 'TURLO', style: txt(z.height * .2, s.text, gap: w * .012)))..layout();
    tp.paint(c, Offset((w - tp.width) / 2, z.height * .78));
    tp.dispose();
  }

  @override
  bool shouldRepaint(LogoPainter o) => o.s != s;
}

/// Tamamlanan resimler. Aynı resim yeniden tamamlandıkça çerçevesi değerlenir.
class AlbumScreen extends StatelessWidget {
  final Kit k;
  const AlbumScreen(this.k, {super.key});
  static final _small = <int, List<int>>{};
  static List<int> small(int p) => _small[p] ??= raster(p, 14, 15);
  @override
  Widget build(BuildContext context) {
    final g = k.g, s = skins[g.theme], have = g.album;
    return Sheet(
      s,
      child: Column(children: [
        _Head(s, '${tr('album')}  ${have.where((n) => n > 0).length}/${pics.length}'),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 12),
            itemCount: pics.length,
            itemBuilder: (_, p) => Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: FramePainter(14, 15, small(p), rank: have[p])),
              if (have[p] == 0) Center(child: Text('?', style: txt(34, s.frame))),
              if (have[p] > 1)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: s.accent, borderRadius: BorderRadius.circular(9)),
                    child: Text('×${have[p]}', style: txt(13, s.onAccent)),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Head extends StatelessWidget {
  final Skin s;
  final String title;
  const _Head(this.s, this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          IconPush(s, Icons.arrow_back_rounded, tr('back'), () => Navigator.of(context).pop()),
          Expanded(child: Text(title, textAlign: TextAlign.center, style: txt(22, s.text))),
          const SizedBox(width: 46),
        ]),
      );
}

/// Günlük bulmaca takvimi: kaçırılan günler de oynanabilir.
class DailyScreen extends StatefulWidget {
  final Kit k;
  const DailyScreen(this.k, {super.key});
  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  static const back = 5;
  int off = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.k.g,
        builder: (context, _) {
          final g = widget.k.g, s = skins[g.theme], now = g.now(), m = DateTime.utc(now.year, now.month - off), n = DateTime.utc(m.year, m.month + 1, 0).day;
          final first = Game.dayOf(m), done = g.dailies.contains(g.today);
          return Sheet(
            s,
            child: Column(children: [
              _Head(s, tr('daily')),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final (a, b) in [('streak', g.liveStreak), ('best', g.bestStreak)]) Column(children: [Text('$b', style: txt(30, gold(s))), Text(tr(a), style: txt(14.5, s.soft, w: FontWeight.w500))]),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Opacity(opacity: off < back ? 1 : .3, child: IconPush(s, Icons.chevron_left_rounded, '<', () => off < back ? setState(() => off++) : null)),
                      Expanded(child: Text('${tr('months').split(',')[m.month - 1]} ${m.year}', textAlign: TextAlign.center, style: txt(19, s.text))),
                      Opacity(opacity: off > 0 ? 1 : .3, child: IconPush(s, Icons.chevron_right_rounded, '>', () => off > 0 ? setState(() => off--) : null)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [for (final w in tr('week').split(',')) Expanded(child: Text(w, textAlign: TextAlign.center, style: txt(13, s.soft, w: FontWeight.w500)))]),
                    const SizedBox(height: 4),
                    GridView.count(
                      crossAxisCount: 7,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 1; i < m.weekday; i++) const SizedBox(),
                        for (var d = 0; d < n; d++) _day(context, s, d + 1, first + d),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!done)
                      Push(
                        label: '${tr('play')} ${dayLabel(now)}',
                        onTap: () => widget.k.go(context, widget.k.play(g.today)),
                        color: s.accent,
                        radius: 20,
                        height: 66,
                        width: double.infinity,
                        child: Text('${tr('play')} · ${dayLabel(now)}', style: txt(21, s.onAccent)),
                      )
                    else
                      Text(tr('dailyDone'), style: txt(17, s.text)),
                  ]),
                ),
              ),
            ]),
          );
        },
      );

  Widget _day(BuildContext context, Skin s, int d, int day) {
    final g = widget.k.g, done = g.dailies.contains(day), today = day == g.today, open = day <= g.today && !done;
    return Semantics(
      button: open,
      label: '$d${done ? ' ✓' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open ? () => widget.k.go(context, widget.k.play(day)) : null,
        child: Container(
          margin: const EdgeInsets.all(3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done ? s.accent : day > g.today ? null : s.button,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: today ? s.text : const Color(0x00000000), width: 2),
          ),
          child: done ? Icon(Icons.check_rounded, size: 22, color: s.onAccent) : Text('$d', style: txt(16, day > g.today ? s.text.withValues(alpha: .35) : s.text)),
        ),
      ),
    );
  }
}

class ThemeScreen extends StatelessWidget {
  final Kit k;
  const ThemeScreen(this.k, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: k.g,
        builder: (context, _) {
          final g = k.g, s = skins[g.theme];
          return Sheet(
            s,
            child: Column(children: [
              _Head(s, tr('themes')),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .92, mainAxisSpacing: 14, crossAxisSpacing: 14),
                  itemCount: skins.length,
                  itemBuilder: (context, i) {
                    final open = g.unlocked(i), on = g.theme == i, q = skins[i], text = on ? tr('inUse') : open ? tr('use') : tr('opensAt', Game.themeAt[i]);
                    return Semantics(
                      button: open,
                      label: '${skinName(i)}, $text',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: open
                            ? () {
                                g.set(() => g.theme = i);
                                k.sfx.play('hediye');
                              }
                            : null,
                        child: Column(children: [
                          Expanded(
                            child: Opacity(
                              opacity: open ? 1 : .45,
                              child: Container(
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [q.top, q.bottom]),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: on ? s.accent : q.frame, width: on ? 4 : 2),
                                ),
                                child: CustomPaint(size: Size.infinite, painter: _ThemePainter(q)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(skinName(i), style: txt(16.5, s.text)),
                          Text(text, style: txt(14, s.soft, w: FontWeight.w500)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ]),
          );
        },
      );
}

class _ThemePainter extends CustomPainter {
  final Skin s;
  const _ThemePainter(this.s);
  @override
  void paint(Canvas c, Size z) {
    final u = z.shortestSide * .84;
    c.translate((z.width - u) / 2, (z.height - u) / 2);
    LogoPainter(s, name: false).paint(c, Size.square(u));
  }

  @override
  bool shouldRepaint(_ThemePainter o) => false;
}

class SettingsScreen extends StatelessWidget {
  final Kit k;
  const SettingsScreen(this.k, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([k.g, k.sfx.muted, k.shop.price]),
        builder: (context, _) {
          final g = k.g, s = skins[g.theme], price = k.shop.price.value;
          Widget flip(String label, bool v, VoidCallback f) => Semantics(
                toggled: v,
                label: label,
                excludeSemantics: true,
                onTap: f,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: f,
                  child: SizedBox(
                    height: 60,
                    child: Row(children: [
                      Expanded(child: Text(label, style: txt(18, s.text, w: FontWeight.w500))),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 56,
                        height: 32,
                        padding: const EdgeInsets.all(4),
                        alignment: v ? Alignment.centerRight : Alignment.centerLeft,
                        decoration: BoxDecoration(color: v ? s.accent : s.button, borderRadius: BorderRadius.circular(16), border: Border.all(color: v ? s.accent : s.frame, width: 1.5)),
                        child: Container(width: 22, decoration: BoxDecoration(color: v ? s.onAccent : s.soft, shape: BoxShape.circle)),
                      ),
                    ]),
                  ),
                ),
              );
          Widget button(String label, VoidCallback f, {bool main = false}) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Push(
                    label: label,
                    onTap: f,
                    color: main ? s.accent : s.button,
                    height: main ? 60 : 50,
                    width: double.infinity,
                    radius: 16,
                    child: FittedBox(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(label, style: txt(main ? 19 : 16.5, main ? s.onAccent : s.text))))),
              );
          void note(String m) {
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
          }

          return Sheet(
            s,
            child: Column(children: [
              _Head(s, tr('settings')),
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
                  flip(tr('sound'), !k.sfx.muted.value, () => k.sfx.muted.value = !k.sfx.muted.value),
                  flip(tr('vibrate'), g.vibrate, () => g.set(() => g.vibrate = !g.vibrate)),
                  flip(tr('symbols'), g.symbols, () => g.set(() => g.symbols = !g.symbols)),
                  const SizedBox(height: 10),
                  if (g.noAds)
                    Text(tr('noAdsOn'), textAlign: TextAlign.center, style: txt(17, gold(s)))
                  else if (price != null) ...[
                    button('${tr('noAds')} · $price', () async => await k.shop.buy() ? null : note(tr('noBuy')), main: true),
                    button(tr('restore'), () async => await k.shop.restore() ? null : note(tr('noOld'))),
                  ],
                  if (k.ads.hasPrivacy) button(tr('privacy'), k.ads.privacy),
                  button(tr('policy'), () => k.go(context, PolicyScreen(s))),
                  const SizedBox(height: 26),
                  TextButton(
                      onPressed: () => showLicensePage(context: context, applicationName: 'Turlo'),
                      child: Text('Turlo 2.1', style: txt(14, s.soft, w: FontWeight.w500))),
                ]),
              ),
            ]),
          );
        },
      );
}

class PolicyScreen extends StatelessWidget {
  final Skin s;
  const PolicyScreen(this.s, {super.key});
  @override
  Widget build(BuildContext context) => Sheet(
        s,
        child: Column(children: [
          _Head(s, tr('policy')),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 24), children: [
              for (final p in [...policy, if (Ids.contact.isNotEmpty) Ids.contact])
                Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(p, style: txt(16, s.text, w: FontWeight.w500).copyWith(height: 1.45))),
            ]),
          ),
        ]),
      );
}
