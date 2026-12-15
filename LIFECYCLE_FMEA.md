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

**Corrective action (landed):**
- `AssistantChatView` cancels `generationTask` in `.onDisappear`; the existing
  cancellation path marks any partial answer "Stopped — the answer above is
  partial." (B-7).
- Single-generation lock on `AssistantController`: the controller holds one
  `ownerTask` slot. `claimGeneration()` evicts and cancels the previous owner
  and returns it; the new owner then awaits the previous owner's actual exit
  (`previous.value`) before its first decode call, so two decode loops never
  share the reentrant context. `setActiveGeneration(_:)` registers the new
  task after creation, so the slot always names the latest claimant. Two
  *both-alive* surfaces (iPad split view) can no longer generate concurrently:
  the second takes the engine and the first is torn down.

### F-PR-3 — Conversation loss on pause → terminate → resume (RPN 32) — FIXED

Chat state (`items`, `lastPrompt`, `lastQuestion`) was `@State`-only; a
termination while backgrounded lost the transcript, and resume showed an
empty chat. Model state self-heals (singleton resets; `.task(id:)`
auto-reload reloads from disk).

**Corrective action (landed):**
- New `AssistantTranscriptStore` persists a per-scope transcript as JSON under
  `Application Support/AssistantTranscripts` (`library.json` for the
  library-wide surface, one defensively-sanitized file per drug folder).
  Atomic writes; failures are non-fatal — an uncached transcript on next
  launch is an acceptable degradation, mirroring `PdfBookTextStore`'s
  failure semantics.
- Snapshots are taken on send, on `.onDisappear` (while the State storage is
  still alive), on the generation's clean-finish path, and on a coarser
  cadence (~every 24 tokens) during a long generation.
- The view restores on appear (unkeyed `.task`). Transient state
  (`isThinking`/`phase`) is deliberately not persisted — a restored answer
  always renders as finished text. An item still being generated at the last
  save is stored without a completion marker (`inFlightID`), and the restore
  re-marks it as stopped, so a partial answer is never shown as finished.
- `RetrievedExcerpt` gets a public memberwise initializer so citations
  survive a restore.

**Residual risk / follow-up:** optionally unload the engine on `.background`
(audit F8 / the C3 note) to reduce jetsam likelihood in the first place —
still an open option, not landed.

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

- `swift build` + `swift test` (NurseVaultLLM) — 30/30 tests passing.
- `xcodebuild` generic builds — iOS (NurseVault), macOS (NurseVault),
  watchOS (NurseVault Watch, NurseVault Watch Widget): all succeeded.
  (Simulator builds fail on the vendored `llama.xcframework` lacking a
  simulator slice — pre-existing, unrelated to this change.)
- Device test script for F-PR-1: start a model download → force-quit the app
  mid-piece → reopen (or let the OS relaunch on completion) → confirm the
  finished piece lands in `Application Support/Models` and the resume panel
  names the completed piece(s).
- Device test script for F-PR-2: start generating → dismiss the Ask sheet →
  confirm CPU/GPU activity stops within ~1 s and a re-opened sheet starts
  clean. Open two surfaces (iPad split view) and generate from both: the
  second takes the engine, the first is torn down, and neither answer is
  corrupted.
- Device test script for F-PR-3: start generating → terminate the app
  mid-answer → relaunch → the question and the partial answer are restored,
  marked "Stopped — the answer above is partial." A finished transcript
  survives a background → terminate cycle unchanged.
