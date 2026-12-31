import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'level.dart';
import 'pics.dart';
import 'round.dart';

/// Yardımcılar: hamleyi geri al, bekleyen vagonu başka kenara taşı, mıknatısla doldur.
enum Tool { undo, move, magnet }

/// Reklam kuralları tek yerdedir: oyuncuların en çok şikâyet ettiği şey reklam sıklığı.
class AdRules {
  static const firstLevel = 15, everyWins = 5, gapSeconds = 240;
  int wins = 0;
  DateTime? lastFull;

  bool interstitial(int level, DateTime now) =>
      level >= firstLevel && wins >= everyWins && (lastFull == null || now.difference(lastFull!).inSeconds >= gapSeconds);

  /// Tam ekran bir reklam gösterildi (ödüllü olanlar da sayılır).
  void shown(DateTime now) {
    lastFull = now;
    wins = 0;
  }
}

class Win {
  /// Sandıktan çıkan yardımcılar; boşsa sandık açılmadı.
  final List<Tool> chest;
  final int? theme;
  final bool daily, streak;
  const Win({this.chest = const [], this.theme, this.daily = false, this.streak = false});
}

/// Kalıcı durum: bölüm, yardımcılar, günlük bulmacalar, ayarlar ve yarım kalan bölümler.
class Game extends ChangeNotifier {
  static const chestEvery = 5, maxTool = 99, themeAt = [1, 8, 18, 35, 60], reviewAt = 12;
  final Random rng;
  final DateTime Function() now;
  void Function() onSave = () {};
  final ads = AdRules();
  Game({Random? rng, DateTime Function()? now})
      : rng = rng ?? Random(),
        now = now ?? DateTime.now;

  int at = 1, theme = 0, streak = 0, bestStreak = 0, lastDaily = -1, blocks = 0;
  List<int> tools = [3, 1, 1];

  /// Şimdiki bölümde kaçıncı deneme ve resmin en çok yüzde kaçı temizlendi?
  int tries = 1, best = 0;

  /// Bir kez gösterilen açıklamalar.
  final Set<String> seen = {};
  final Set<int> dailies = {};
  bool noAds = false, symbols = false, vibrate = true, reviewed = false;
  Round? _level, _daily;
  int _levelNo = 0, _dailyNo = -1;

  static int dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;
  int get today => dayOf(now());
  int get liveStreak => lastDaily >= today - 1 ? streak : 0;
  bool unlocked(int t) => at >= themeAt[t];

  /// Sandığa kalan yolda kaç bölüm geçildi.
  int get chestStep => (at - 1) % chestEvery;
  bool get wantsInterstitial => !noAds && ads.interstitial(at, now());

  /// `day` verilirse o günün bulmacası, yoksa sıradaki bölüm.
  Round open([int? day]) {
    if (day != null) {
      if (_daily == null || _dailyNo != day || _daily!.won) {
        _daily = Round(dailyFor(day));
        _dailyNo = day;
      }
      return _daily!;
    }
    if (_level == null || _levelNo != at || _level!.won) {
      _level = Round(levelFor(at));
      _levelNo = at;
    }
    return _level!;
  }

  /// Resim albümde kaç kez tamamlandı?
  int owned(int pic) => album[pic];

  List<int> get album {
    if (_albumAt != at) {
      _albumAt = at;
      _album = List.filled(pics.length, 0);
      for (var i = 1; i < at; i++) {
        _album[picOf(i)]++;
      }
    }
    return _album;
  }

  int _albumAt = 0;
  List<int> _album = const [];

  /// Geri alma gibi durumlarda oynanan bölümün yerine geçer.
  Round put(Round r, [int? day]) {
    day == null ? _level = r : _daily = r;
    changed();
    return r;
  }

  /// Kaybedilen denemenin izi: rekor.
  void lost(int percent) {
    best = max(best, percent);
    changed();
  }

  Round restart([int? day]) {
    if (day == null && _level != null && _level!.moves > 0) {
      best = max(best, _level!.percent);
      tries++;
    }
    day == null ? _level = null : _daily = null;
    final r = open(day);
    changed();
    return r;
  }

