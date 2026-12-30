# NurseVault — Open Items

**Slimmed 2026-12-21:** the remaining "CZUR scanner Phase 4/5" sections were
removed — **CZUR is a different app**; those items and the 2026-11-02/05 CZUR
Open SDK research notes spilled over into this repo (the app-side
`Sources/iOS/Czur/` was already deleted 2026-11-05 — see the README dev note).
The full Phase 4/5 task lists and SDK reference live in this file's git history
(`git log -p --follow TODO.md`).

## v5.18.4 (build 132) — ITMS-91056 privacy-manifest fix (2026-12-30)

Build 131 was rejected twice by Apple's automated validation (ITMS-91056: invalid
privacy manifests — app root + watch app). Fixed: the three `PrivacyInfo.xcprivacy`
files moved to Apple's current required-reason schema (keys `NSPrivacyAccessedAPIType`
/ `NSPrivacyAccessedAPITypeReasons`; reasons `CA92.1` / `E174.1`; widget gains
UserDefaults `CA92.1`; malformed DOCTYPE normalized). Build bumped to 132.
Also in build 132: **watchOS floor 10.0 → 26.0** (all six pbxproj settings) —
Phase 1 of the interactive-widget workstream (`ControlWidget`/`AppIntentConfiguration`
need watchOS 26). Builds SUCCEEDED 0 warnings on all three platforms; gates
(Core/LLM/intents-check/unit/watch-UI/iOS-UI) recorded in CHANGES.md.
**Upload / attach / resubmit pending** — signing must run from Terminal
(`scripts/upload-to-asc.command`; the Studio process sees no signing identities).
The `INVALID_BINARY` version state was stale collateral from the Dec 27 re-staging;
ASC's "Update Review" cleared it, but resubmits were deterministically rejected
by the manifest validator until this fix.

## v5.18.4 (build 131) — encryption fix + submitted for review (2026-12-27)

Build 131 uploaded, attached to the 5.18.4 version, and **submitted —
WAITING_FOR_REVIEW** (submission `2e7a6dfc…`). Build 130's staging blockers
(wrong build 113 attached; encryption state unset) are closed via
`ITSAppUsesNonExemptEncryption = NO`. What's New stays empty by design:
5.18.4 is the first iOS App Store release and Apple rejects `whatsNew`
edits for first releases — the notes in `fastlane/metadata/en-us/release_notes.txt`
carry to the next version. No new open items — the watchOS 27 test01
automation gap below remains the only open item.

## v5.18.3 (build 129) — empty untitled shells pruned + bulk-removable (2026-12-24)

Empty-placeholder documents pruned on launch; “Remove Empty (N)” toolbar
button added; failed saves roll back. Core 326/326. (129 never uploaded;
re-shipped as 130/131.)

## v5.18.2 (build 128) — “Untitled” scan pile-up fixed + tour re-shows after updates (2026-12-24)

Titles guaranteed non-empty from filename stem / first line of text / date;
untitled rows repaired on load; Siri tour re-shows once per app version.
Core 325/325.

## v5.18.1 (build 127) — drug-card truncation fix (2026-12-23)

1,173 files / 1,376 Quick Reference Summary values re-mended against the
monograph body; parser caps raised to sentence-boundary cuts. Core 320/320.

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
