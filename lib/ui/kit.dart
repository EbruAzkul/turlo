import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../art/skin.dart';

TextStyle txt(double size, Color c, {FontWeight w = FontWeight.w900, double gap = 0}) => TextStyle(fontFamily: 'Roboto', fontSize: size, color: c, fontWeight: w, height: 1.2, letterSpacing: gap);

/// Temadan türeyen yardımcı renkler.
extension SkinInk on Skin {
  Color get soft => text.withValues(alpha: .78);
  Color get panel => light ? const Color(0xFFFFFFFF) : mix(dot, board, .45);
  Color get button => light ? const Color(0xFFE4DEF2) : mix(board, frame, .4);
  Color get onAccent => light ? const Color(0xFFFFFFFF) : const Color(0xFF2B2150);
}

/// Basınca hafifçe küçülen düz düğme.
class Push extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color, border;
  final double radius;
  final EdgeInsets padding;
  final double? width, height;
  final String label;
  const Push({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
    required this.color,
    this.border = const Color(0x00000000),
    this.radius = 14,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
  });
  @override
  State<Push> createState() => _PushState();
}

class _PushState extends State<Push> {
  bool _down = false;
  void _set(bool d) => widget.onTap == null ? null : setState(() => _down = d);
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    label: widget.label,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .95 : 1,
        duration: const Duration(milliseconds: 70),
        child: Container(
          width: widget.width,
          height: widget.height,
          alignment: widget.height == null ? null : Alignment.center,
          padding: widget.padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(widget.color, const Color(0xFFFFFFFF), .13)!, widget.color]),
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: widget.border, width: 2),
          ),
          child: widget.child,
        ),
      ),
    ),
  );
}

class IconPush extends StatelessWidget {
  final IconData icon;
  final String label;
  final Skin s;
  final VoidCallback onTap;
  const IconPush(this.s, this.icon, this.label, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Push(
    label: label,
    onTap: onTap,
    color: s.button,
    width: 46,
    height: 46,
    child: Icon(icon, size: 25, color: s.text),
  );
}

class Bar extends StatelessWidget {
  final double v, height;
  final Skin s;
  const Bar(this.s, this.v, {super.key, this.height = 12});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: SizedBox(
      height: height,
      child: ColoredBox(
        color: s.light ? const Color(0x33000000) : const Color(0x73000000),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: v.clamp(0, 1)),
          duration: const Duration(milliseconds: 350),
          builder: (_, q, _) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: q,
            child: ColoredBox(color: s.accent),
          ),
        ),
      ),
    ),
  );
}

/// Tema zemini; geniş ekranda içeriği telefon genişliğinde ortalar.
class Sheet extends StatelessWidget {
  final Skin s;
  final Widget child;
  const Sheet(this.s, {super.key, required this.child});
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // Saat ve pil simgeleri açık temada koyu, koyu temada açık olur.
    value: (s.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(statusBarColor: const Color(0x00000000), systemNavigationBarColor: s.bottom),
    child: Scaffold(
      backgroundColor: s.bottom,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [s.top, s.bottom]),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 500), child: child),
          ),
        ),
      ),
    ),
  );
}

/// Karartılmış zemin üstünde ortalanan kutu.
class Dialogue extends StatelessWidget {
  final Skin s;
  final List<Widget> children;
  const Dialogue(this.s, {super.key, required this.children});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    builder: (_, q, child) => ColoredBox(
      color: Color.fromRGBO(4, 5, 12, .74 * q),
      child: Center(
        child: SingleChildScrollView(
          child: Transform.scale(scale: .9 + .1 * q, child: child),
        ),
      ),
    ),
    child: Container(
      width: 320,
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        color: s.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.frame, width: 2),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );
}
