import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/theme.dart';
import '../core/app_state.dart';
import '../core/photo.dart';
import '../core/study_engine.dart';
import '../core/topics.dart';
import '../core/voice.dart';
import '../shared/owl.dart';
import '../shared/thinking.dart';
import '../shared/widgets.dart';
import 'notes.dart';
import 'quiz.dart';

class PhotoScreen extends ConsumerStatefulWidget {
  const PhotoScreen({super.key});
  @override
  ConsumerState<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends ConsumerState<PhotoScreen> {
  bool _busy = false;
  String? _problem;
  List<String> _found = const [];

  Future<void> _take() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    List<String>? found;
    String? problem;
    try {
      found = await ref.read(photoProvider)();
      if (found != null && found.isEmpty) {
        problem = 'I could not read any words. Hold the phone still, close to '
            'the page and in good light.';
      }
    } catch (e) {
      problem = e is UnsupportedError
          ? 'The camera works only in the phone app.'
          : 'The camera did not open. Check that this phone lets Study Buddy '
              'use it, and try again.';
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
      if (found != null) _found = found;
    });
    if (found?.length == 1) _use(found!.single);
  }

  void _use(String text) => open(context,
      ReviewScreen(initial: text.length > 500 ? text.substring(0, 500) : text));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Take a photo')),
      body: PageBody(
        bottom: FilledButton.icon(
            onPressed: _busy ? null : _take,
            icon: const Icon(Icons.photo_camera_rounded),
            label: Text(_found.isEmpty ? 'Open the camera' : 'Take it again')),
        children: [
          OwlSays(
              _busy
                  ? 'Let me read that...'
                  : _problem ??
                      (_found.isEmpty
                          ? 'Take a photo of one printed question, in English.'
                          : 'Which one is your question?'),
              mood: _busy ? OwlMood.thinking : OwlMood.idle),
          for (final f in _found)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.all(16)),
                  onPressed: () => _use(f),
                  child: Text(f)),
            ),
          if (_found.length > 1)
            TextButton(
                onPressed: () => _use(_found.join('\n')),
                child: const Text('Use all of it')),
          if (_found.isEmpty)
            Text('The photo is read on this phone and then deleted.',
                style: text.bodyMedium!.copyWith(color: Palette.inkSoft)),
        ],
      ),
    );
  }
}

