import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Kısa ses efektleri. Sesler önceden yüklenir, telefonda çalan müziği kesmez.
/// Ses çalınamazsa oyun sessizce sürer.
class Sfx {
  static final names = [for (var i = 1; i <= 12; i++) 'al$i', 'kalk', 'engel', 'park', 'tas', 'buz', 'dolu1', 'dolu2', 'dolu3', 'dolu4', 'sontur', 'dugme', 'hediye', 'kazandi', 'takildi'];
  final ValueNotifier<bool> muted = ValueNotifier(false);
  final Map<String, _Voice> _voices = {};

  /// Açılışta bütün sesleri belleğe alır.
  Future<void> warm() async {
    for (final n in names) {
      if (muted.value) return;
      await _voice(n).load();
    }
  }

  _Voice _voice(String n) => _voices[n] ??= _Voice(n);

  DateTime _note = DateTime(2000);

  void play(String name) {
    if (muted.value) return;
    // Bloklar hızla toplanırken ses çağrıları yığılıp oyunu yavaşlatmasın.
    if (name.startsWith('al')) {
      final now = DateTime.now();
      if (now.difference(_note).inMilliseconds < 50) return;
      _note = now;
    }
    _voice(name).play();
  }
}

/// Bir sesin çaları. Kalkış sesi çok sık çaldığı için iki çaları vardır.
class _Voice {
  final String name;
  final List<AudioPlayer> _players = [];
  final List<bool> _busy = [false, false];
  Future<void>? _loading;
  DateTime _last = DateTime(2000);
  int _next = 0;
  _Voice(this.name);

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      for (var i = 0; i < (name == 'kalk' ? 2 : 1); i++) {
        final p = AudioPlayer();
        // Varsayılan hâlinde her çalar, çaldıktan sonra da durmadan kare ister ve pil harcar.
        p.positionUpdater = null;
        await p.setAudioContext(AudioContext(
            android: const AudioContextAndroid(contentType: AndroidContentType.sonification, usageType: AndroidUsageType.game, audioFocus: AndroidAudioFocus.none),
            iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient)));
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setVolume(.7);
        await p.setSource(AssetSource('sfx/$name.wav'));
        _players.add(p);
      }
    } catch (e) {
      debugPrint('ses yüklenemedi ($name): $e');
    }
  }

  Future<void> play() async {
    final now = DateTime.now();
    if (now.difference(_last).inMilliseconds < 45) return;
    _last = now;
    await load();
    if (_players.isEmpty) return;
    final i = _next++ % _players.length;
    if (_busy[i]) return;
    _busy[i] = true;
    try {
      await _players[i].stop();
      await _players[i].resume();
    } catch (e) {
      debugPrint('ses: $e');
    } finally {
      _busy[i] = false;
    }
  }
}
