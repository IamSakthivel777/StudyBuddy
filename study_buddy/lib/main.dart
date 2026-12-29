import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/app_state.dart';
import 'core/brain.dart';
import 'core/database.dart';
import 'core/qwen_engine.dart';
import 'core/study_engine.dart';

/// Set by tool/preview.sh. Empty means sample answers.
const _aiServer = String.fromEnvironment('AI_SERVER');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final brain = android
      ? Brain((await getApplicationSupportDirectory()).path)
      : Brain.none();
  final engine = android
      ? QwenEngine.onPhone(brain.connect, () => brain.key)
      : _aiServer.isEmpty
          ? const DemoEngine()
          : QwenEngine(_aiServer);
  var state = AppState(engine: engine, db: AppDatabase.onDevice());
  try {
    await state.load();
  } catch (e) {
    // Still usable, but nothing is kept. Parents see this in their area, and
    // the stored data is left as it is.
    state = AppState(engine: engine)..saveError = '$e';
  }
  runApp(ProviderScope(overrides: [
    appProvider.overrideWith((_) => state),
    brainProvider.overrideWith((_) => brain),
  ], child: const StudyBuddyApp()));
}