/// The main feature: ask by voice, and hear the answer.
class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({super.key});
  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> {
  late final _ears = ref.read(earsProvider);
  bool _listening = false;
  String _words = '';
  HearProblem? _problem;
  String? _note;

  @override
  void initState() {
    super.initState();
    final app = ref.read(appProvider);
    unawaited(app.engine.warmUp(app.classLevel));
    // One tap on the home screen is enough to start talking.
    WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
  }

  Future<void> _listen() async {
    if (!mounted) return;
    await ref.read(mouthProvider).stop();
    if (!mounted) return;
    setState(() {
      _listening = true;
      _words = '';
      _problem = null;
      _note = null;
    });
    await _ears.listen(
        allowOnline: ref.read(appProvider).onlineVoice,
        onWords: (w) {
          if (mounted) setState(() => _words = w);
        },
        onDone: _ask,
        onProblem: (p) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _problem = p;
          });
        });
  }

  Future<void> _ask(String question) async {
    if (!mounted) return;
    setState(() {
      _listening = false;
      _words = question;
    });
    final again = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => AnswerScreen(question: question, speak: true)));
    if (again == true) await _listen();
  }

  Future<void> _getPack() async {
    final ok = await _ears.getPack();
    if (!mounted) return;
    setState(() => _note = ok
        ? 'Android is getting the voice pack. Try again in a few minutes.'
        : 'Open the phone settings, search for "on-device recognition", and '
            'add English (India).');
  }

  @override
  void dispose() {
    _ears.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final problem = _problem;
    return Scaffold(
      appBar: AppBar(title: const Text('Ask AI by voice')),
      body: PageBody(children: [
        OwlSays(
            _note ??
                (_listening
                    ? "I'm listening. Ask me anything!"
                    : switch (problem) {
                        null => 'Tap the button and ask me in English.',
                        HearProblem.heardNothing =>
                          'I did not hear you. Tap the button and try again.',
                        HearProblem.noMic =>
                          'I cannot use the microphone. Please allow it in the '
                              'phone settings for Study Buddy.',
                        HearProblem.noPack =>
                          'This phone needs an English voice pack before I can '
                              'understand you.',
                        HearProblem.noOffline =>
                          'This phone cannot understand speech without '
                              'internet. Ask a parent to tap the lock on the '
                              'first screen and allow online voice.',
                        HearProblem.failed =>
                          'The microphone did not work. Please try again.',
                      }),
            mood: _listening ? OwlMood.thinking : OwlMood.idle),
        const SizedBox(height: 12),
        SoundWave(active: _listening),
        const SizedBox(height: 16),
        Center(
          child: Semantics(
            button: true,
            label: _listening ? 'Finish my question' : 'Start talking',
            child: Material(
              key: const Key('mic'),
              color: _listening ? Palette.coral : Palette.sky,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _listening ? _ears.finish : _listen,
                child: SizedBox.square(
                    dimension: 168,
                    child: Icon(
                        _listening ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 84,
                        color: Colors.white)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (_words.isNotEmpty)
          Text(_words, textAlign: TextAlign.center, style: text.headlineMedium)
        else if (_listening)
          Text('I stop by myself when you stop talking.',
              textAlign: TextAlign.center, style: text.bodyLarge),
        if (problem == HearProblem.noPack && _note == null)
          FilledButton(
              onPressed: _getPack, child: const Text('Get the voice pack')),
        if (problem != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: () => open(context, const ReviewScreen()),
              child: const Text('Type it instead')),
        ],
      ]),
    );
  }
}

/// The child checks the question before asking. Also used for typing.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, this.initial});
  final String? initial;
  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    final app = ref.read(appProvider);
    unawaited(app.engine.warmUp(app.classLevel));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _use(String q) => setState(() => _text.text = q);

  @override
  Widget build(BuildContext context) {
    final typing = widget.initial == null;
    return Scaffold(
      appBar: AppBar(title: Text(typing ? 'Type it' : 'Check the question')),
      body: PageBody(
        bottom: ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, value, __) => FilledButton(
            onPressed: value.text.trim().isEmpty
                ? null
                : () =>
                    open(context, AnswerScreen(question: value.text.trim())),
            child: const Text('Ask AI'),
          ),
        ),
        children: [
          OwlSays(typing
              ? 'What do you want to know?'
              : 'Is this your question? Fix it if I got it wrong.'),
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            style: Theme.of(context).textTheme.titleLarge,
            decoration: const InputDecoration(
                hintText: 'Write your question here', counterText: ''),
          ),
          if (typing) ...[
            const SizedBox(height: 22),
            Text('Try one of these',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final t in topics)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton(
                    onPressed: () => _use(t.question),
                    style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft),
                    child: Text(t.question)),
              ),
          ],
        ],
      ),
    );
  }
}

class AnswerScreen extends ConsumerStatefulWidget {
  const AnswerScreen({super.key, required this.question, this.speak = false});
  final String question;

  /// Read answers aloud without being asked, for questions asked by voice.
  final bool speak;
  @override
  ConsumerState<AnswerScreen> createState() => _AnswerScreenState();
}

