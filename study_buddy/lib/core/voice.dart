import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum HearProblem {
  /// The microphone is not allowed, or there is none.
  noMic,

  /// The phone cannot turn speech into words by itself.
  noOffline,

  /// It could, but the English voice pack is not downloaded.
  noPack,
  heardNothing,
  failed,
}

/// Turns the child's speech into words. Nothing is recorded or kept.
abstract interface class Ears {
  /// Calls [onWords] while the child speaks, then exactly one of [onDone] and
  /// [onProblem]. Speech leaves the phone only if [allowOnline] is true.
  Future<void> listen(
      {required bool allowOnline,
      required ValueChanged<String> onWords,
      required ValueChanged<String> onDone,
      required ValueChanged<HearProblem> onProblem});

  /// The child has finished: use the words so far.
  Future<void> finish();

  /// Forget it.
  Future<void> cancel();

  /// Asks Android to download the English voice pack. False if it cannot.
  Future<bool> getPack();
}

const _phone = MethodChannel('study_buddy/phone');

class PhoneEars implements Ears {
  final _speech = SpeechToText();
  ValueChanged<String>? _onWords, _onDone;
  ValueChanged<HearProblem>? _onProblem;
  String _words = '';
  Timer? _late;

  /// Indian English first. Many phones only have US English offline.
  static const _languages = ['en_IN', 'en_US'];
  int _language = 0;
  bool _online = false;

  void _end(String? words, [HearProblem? problem]) {
    final done = _onDone, failed = _onProblem;
    _late?.cancel();
    _onWords = _onDone = _onProblem = null;
    if (problem != null) {
      failed?.call(problem);
    } else if (words == null || words.trim().isEmpty) {
      failed?.call(HearProblem.heardNothing);
    } else {
      done?.call(words.trim());
    }
  }

