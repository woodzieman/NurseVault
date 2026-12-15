# App Pause/Resume — Failure Analysis & Corrective Actions (FMEA)

Date: 2026-12-13 · Version: 5.9.0 (build 112) · Author: lifecycle audit

## Scope & definitions

**Pause** = the app leaving the foreground: screen lock, app switch, suspension,
or termination (user swipe-up or jetsam — plausible with a ~3.3 GB model
resident). **Resume** = returning to the foreground, or a cold relaunch after
termination.

Surfaces walked: vault data (Core Data/CloudKit), AI assistant (LLM
generation), model downloader (background `URLSession`), watch app reference
cache, timers/debounce. Rating: RPN = Severity × Occurrence × Detectability
(each 1–10; higher = worse).

## Failure modes

### F-PR-1 — Background-download completion events lost after termination (RPN 90) — FIXED

`ModelDownloader` runs transfers in a background session with
`sessionSendsLaunchEvents = true` ("relaunch the app when a transfer
finishes"), but the app had **no** `UIApplicationDelegateAdaptor` and no
`handleEventsForBackgroundURLSession` implementation anywhere. When the app
was killed mid-download and the OS relaunched it to deliver a completed
1.65 GiB part, the events were never drained: `didFinishDownloadingTo` never
ran (the finished piece was not moved into `Application Support/Models`), the
system completion handler was never called, and the OS could suppress future
event delivery for the session.

**Corrective action (landed):**
- New `Sources/iOS/AppDelegate.swift` implements
  `application(_:handleEventsForBackgroundURLSession:completionHandler:)`
  and routes the identifier to the downloader. The file is wrapped in
  `#if os(iOS)` — the multiplatform `NurseVault` target also compiles
  `Sources/iOS/`, and UIKit is iOS-only (an unguarded import broke the
  macOS build until the guard landed).
- New `ModelDownloader.handleBackgroundSessionRelaunch(completionHandler:)`
  recreates a session with the same identifier; the existing delegate logic
  moves completed parts into place and persists resume data; on
  `urlSessionDidFinishEvents` the system completion handler is invoked and
  the drain session is invalidated.
- Recovery on next open is unchanged and already resilient:
  `resumableDownload()` verifies and skips completed pieces, and the D-18
  resume panel names them.

### F-PR-2 — Orphaned/concurrent LLM generation after surface teardown (RPN 84) — FIXED

`generationTask` was only ever cancelled by the Stop button. Dismissing the
Ask sheet (or navigating away from the assistant) mid-answer left the task
running on the **shared** `AssistantController` engine: it kept decoding an
answer nobody could see (battery/thermal), and — because
`LlamaEngine.runGeneration` awaits between tokens, making the actor
reentrant — a second generation started from another surface could interleave
`llama_memory_clear`/decode calls on the one shared context, corrupting both
answers (KV-cache trampling).

**Corrective action (landed):** `AssistantChatView` cancels `generationTask`
in `.onDisappear`; the existing cancellation path marks any partial answer
"Stopped — the answer above is partial." (B-7).

**Residual risk / follow-up:** two *both-alive* surfaces (iPad split view)
could still generate concurrently. Recommended next step: a
single-generation lock on `AssistantController` (new generation cancels the
previous one).

### F-PR-3 — Conversation loss on pause → terminate → resume (RPN 32) — DOCUMENTED

Chat state (`items`, `lastPrompt`, `lastQuestion`) is `@State`-only; a
termination while backgrounded loses the transcript, and resume shows an
empty chat. Model state self-heals (singleton resets; `.task(id:)`
auto-reload reloads from disk).

**Recommendation (follow-up, not landed):** persist a per-scope transcript
(JSON in Application Support) and restore on appear, marking the last
partial answer as stopped. Optionally unload the engine on `.background`
(audit F8 / the C3 note) to reduce jetsam likelihood in the first place.

### F-PR-4 — Vault staleness after a long pause (RPN 18) — MITIGATED, no action

`RootView` reloads via `reloadIfStale(maxAge: 60)` on `.active`; CloudKit
sync-import events bypass the staleness check by design. A pause longer than
60 s triggers a full reload on resume. Verified correct.

### F-PR-5 — Watch content cache eviction on background (RPN 16) — MITIGATED, no action

`WatchReferenceScreen` releases `contentData` when `scenePhase != .active`;
`text(for:)` lazily reloads the blob on the next entry open. Verified correct.

### F-PR-6 — Generation suspended mid-stream during app suspension (RPN 27) — ACCEPTED

iOS suspends the process; the generation task and llama.cpp state freeze and
resume cleanly on foreground (single owner, no corruption). If the app is
terminated instead of suspended, F-PR-3 applies.

## Verification

- `swift build` (NurseVaultLLM) — see commit for result.
- `xcodebuild` generic/iOS device build — see commit for result.
  (Simulator builds fail on the vendored `llama.xcframework` lacking a
  simulator slice — pre-existing, unrelated to this change.)
- Device test script for F-PR-1: start a model download → force-quit the app
  mid-piece → reopen (or let the OS relaunch on completion) → confirm the
  finished piece lands in `Application Support/Models` and the resume panel
  names the completed piece(s).
- Device test script for F-PR-2: start generating → dismiss the Ask sheet →
  confirm CPU/GPU activity stops within ~1 s and a re-opened sheet starts
  clean.