class _AnswerScreenState extends ConsumerState<AnswerScreen> {
  late final AppState _app = ref.read(appProvider);
  late final Topic? _topic = _app.engine.topicFor(widget.question);
  late final Mouth _mouth = ref.read(mouthProvider);
  late final _reader = Reader(_mouth);
  late bool _aloud = widget.speak;
  late var _mode = firstMode(widget.question);
  StreamSubscription<Reply>? _sub;
  String _shown = '';
  String? _previous;
  bool _writing = true;
  bool _ok = false;
  bool _counted = false;
  bool _understood = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _sub?.cancel();
    _sub = _app.engine
        .explain(widget.question, _mode,
            classLevel: _app.classLevel, previous: _previous)
        .listen((r) {
      setState(() {
        _shown = r.text;
        _ok = r.ok;
      });
      if (_aloud) _reader.update(r.text, finished: false);
    }, onDone: () {
      setState(() => _writing = false);
      if (_aloud) _reader.update(_shown, finished: true);
      // Only questions that were answered count towards the daily goal.
      if (_ok && !_counted) {
        _counted = true;
        _app.logQuestion(_topic);
      }
    });
  }

  void _explain(ExplainMode mode) {
    _reader.stop();
    setState(() {
      _previous = mode == ExplainMode.steps ? null : _shown;
      _mode = mode;
      _shown = '';
      _writing = true;
      _ok = false;
    });
    _listen();
  }

  void _toggleVoice() {
    if (_mouth.speaking.value) {
      _aloud = false;
      _reader.stop();
    } else {
      _aloud = true;
      _reader.stop();
      _reader.update(_shown, finished: !_writing);
    }
  }

  void _askAgain() => Navigator.of(context).pop(true);

  @override
  void dispose() {
    _sub?.cancel();
    _reader.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final topic = _topic;
    final app = ref.watch(appProvider);
    final subject = topic?.subject ?? 'My question';
    final saved = app.isSaved(widget.question, _shown);
    final another = widget.speak
        ? FilledButton.icon(
            onPressed: _askAgain,
            icon: const Icon(Icons.mic_rounded),
            label: const Text('Ask another question'))
        : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI answer'),
        actions: [
          ValueListenableBuilder(
            valueListenable: _mouth.speaking,
            builder: (_, speaking, __) => IconButton(
                iconSize: 32,
                constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
                tooltip: speaking ? 'Stop reading' : 'Listen',
                onPressed: _shown.isEmpty ? null : _toggleVoice,
                icon: Icon(speaking
                    ? Icons.stop_circle_outlined
                    : Icons.volume_up_rounded)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageBody(children: [
        Text(widget.question, style: text.titleLarge),
        const SizedBox(height: 14),
        if (_shown.isEmpty)
          const Thinking()
        else ...[
          Bubble(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_ok)
                Text(
                    switch (_mode) {
                      ExplainMode.answer => 'Answer',
                      ExplainMode.hint => 'First, a hint',
                      ExplainMode.steps => 'Step by step',
                      ExplainMode.simpler => 'A simpler way',
                      ExplainMode.example => 'An example',
                    },
                    style: text.titleMedium!.copyWith(color: Palette.sky)),
              Text(_shown, style: text.bodyLarge),
            ]),
          ),
          Row(children: [
            Owl(
                size: 92,
                mood: _understood
                    ? OwlMood.happy
                    : _writing
                        ? OwlMood.thinking
                        : OwlMood.encouraging),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _mouth.speaking,
                builder: (_, speaking, __) => speaking
                    ? const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SoundWave(active: true, color: Palette.marigold))
                    : const SizedBox(height: 72),
              ),
            ),
          ]),
          if (_ok && app.engine.isAi)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child: Text(
                  'Written by AI. It can be wrong, so check with your book or '
                  'teacher.',
                  style: text.bodyMedium!.copyWith(color: Palette.inkSoft)),
            ),
        ],
        const SizedBox(height: 8),
        if (!_writing && !_ok)
          another ??
              FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Ask something else')),
        if (!_writing && _ok) ...[
          if (another != null) ...[another, const SizedBox(height: 10)],
          if (_mode == ExplainMode.hint)
            FilledButton(
                onPressed: () => _explain(ExplainMode.steps),
                child: const Text('Show me the steps'))
          else if (!_understood) ...[
            FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Palette.leaf),
                onPressed: () {
                  app.logUnderstood();
                  setState(() => _understood = true);
                },
                icon: const Icon(Icons.star_rounded),
                label: const Text('I understand!')),
            const SizedBox(height: 10),
            if (_mode != ExplainMode.steps) ...[
              OutlinedButton(
                  onPressed: () => _explain(ExplainMode.steps),
                  child: const Text('Show me the steps')),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
                onPressed: () => _explain(ExplainMode.simpler),
                child: const Text('Say it more simply')),
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: () {
                  if (topic != null) app.logConfused(topic);
                  _explain(ExplainMode.example);
                },
                child: const Text("I don't get it, show an example")),
            const SizedBox(height: 10),
            OutlinedButton.icon(
                onPressed: saved
                    ? null
                    : () => app.saveAnswer(widget.question, _shown, subject),
                icon: const Icon(Icons.bookmark_border_rounded),
                label: Text(saved ? 'Answer saved' : 'Save this answer')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
                onPressed: () => downloadNotes(
                    context,
                    ref,
                    [SavedAnswer(widget.question, _shown, subject, app.now())],
                    widget.question),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Download this answer')),
          ] else ...[
            Text('Well done! You earned a star.', style: text.titleLarge),
            const SizedBox(height: 12),
            if (topic != null) ...[
              FilledButton(
                  onPressed: () => open(context,
                      QuizScreen(title: topic.title, questions: topic.quiz)),
                  child: const Text('Play a quiz on this')),
              const SizedBox(height: 10),
              OutlinedButton(
                  onPressed:
                      app.hasCards(topic) ? null : () => app.saveCards(topic),
                  child: Text(app.hasCards(topic)
                      ? 'Saved to your cards'
                      : 'Save the key words as cards')),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Back to home')),
          ],
        ],
      ]),
    );
  }
}
