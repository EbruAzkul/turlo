// Oynama betikleri için çözümler: flutter test tool/sol_test.dart --dart-define=OUT=dosya
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:turlo/game/game.dart';
import 'package:turlo/game/level.dart';

void main() => test('çözümler', () {
      Map<String, Object> m(Level l) => {'w': l.w, 'h': l.h, 'cols': l.cols, 'sol': [for (final (a, b) in l.sol) [a, b]]};
      File(const String.fromEnvironment('OUT')).writeAsStringSync(jsonEncode({for (var n = 1; n <= 160; n++) '$n': m(levelFor(n)), 'gun': m(dailyFor(Game.dayOf(DateTime.now())))}));
    });
