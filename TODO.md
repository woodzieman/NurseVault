# NurseVault — Open Items

**Slimmed 2026-12-21:** the remaining "CZUR scanner Phase 4/5" sections were
removed — **CZUR is a different app**; those items and the 2026-11-02/05 CZUR
Open SDK research notes spilled over into this repo (the app-side
`Sources/iOS/Czur/` was already deleted 2026-11-05 — see the README dev note).
The full Phase 4/5 task lists and SDK reference live in this file's git history
(`git log -p --follow TODO.md`).

## v5.18.0 (build 126) — scan cleanup + vault-priority AI grounding (2026-12-23)

The AI assistant's library-wide retrieval now searches the user's vault
(scanned/imported documents — facility policy handbooks et al.) as a priority
source: `VaultGrounding` (NurseVaultLLM) chunks long documents per policy
clause and applies a post-gate `priorityBoost`, so facility data is cited
first without ever bypassing the relevance threshold. The scan feature's
accumulated dead weight is cleaned up: 11 one-shot data-pipeline scripts moved
to `scripts/applied/data-pipelines/` (documented), ~30 hidden intermediates
deleted from the repo root. 6 new LLM tests; gates green (Core 317/317,
LLM 36/36, three platform builds 0 warnings). No new open items — the
watchOS 27 test01 automation gap below remains the only open item.

## v5.17.1 (build 125) — fifth-pass audit round (2026-12-23)

iOS UI suite fixed (test06 order-dependency, runner fresh-erase) and joined
the standing gate; full five-suite chain verified green. Audit findings all
fixed or dispositioned (`CLEAN_CODE_AUDIT_PASS5.md`). The watchOS 27 test01
automation gap below remains the only open item.

## v5.17.0 (build 124) — Part B Phase 3 cutover complete (2026-12-23)

All 172 calculators are native; the WebView path and the 4.6 MB HTML data
are deleted; gates green (Core 317/317, LLM 30/30, intents-check 172 in
sync; iOS/watch/macOS builds SUCCEEDED, 0 warnings; app unit tests 35/35
on iPhone 18 Pro; watch UI suite 6 passed + the documented test01 skip).
No new open items —
the two documented platform/tooling gaps from v5.16.1 below remain the
only open entries (test03's scan was additionally hardened this batch).

## v5.16.1 (build 123) — batch complete (2026-12-22)

The fourth-pass-audit fix batch is code-complete, gate-verified, and
committed: iOS/watch/macOS builds SUCCEEDED with 0 warnings, Core 169/169,
LLM 30/30, watch suite 3 passed + 1 documented skip.

**Two documented platform/tooling gaps remain (neither is an app defect):**

- [ ] **watchOS 27 simulator automation gap** — XCUI taps on *pushed-screen*
      list rows do not activate value-based `NavigationLinks` (element
      hittable, frame correct, screenshot-verified list; home-screen row taps
      always activate). Four verified iterations documented in
      `CLEAN_CODE_AUDIT_PASS4.md` → "Post-audit fixes". test01 `XCTSkip`s on
      exactly this condition and fails loudly on real regressions (no
      candidate / never hittable); entry open/dismiss is verified out-of-band.
      Revisit if Xcode/watchOS changes the automation bridge.
- [x] **test03 scan flake — closed 2026-12-23.** The scan was hardened
      (second pass from the top after a swipe-down reset) and has passed
      every run since, including two fresh-erase runs on 2026-12-23 (the
      fifth-pass audit gate). The "if it recurs" condition never fired.

Workstream detail + audit status: `SIRI_INTEGRATION_TODO.md`.