  void _status(String s) {
    if (_onDone == null) return;
    // The last words can arrive a moment after the end.
    if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) {
      _late?.cancel();
      _late = Timer(const Duration(milliseconds: 1200), () => _end(_words));
    }
  }

  void _error(String code) {
    if (_onDone == null) return;
    if (_words.isNotEmpty) return _end(_words);
    if (code.startsWith('error_language') &&
        _language + 1 < _languages.length) {
      _language++; // Kept for next time.
      unawaited(_open());
      return;
    }
    _end(
        null,
        switch (code) {
          'error_no_match' ||
          'error_speech_timeout' =>
            HearProblem.heardNothing,
          'error_permission' => HearProblem.noMic,
          'error_language_unavailable' ||
          'error_language_not_supported' =>
            HearProblem.noPack,
          _ => HearProblem.failed,
        });
  }

  Future<void> _open() async {
    try {
      await _speech.listen(
          onResult: (r) {
            _words = r.recognizedWords;
            if (r.finalResult) {
              _end(_words);
            } else {
              _onWords?.call(_words);
            }
          },
          listenOptions: SpeechListenOptions(
              // With permission to go online, the usual service is used: it
              // works even when the offline voice pack is missing.
              onDevice: !_online,
              localeId: _languages[_language],
              listenFor: const Duration(seconds: 30),
              pauseFor: const Duration(seconds: 3)));
    } catch (e) {
      debugPrint('Listening failed: $e');
      _end(null, HearProblem.failed);
    }
  }

  @override
  Future<void> listen(
      {required bool allowOnline,
      required ValueChanged<String> onWords,
      required ValueChanged<String> onDone,
      required ValueChanged<HearProblem> onProblem}) async {
    await cancel();
    _words = '';
    _onWords = onWords;
    _onDone = onDone;
    _onProblem = onProblem;
    try {
      // The package goes online without asking when a phone has no offline
      // speech, so this is checked first.
      final offline = !kIsWeb &&
          (await _phone.invokeMethod<bool>('canListenOffline') ?? false);
      if (!offline && !allowOnline) return _end(null, HearProblem.noOffline);
      final ready = await _speech.initialize(
          onStatus: _status,
          onError: (e) => _error(e.errorMsg),
          options: [SpeechToText.androidNoBluetooth]);
      if (_onDone == null) return; // Left the screen while asking.
      if (!ready) return _end(null, HearProblem.noMic);
      _online = allowOnline;
      await _open();
    } catch (e) {
      debugPrint('Listening failed: $e');
      _end(null, HearProblem.failed);
    }
  }

  @override
  Future<void> finish() async {
    await _speech.stop();
    if (_onDone != null) _status(SpeechToText.doneStatus);
  }

  @override
  Future<void> cancel() async {
    _late?.cancel();
    _onWords = _onDone = _onProblem = null;
    if (_speech.isListening) await _speech.cancel();
  }

  @override
  Future<bool> getPack() async {
    try {
      _language = 0; // The new pack may be Indian English.
      return await _phone.invokeMethod<bool>('getSpeechPack') ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// Says sentences one after another.
abstract interface class Mouth {
  ValueListenable<bool> get speaking;
  Future<void> say(String sentence);
  Future<void> stop();
}

class PhoneMouth implements Mouth {
  final _tts = FlutterTts();
  Future<void>? _ready;
  int _waiting = 0;
  int _turn = 0;

  @override
  final ValueNotifier<bool> speaking = ValueNotifier(false);

  Future<void> _setUp() async {
    void next() {
      if (_waiting > 0) _waiting--;
      speaking.value = _waiting > 0;
    }

    _tts.setCompletionHandler(next);
    _tts.setErrorHandler((_) => next());
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _tts.setQueueMode(1);
    }
    // An Indian English voice that is already on the phone, if there is one.
    try {
      final voices = (await _tts.getVoices as List).cast<Map>().where((v) =>
          '${v['network_required'] ?? '0'}' == '0' &&
          '${v['locale']}'.startsWith('en'));
      final best = voices.where((v) => '${v['locale']}' == 'en-IN').firstOrNull;
      if (best != null) {
        await _tts.setVoice(
            {'name': '${best['name']}', 'locale': '${best['locale']}'});
      } else {
        await _tts.setLanguage('en-US');
      }
    } catch (_) {
      // The phone's usual voice is used.
    }
    await _tts.setSpeechRate(0.45);
  }

  @override
  Future<void> say(String sentence) async {
    final turn = _turn;
    _waiting++;
    speaking.value = true;
    try {
      await (_ready ??= _setUp());
      if (turn == _turn) await _tts.speak(sentence);
    } catch (e) {
      debugPrint('Speaking failed: $e');
      _waiting = 0;
      speaking.value = false;
    }
  }

  @override
  Future<void> stop() async {
    _turn++;
    _waiting = 0;
    speaking.value = false;
    try {
      await _tts.stop();
    } catch (_) {
      // Nothing was being said.
    }
  }
}

/// Reads an answer aloud while it is still being written.
class Reader {
  Reader(this._mouth);
  final Mouth _mouth;
  String _said = '';

  void update(String text, {required bool finished}) {
    if (!text.startsWith(_said)) {
      // The answer was replaced, for example after a wrong sum.
      _mouth.stop();
      _said = '';
    }
    // A whole sentence or line. A full stop inside 3.14 does not end one.
    final sentence = RegExp(r'\s*(?:[^\n]*?[.!?]+(?=\s)|[^\n]+(?=\n))');
    while (true) {
      final next = sentence.matchAsPrefix(text, _said.length);
      if (next == null) break;
      _say(next[0]!);
    }
    if (finished) _say(text.substring(_said.length));
  }

  void _say(String part) {
    _said += part;
    final words = spoken(part);
    if (words.isNotEmpty) _mouth.say(words);
  }

  void stop() {
    _said = '';
    _mouth.stop();
  }

  /// Signs in words, because voices skip or misread them.
  static String spoken(String s) => s
      .replaceAll('=', ' equals ')
      .replaceAll(RegExp('[×*]'), ' times ')
      .replaceAll('÷', ' divided by ')
      .replaceAll('+', ' plus ')
      .replaceAllMapped(
          RegExp(r'(\d)\s*[−–-]\s*(\d)'), (m) => '${m[1]} minus ${m[2]}')
      .replaceAllMapped(
          RegExp(r'(\d+)\s*/\s*(\d+)'), (m) => '${m[1]} over ${m[2]}')
      .replaceAll(RegExp(r'[#"_()\[\]]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

final earsProvider = Provider<Ears>((ref) => PhoneEars());
final mouthProvider = Provider<Mouth>((ref) => PhoneMouth());
