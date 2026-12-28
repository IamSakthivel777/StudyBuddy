# Study Buddy AI

An AI study helper for school children. The AI runs **on the phone**, so it answers without internet after one model download.

<p align="center">
  <a href="https://cdn.jsdelivr.net/gh/IamSakthivel777/StudyBuddy@main/demo-video/study-buddy-demo-github-720p-120fps.mp4"><img src="demo-video/preview.gif" width="320" alt="Moving preview of the Study Buddy demo. Click to watch the full video with sound."></a>
</p>

<p align="center"><b><a href="https://cdn.jsdelivr.net/gh/IamSakthivel777/StudyBuddy@main/demo-video/study-buddy-demo-github-720p-120fps.mp4">▶ Watch the full video with sound</a></b> (78 seconds)</p>

The [1080p version](https://github.com/IamSakthivel777/StudyBuddy/raw/main/demo-video/study-buddy-demo-1080p-120fps.mp4) at 120 fps downloads to your device.

**[Download the Android app](StudyBuddy-0.2.0.apk)** (31 MB, test version)

## What it does

- **Ask AI by voice**, photo or typing, and hear the answer read aloud
- **Explains in different ways**: a hint, steps, a simpler answer or an example
- **Checks sums** with a built-in calculator
- **Quizzes, flashcards and 7 games**, with stars, streaks and badges
- **Daily Thirukkural** and general knowledge, notes to PDF, exam countdown
- **Child safety checks** and a parent area with a PIN

| Part | Status |
|---|---|
| Android app (English answers, Qwen 2.5 1.5B) | Working test version, 0.2.0 |
| Tanglish AI | Beta, not in the app yet. It can still make mistakes |

## How it all fits together

```mermaid
flowchart LR
  UI[Flutter screens] --> ENG[AI engine]
  ENG --> SAFE[Safety checks<br>and calculator]
  SAFE --> LLM[AI model<br>on the phone]
  UI --> DB[(Progress saved<br>on the phone)]
```

## App flow

```mermaid
flowchart TD
  A[Open the app] --> B{First time?}
  B -- Yes --> C[Add name and class]
  C --> D[Parent downloads the AI once, 1.1 GB]
  D --> H[Home]
  B -- No --> H
  H --> V[Ask by voice]
  H --> P[Take a photo]
  H --> T[Type it]
  H --> Q[Quiz]
  H --> F[Flashcards]
  H --> G[7 games]
  H --> K[Kural and GK for today]
  H --> N[Notes, exams, badges]
  H --> L[Parent area with PIN]
  P --> R[Check the question]
  T --> R
  V --> AI[AI answer]
  R --> AI
  AI --> U{Understood?}
  U -- Yes --> S[Earn a star]
  U -- No --> X[Steps, simpler answer or example]
  X --> U
```

## How a question is answered

```mermaid
flowchart TD
  Q[Child's question] --> R{Fixed safety rules}
  R -- Child may be in danger --> HELP[Kind message and Childline 1098]
  R -- Bad words, links, phone numbers --> NO[Ask a grown-up you trust]
  R -- OK --> S{Clearly harmless,<br>such as a sum?}
  S -- Yes --> M
  S -- No --> G{AI safety check}
  G -- Not suitable --> NO
  G -- OK --> M[Calculator solves simple sums<br>Known facts are added]
  M --> L[Qwen writes the answer on the phone]
  L --> W{Words safe?}
  W -- No --> NO
  W -- Yes --> C{Sums correct?}
  C -- Yes --> OUT[Show the answer, read it aloud]
  C -- No, first try --> L
  C -- No, second try --> FB[Show the calculator's answer<br>or say 'I am not sure']
```

## Voice flow

```mermaid
sequenceDiagram
  actor Child
  participant App
  participant Speech as Phone speech recognition
  participant AI as Qwen on the phone
  participant TTS as Phone voice
  Child->>App: Taps "Ask AI by voice"
  App->>AI: Warm up
  App->>Speech: Listen
  Child->>Speech: Asks a question
  Speech-->>App: Words
  App->>AI: Safety check, then the question
  AI-->>App: Answer, piece by piece
  App->>TTS: Read each sentence aloud
  TTS-->>Child: Hears the answer
```

Offline voice needs a phone with on-device speech recognition. Otherwise a parent can allow online voice.

## Try the app

1. Download [StudyBuddy-0.2.0.apk](StudyBuddy-0.2.0.apk) on a 64-bit Android phone.
2. Open the file. Android may ask you to allow installs from this source.
3. Open Study Buddy, add a name and class, and download the AI once. It is 1.1 GB, so use Wi-Fi and keep at least 2 GB free.
4. After that, AI answers work without internet.

This is an early test version, not a Play Store release. The AI can be wrong, so check answers with a book or a teacher.

## Credits

Qwen 2.5 by Alibaba Cloud · llama.cpp (MIT) · Baloo Thambi 2 font (OFL) · Thirukkural text from tk120404/thirukkural (Apache 2.0) · Map data from Natural Earth · Voiceover made with Kokoro (Apache 2.0)