  /// Kazanılan bölümü işler; her bölüm için bir kez çağrılır.
  Win finish([int? day]) {
    ads.wins++;
    blocks += open(day).l.tiles;
    var chest = <Tool>[], ext = false;
    int? th;
    if (day != null) {
      final fresh = dailies.add(day);
      if (fresh && day == today) {
        streak = lastDaily == today - 1 ? streak + 1 : 1;
        lastDaily = today;
        bestStreak = max(bestStreak, streak);
        ext = true;
      }
      if (fresh) chest = [Tool.values[day % 3]];
      _daily = null;
    } else {
      at++;
      tries = 1;
      best = 0;
      _level = null;
      if (chestStep == 0) chest = [Tool.undo, if ((at - 1) % 10 == 0) Tool.magnet else Tool.values[rng.nextInt(3)], if ((at - 1) % 10 == 0) Tool.move];
      final t = themeAt.indexOf(at);
      if (t > 0) th = t;
    }
    chest.forEach(_give);
    changed();
    return Win(chest: chest, theme: th, daily: day != null, streak: ext);
  }

  void _give(Tool t) => tools[t.index] = min(maxTool, tools[t.index] + 1);

  void reward(List<Tool> l) {
    l.forEach(_give);
    changed();
  }

  bool spend(Tool t) {
    if (tools[t.index] == 0) return false;
    tools[t.index]--;
    changed();
    return true;
  }

  void set(void Function() f) {
    f();
    changed();
  }

  void changed() {
    notifyListeners();
    onSave();
  }

  String encode() => jsonEncode({
        'v': 3, 'at': at, 'th': theme, 'st': streak, 'bs': bestStreak, 'ld': lastDaily, 'b': blocks, 'tl': tools, 'dd': dailies.toList(),
        'na': noAds, 'sy': symbols, 'vi': vibrate, 'rv': reviewed, 'tr': tries, 'be': best, 'sn': seen.toList(),
        if (_level != null && !_level!.won) 'l': [_levelNo, _level!.toJson()],
        if (_daily != null && !_daily!.won) 'd': [_dailyNo, _daily!.toJson()],
      });

  void decode(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>, tl = (j['tl'] as List).cast<int>().toList();
    if ((j['at'] as int) < 1 || tl.length != 3) throw const FormatException('kayıt');
    // 1. sürümün kuralı başkaydı: bölümler baştan başlar, ayarlar ve günlük seri kalır.
    final old = j['v'] == 1;
    at = old ? 1 : j['at'] as int;
    theme = (j['th'] as int).clamp(0, themeAt.length - 1);
    streak = j['st'] as int;
    bestStreak = j['bs'] as int;
    lastDaily = j['ld'] as int;
    blocks = j['b'] as int;
    tools = old ? [3, 1, 1] : tl;
    // Bölümler yenilendiyse eski denemeler sayılmaz.
    final same = j['v'] == 3;
    tries = same ? j['tr'] as int : 1;
    best = same ? j['be'] as int : 0;
    seen
      ..clear()
      ..addAll((j['sn'] as List? ?? const []).cast<String>());
    dailies
      ..clear()
      ..addAll((j['dd'] as List).cast<int>());
    noAds = j['na'] as bool;
    symbols = j['sy'] as bool;
    vibrate = j['vi'] as bool;
    reviewed = j['rv'] as bool;
    // Yarım kalan bölüm okunamazsa yalnız o bölüm baştan başlar; ilerleme korunur.
    (int, Round)? half(Object? o, Level Function(int) make) {
      try {
        final l = o as List?;
        if (l == null) return null;
        final r = Round.load(make(l[0] as int), (l[1] as List).cast<int>());
        return r.won ? null : (l[0] as int, r);
      } catch (_) {
        return null;
      }
    }

    // Başka sürümün bölümleri farklı olabilir: yarım kalan bölüm yenisiyle baştan başlar.
    if (!same) return;
    final a = half(j['l'], levelFor), b = half(j['d'], dailyFor);
    _level = a?.$2;
    _levelNo = a?.$1 ?? 0;
    _daily = b?.$2;
    _dailyNo = b?.$1 ?? -1;
  }
}
