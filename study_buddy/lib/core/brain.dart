import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:http/http.dart' as http;

import 'study_engine.dart';

enum BrainState { none, missing, downloading, checking, ready }

/// The AI model file on this phone, and the program that runs it.
///
/// llama.cpp's server runs as a child process that only listens to this phone
/// itself, with a random key, so no other app can use it.
class Brain extends ChangeNotifier {
  Brain(this.folder,
      {http.Client Function()? client,
      this.source = _url,
      this.size = _size,
      this.sha = _sha})
      : _client = client ?? http.Client.new,
        state = BrainState.missing {
    if (_file.existsSync() && _file.lengthSync() == size) {
      state = BrainState.ready;
    }
  }

  /// For places without a phone model, such as the browser preview.
  Brain.none()
      : folder = '',
        _client = http.Client.new,
        source = '',
        size = 0,
        sha = '',
        state = BrainState.none;

  static const _url =
      'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/'
      'qwen2.5-1.5b-instruct-q4_k_m.gguf';
  static const _size = 1117320736;
  static const _sha =
      '6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e';

  final String folder, source, sha;
  final int size;
  final http.Client Function() _client;
  static const _phone = MethodChannel('study_buddy/phone');

  BrainState state;
  double progress = 0;
  String? error;

  File get _file => File('$folder/qwen2.5-1.5b-instruct-q4_k_m.gguf');
  File get _part => File('${_file.path}.part');

  Future<void> _screenOn(bool on) async {
    try {
      await _phone.invokeMethod<void>('keepScreenOn', on);
    } catch (_) {
      // Only a comfort: the download works without it.
    }
  }

  void _set(BrainState s) {
    state = s;
    notifyListeners();
  }

  /// Carries on from where an earlier download stopped.
  Future<void> download() async {
    if (state != BrainState.missing) return;
    error = null;
    progress = 0;
    _set(BrainState.downloading);
    await _screenOn(true);
    final client = _client();
    IOSink? out;
    try {
      await Directory(folder).create(recursive: true);
      var have = await _part.exists() ? await _part.length() : 0;
      if (have > size) {
        await _part.delete();
        have = 0;
      }
      if (have < size) {
        final request = http.Request('GET', Uri.parse(source));
        if (have > 0) request.headers['Range'] = 'bytes=$have-';
        final response = await client.send(request);
        if (response.statusCode != 200 && response.statusCode != 206) {
          throw HttpException('status ${response.statusCode}');
        }
        if (response.statusCode == 200) have = 0;
        out =
            _part.openWrite(mode: have > 0 ? FileMode.append : FileMode.write);
        await out.addStream(
            response.stream.timeout(const Duration(seconds: 60)).map((bytes) {
          have += bytes.length;
          final p = have / size;
          if (p - progress >= 0.005 || p >= 1) {
            progress = p;
            notifyListeners();
          }
          return bytes;
        }));
        await out.close();
        out = null;
        if (have != size) throw const HttpException('stopped early');
      }
      _set(BrainState.checking);
      if ('${await sha256.bind(_part.openRead()).first}' != sha) {
        await _part.delete();
        throw const FormatException('wrong file');
      }
      await _part.rename(_file.path);
      _set(BrainState.ready);
    } catch (e) {
      try {
        await out?.close();
      } catch (_) {
        // The first error is the one to show.
      }
      error = e is FileSystemException
          ? 'The phone could not save the file. Please free at least 2 GB of '
              'space and try again.'
          : 'The download stopped. Check the Wi-Fi and try again. It carries '
              'on from where it stopped.';
      _set(BrainState.missing);
    } finally {
      client.close();
      await _screenOn(false);
    }
  }

  Future<void> remove() async {
    await stop();
    for (final f in [_file, _part]) {
      if (await f.exists()) await f.delete();
    }
    _set(BrainState.missing);
  }

  Process? _process;
  Future<String>? _starting;
  String key = '';

  /// Starts the model if needed. Gives the address that answers questions.
  Future<String> connect() {
    if (state != BrainState.ready) {
      throw const BrainUnavailable(
          'My AI brain is not on this phone yet. Ask a parent to tap the lock '
          'on the first screen and download it.');
    }
    return _starting ??= _start().onError<Object>((e, _) {
      _starting = null;
      debugPrint('The AI could not start: $e');
      throw const BrainUnavailable(
          'My AI brain could not start on this phone. Close other apps and '
          'try again.');
    });
  }

  Future<String> _start() async {
    final programs = await _phone.invokeMethod<String>('programFolder');
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    final random = Random.secure();
    key = [for (var i = 0; i < 32; i++) random.nextInt(16).toRadixString(16)]
        .join();
    final process = await Process.start(
        '$programs/libllama_server_exec.so',
        [
          ...['-m', _file.path, '--host', '127.0.0.1', '--port', '$port'],
          ...['-np', '2', '-c', '4096'],
          ...['-t', '${(Platform.numberOfProcessors ~/ 2).clamp(2, 4)}'],
        ],
        workingDirectory: folder,
        // Not on the command line, where other programs could read it.
        environment: {'LD_LIBRARY_PATH': programs!, 'LLAMA_API_KEY': key});
    _process = process;
    var last = '';
    for (final s in [process.stdout, process.stderr]) {
      s.listen((b) => last = String.fromCharCodes(b));
    }
    var running = true;
    unawaited(process.exitCode.then((_) {
      running = false;
      // Android may stop it to free memory. The next question starts it again.
      if (_process == process) _process = _starting = null;
    }));
    final client = http.Client();
    try {
      for (var i = 0; i < 240 && running; i++) {
        try {
          final r =
              await client.get(Uri.parse('http://127.0.0.1:$port/health'));
          if (r.statusCode == 200) return 'http://127.0.0.1:$port';
        } on Exception {
          // Not listening yet.
        }
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } finally {
      client.close();
    }
    process.kill();
    throw StateError(last);
  }

  Future<void> stop() async {
    final p = _process;
    _process = _starting = null;
    if (p != null) {
      p.kill();
      await p.exitCode;
    }
  }
}

final brainProvider = ChangeNotifierProvider<Brain>((ref) => Brain.none());
