import 'dart:ui';

/// Blok renkleri; sırası level.dart'taki harflerle aynıdır.
const paints = [
  Color(0xFF332C47), Color(0xFFF6F7FF), Color(0xFFF23B4E), Color(0xFFFF8B1F), Color(0xFFFFD330), Color(0xFF93DE3C), Color(0xFF1FA35B), //
  Color(0xFF3FD0EE), Color(0xFF2B6BF3), Color(0xFF9B4BEF), Color(0xFFFF86C3), Color(0xFF9A5A34), Color(0xFFFFCB99),
];
const rock = Color(0xFF8A93AD);

class Skin {
  /// Zemin üstü ve altı, tahta, ray, çerçeve, vurgu, yazı.
  final Color top, bottom, board, dot, frame, accent, text;
  const Skin(this.top, this.bottom, this.board, this.dot, this.frame, this.accent, this.text);
  bool get light => text.computeLuminance() < .5;
}

const skins = [
  Skin(Color(0xFF6E8CFF), Color(0xFF4A45C9), Color(0xFF46519E), Color(0xFF2A2F74), Color(0xFF7C8AE6), Color(0xFFFFD330), Color(0xFFFFFFFF)),
  Skin(Color(0xFF2FB8A6), Color(0xFF12625F), Color(0xFF2F6E70), Color(0xFF0E4346), Color(0xFF5CC4B4), Color(0xFFFFD330), Color(0xFFFFFFFF)),
  Skin(Color(0xFFFFB07A), Color(0xFFD9486B), Color(0xFF8A4668), Color(0xFF5B2348), Color(0xFFF08F9A), Color(0xFFFFE15A), Color(0xFFFFFFFF)),
  Skin(Color(0xFF2B2F45), Color(0xFF12141F), Color(0xFF3B415C), Color(0xFF0A0C14), Color(0xFF525A7C), Color(0xFF7CF0B0), Color(0xFFFFFFFF)),
  Skin(Color(0xFFF4F1FA), Color(0xFFDCD5EC), Color(0xFF9A93B8), Color(0xFF5E5780), Color(0xFFBDB4D6), Color(0xFF6B3FD4), Color(0xFF2B2440)),
];

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
