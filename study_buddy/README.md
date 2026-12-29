# Study Buddy (frontend preview)

English-first Flutter app. Answers come from the real Qwen 2.5 1.5B model: inside
the app on Android, or running on this computer for the browser preview. Camera
and microphone work only in the phone app.

## Android
- Build: `~/flutter/bin/flutter build apk --release --target-platform android-arm64`
- 64-bit phones only. The app downloads the model once (1.1 GB, checked by SHA-256).
- `lib/core/brain.dart` starts llama.cpp's server as a child process. Its files in
  `android/app/src/main/jniLibs/arm64-v8a` are from llama.cpp release b13728
  (MIT, android-arm64), stripped; `llama-server` is renamed `libllama_server_exec.so`.
- Signed with a debug key: fine for testing, not for the Play Store.

## Browser preview
- Build: `~/flutter/bin/flutter build web --release --no-web-resources-cdn --dart-define=AI_SERVER=http://127.0.0.1:8091`
- Run the model and the preview: `tool/preview.sh`, then open http://127.0.0.1:8090
- Without `AI_SERVER` the app uses the built-in sample lessons
- Try the model on test questions: `~/flutter/bin/dart run tool/try_ai.dart http://127.0.0.1:8091`
- Tests: `~/flutter/bin/flutter test`

## Data
SQLite through Drift (`lib/core/database.dart`), on the device only. Table
`children` has one row per child, with that child's progress as JSON in `data`.
Table `settings` holds the last child and the salted hash of the parent PIN.

`web/sqlite3.wasm` and `web/drift_worker.js` come from the drift 2.36.0 release
and must be replaced together when drift is upgraded.

## Where things are
- `lib/core/study_engine.dart`: the interface the on-device model will implement
- `lib/core/qwen_engine.dart`: prompts and calls to the model; `safety_filter.dart` and `maths.dart` check what goes in and out
- `lib/core/export_notes.dart`: notes to `.md` and `.pdf`
- `lib/core/game_data.dart`, `lib/features/games.dart`: study games, no AI

Font: Baloo Thambi 2 (Latin and Tamil), SIL Open Font License, see `assets/fonts/OFL.txt`.
