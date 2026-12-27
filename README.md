# Nurse Vault

A private, offline-capable reference vault for nursing practice — available on **iPhone, iPad, Mac, and Apple Watch**, with everything you store synced securely across all of your devices via **iCloud (CloudKit private database)**.

No third-party servers, no accounts, no subscriptions. Your data is only ever accessible by your own Apple ID.

> 🌐 **Landing page & privacy policy:**
> [woodzieman.github.io/NurseVault](https://woodzieman.github.io/NurseVault)
> · [Privacy Policy](https://woodzieman.github.io/NurseVault/privacy.html)

---

## Quick Start (for visitors)

1. **View the app's landing page** at [woodzieman.github.io/NurseVault](https://woodzieman.github.io/NurseVault).
2. **Read the privacy policy** — it states: *we collect zero data.*
3. **Install from the App Store** (search "Nurse Vault") or build from source (see below).

---

## Main Menu Sections

The sidebar ships with fixed read-only reference entries (plus your own user sections) and a **+** button to add unlimited more:

| Entry | Icon | Typical use |
|---|---|---|
| All Documents | books.vertical | Everything in your vault |
| Drug Reference | cross.case | 2,495 Merck Manual drug monographs, name/brand/content search |
| Clinical Calculators | calculator.fill | 172 medical calculators with tube-color-coded lab reference and saved results |
| Merck Manual | book | 2,834 medical topics by specialty |
| DSM-5-TR | book.fill | 54 disorders with full diagnostic criteria, searchable |
| Labs | testtube.2 | Normal lab values (~70 tests in 15 categories, each described), standardized panels, therapeutic drug monitoring |
| Books | book.closed | Bundled PDF reference books with page-aware search and an AI-groundable text layer (scaffolded — the entry appears automatically when `Books/` data ships) |
| AI Assistant | brain.head.profile | On-device grounded Q&A (MedGemma 2) over your vault documents (priority) and the bundled references — drug monographs, Merck topics, DSM-5-TR, lab ranges; the model downloads once (~3.3 GB, SHA-256 verified) |

User sections can be renamed, reordered (drag), or deleted at any time. All reference entries are bundled with the app — read-only, offline-capable, never synced to iCloud.

---

## Changes (v5.18.4, build 131)

- **Fixed:** submission blockers found when staging build 130 — the version had build 113 attached instead of 130, and build 130's encryption state was unset. `ITSAppUsesNonExemptEncryption = NO` is now set in the app target (the app uses only SHA hashing and system TLS — exempt cryptography), and build 131 was uploaded, attached, and submitted. This is the app's first iOS App Store release, so Apple rejects a What's New field; the release notes in `fastlane/metadata/en-us/release_notes.txt` are held for the next version.

## Changes (v5.18.3)

- **Fixed:** empty “Untitled” shells (no file, text, or date) are pruned automatically on launch, and a “Remove Empty” toolbar button clears any that remain; single/batch deletes now roll back on a failed save instead of resurrecting on reload.

## Changes (v5.18.2)

- **Fixed:** imported documents no longer collapse into dozens of identical “Untitled” rows — titles now come from the filename (or the first line of the scan), and existing untitled rows are retitled automatically on launch.
- **Changed:** the Siri & Shortcuts walkthrough reappears once after each update, then stays hidden on repeat launches within the same version.

## Changes (v5.18.1)

- **Fixed:** drug-card Quick Reference Summary values that were clipped mid-sentence (behind a trailing “…” on Davis-sourced cards) are restored in full — 1,173 files / 1,376 values re-mended against the monograph body, with parser caps raised so values cut only at sentence boundaries.

## Changes (v5.18.0)

- **Added:** the AI assistant now grounds answers **first** in your own vault documents — scanned/imported facility policy handbooks, notes, and photos become priority reference sections (long handbooks are chunked per policy clause), cited alongside the bundled references; a relevance-boost applied after the ranking gate means facility data wins ties without ever slipping in irrelevant matches.
- **Fixed:** the scan/import feature's accumulated dead weight is gone — 11 one-shot data-pipeline scripts moved to `scripts/applied/data-pipelines/` (documented), ~30 hidden intermediate files deleted from the repo root, and the shared vault-views file verified live (its watch image viewer is same-file referenced).

## Changes (v5.17.1)

- **Fixed:** fifth-pass audit — the iOS UI suite ran for the first time and its two test-infrastructure defects were fixed (order-dependent Siri-tour test → DEBUG-only `-debugResetTour` argument; the runner now erases the simulator before each run); it passes end-to-end.
- **Changed:** the standing gate (`make all` / `run_all_tests.sh` / `fastlane test`) now includes the iOS UI suite — all five suites in one command.
- **Added:** `scripts/native_calc` pipeline README (how to restore the removed `.htm` inputs); stale pre-cutover comments and the watch footer corrected.

## Changes (v5.17.0)

- **Changed:** all 172 clinical calculators are now native Swift — the last 123 were ported with hand-computed/oracle-diffed tests, Siri intents regenerated for the full catalog, and the HTML WebView path plus its 4.6 MB of bundled `.htm` files deleted; the manifest survives only for "Merck Manual source" provenance links, enforced by an integrity test that every row maps to a native spec.
- **Fixed:** watch Refresh row shows an in-flight spinner; the watch UI suite's test03 row scan hardened against the documented lazy-rendering flake.
- **Added:** root `Makefile` build/test gates; `fastlane test` lane (Core + LLM + app unit + watch UI) that runs without the App Store Connect key.

## Changes (v5.16.1)

- **Added:** debounced vault search (300 ms) and a pre-sorted watch reference search; `scripts/run_all_tests.sh` running the Core + LLM package gates; single-test filter and `WATCH_SKIP_ERASE` for the watch-suite runner; a `UI_SIM_UDID` override for the iOS-suite runner.
- **Fixed:** watch UI suite — test03 passes every run and test01 gained button/link/cell candidates and hierarchy + screenshot attachments on failure; the watch runner now shuts the simulator down before erasing (a booted device made `simctl erase` fail with error 405); camera OCR cancels stale passes on dismiss/retake with a generation-guarded busy flag; the Merck watch index was regenerated so the two same-titled "Acute Liver Failure" articles are disambiguated by section; every fourth-pass audit finding is fixed or dispositioned.

## Changes (v5.16.0)

- **Added:** `PrivacyInfo.xcprivacy` privacy manifests for the app, watch, and widget (llama.framework ships one in every slice); Part B calculator batch 3 — 13 more native calculators (36 → 49); a watch UI-test target covering the home rows, search surface, and the drug-reference browse → detail → dismiss loop.
- **Fixed:** third-pass audit items — macOS compile guards in `SiriTourView`, `#if DEBUG` guards on watch router logging, watch-test scroll stepping, and `.asc` release archives removed from the repo index.

## Changes (v5.15.0)

- **Added:** guided 10-step Siri tour on first launch (replayable from Settings); watch section intents for voice/Shortcuts jumps.
- **Changed:** the AI Assistant tab owns its own `NavigationStack` (back button in compact layout); conversation context widened to a budget-based window; all default/system prompts removed — the tuned model receives excerpts + question only.
- **Fixed:** the Drug Reference alphabet index bar actually scrolls; Code Blue seeding dedupes against the store, stopping the +14 duplicate docs per launch.

## Changes (v5.14.0)

- **Added:** Siri deep integration — scoped universal search (`SearchScope`), typed voice calculations for all 36 native calculators (generated `Calc*Intent`s via `scripts/generate_calc_intents.py`), watch companion intents with a watch-local route bus, and the "I Need Help" emergency-guidance tab with a deterministic scene-assessment rule tree. A hosted `NurseVaultTests` unit-test target now pins the intent shells directly (16 tests).
- **Changed:** Calculator-intent dialogs are navigational only — computed values render solely in the in-app detail view under the verify-per-protocol line, never spoken by Siri. `WatchRouter` moved into `NurseVaultCore` so watch intent routing is unit-tested like `AppRouter`'s.
- **Fixed:** Siri hardening — `AppRouter` side channels clear symmetrically (no stale assistant question or calculator across routes); calculator donations keyed by spec id (remapped specs donated silently never before); native-only ShockIndex now opens its detail view from Siri instead of dead-ending at the list root; generated calc intents donate on success and open the form on invalid input.

## Changes (v5.13.2)

- **Fixed:** test01 relaunch flakiness root-caused — the note now sorts first alphabetically ("Aaa"), so its row is always rendered by XCUI's lazy list; relaunch persistence is proven out-of-band (row present in the app's SQLite store after relaunch). The duplicate Code Blue content accumulation finding was tracked in `SIRI_INTEGRATION_TODO.md`.

## Changes (v5.13.1)

- **Added:** Drug Reference alphabet index — the drug browser is grouped into A–Z letter sections with a Contacts-style index bar on the right edge; tap or drag to jump to a letter (only letters present in the current results are tappable).
- **Added:** Nursing Implications surfaced at the top of every drug card — when a monograph has nursing guidance it now appears in a highlighted card above the Quick Reference Summary (full text, not a snippet), covering 2,458 of 2,495 cards. Davis-monograph detection was broadened so all 325 Davis scans parse their nursing/classification sections (was 248).
- **Fixed:** Fourth-pass audit drug-card curation — 16 OCR-garbage `DrugInfo` folders removed or renamed: 14 deleted (10 corrupt duplicates with healthy twins, 4 unrecoverable sentence fragments whose drugs exist on clean cards) and 2 renamed to their real identities (`Magnesium Chloride`, `Estradiol-Levonorgestrel Ring`, with corrected `names.txt`). The library stands at **2,495 cards**; the watch drug reference was rebuilt to match (2,495 entries, round-trip verified, cross-checked 1:1 against `DrugInfo/`). Gates green: Core 87/87, LLM 30/30, device build 0 errors / 0 warnings.
- **Fixed:** Merck Manual / DSM-5-TR article viewing — large topics no longer hang or render blank: both detail views now split the article into paragraphs and render them lazily (a DSM-5-TR topic can run to 725 KB / ~24k lines), and a topic that fails to load shows an "Unable to Load" state instead of a blank screen.

## Changes (v5.13.0)

- **Added:** Siri / App Intents integration — open drug cards, references, and calculators by voice; Siri Suggestions donations; native-first calculator routing (36 specs render natively); manifest deduped to 172 rows with integrity tests.

## Changes (v5.12.0)

- **Added:** Davis's Drug Guide for Nurses, 16th ed., hybrid import — 165 Davis-sourced cards refreshed, 11 new cards, 360 newer Merck cards kept untouched; a Magnesium Sulfate card was added.
- **Fixed:** Drug-library curation — 35 pronunciation-respelling duplicate monographs removed (each drug keeps one full healthy card), OCR name artifacts corrected, and the orphaned `DrugInfoIV` dataset deleted. The library stands at 2,509 cards, and the watch drug reference was rebuilt to match (round-trip verified, cross-checked 1:1 against `DrugInfo/`).
- **Changed:** `DrugInfoParser` moved into NurseVaultCore with unit tests; Davis Pharmacokinetics/Interactions/Evaluation sections now parse as their own sections.
- **Changed:** Clinical Calculators rewritten as native Swift — 36 specs (was 15) transcribed from the Merck sources (CHADS2-VASc, Apgar, Glasgow, BISAP, PERC, Centor/McIsaac, Wells DVT/PE, qSOFA, cell counts, gradients, and more). iPhone routes native-first with the HTML WebView only for unported calculators; watch and iPhone share one catalog and detail view.
- **Fixed:** LLM template application freed its C strings correctly (`free`, not `unlink`); calculator WebView blocks non-file navigation; in-flight drug parse deduplication; second-pass audit findings (download-URL handling, VoiceOver labels on decorative icons, path-safe build scripts).
- **Added:** `PrivacyInfo.xcprivacy` for app/watch/widget; llama.cpp xcframework is now a checksummed remote SwiftPM binary target.

## Changes (v5.11.0)

- **Added:** "Thinking" and "Use app data" pill toggles in the assistant's control strip (always visible above the transcript). Thinking shares its key with Settings → AI Assistant; "Use app data" (on by default) can be turned off to answer purely from the model's general knowledge — no retrieval, no citations, every answer badged ungrounded — via a dedicated `GroundingPromptBuilder.buildGeneralKnowledge` prompt. Mirrored by a "Use bundled references" row in Settings.
- **Changed:** the AI Assistant tab hides the sidebar's universal search field; the chat's own text field is the only input on that surface (a lingering query is cleared on tab switch, so the chat can never strand behind invisible results).
- **Changed:** the chat keyboard can be minimized — drag the transcript down (interactive scroll-dismiss) or tap anywhere in it; in-transcript buttons (sources, Continue, follow-ups) keep their taps.
- **Changed:** the disclaimer below the input drops once the first message exists (the setup panel still shows it before first use), and the control strip no longer collapses on empty chats.

## Changes (v5.10.1)

- **Fixed:** Drug library data curation — removed 10 corrupted duplicate monographs whose folder names were mid-sentence OCR fragments ("Als", "Bances", "Breath", "Cles", "Spertuzumab") or pronunciation respellings ("Nor-Ep-I-Nef-Rin", "Par-Ox-E-Teen" and siblings); each drug keeps its full healthy monograph.
- **Fixed:** The furosemide card is now "Furosemide and Lasix" — specimen-kit artifacts and unverifiable brand entries dropped from its brand list.
- **Changed:** Apple Watch drug reference rebuilt: 2,546 entries (was 2,556), round-trip verified; Abraxane/Pantoloc brand queries preserved on their paclitaxel/pantoprazole cards.

## Changes (v5.10.0)

- **Added:** Assistant design system — semantic typography scale, match-strength/alert/message-role color tokens, canonical collection-tube color mapping, and reusable badge/chip components shared across the assistant surfaces.
- **Added:** Confidence tier badge (strong/related/weak) under every grounded answer, derived from the top retrieval score.
- **Added:** Tappable citations — a source row opens the full, untruncated cited text (drug monograph section, Merck/DSM topic, or book page range).
- **Added:** One-tap follow-up suggestions under the latest answer, built from the cited documents.
- **Added:** Per-scope transcript persistence and a single-generation lock; the Stop button cancels mid-generation and keeps the partial answer.
- **Changed:** Multi-turn context is on by default — the assistant sees the 3 most recent messages (each truncated to 800 characters), so follow-ups like "and its side effects?" work; the Settings toggle remains as the off-switch.
- **Fixed:** Background-session event drain and deterministic generation teardown (lifecycle FMEA).

## Changes (v5.9.0)

- **Added:** Code Blue pediatric & neonatal content (2025 AHA/AAP guidelines): NRP neonatal resuscitation, pediatric respiratory distress, pediatric bradycardia, pediatric tachycardia, pediatric seizure/status epilepticus, pediatric shock & fluid resuscitation, and a pediatric/neonatal quick-reference card — 14 built-in algorithms total.
- **Changed:** Code Blue tab groups pediatric entries alongside their adult counterparts; all built-in algorithms now seed into the vault's Code Blue section.

## Changes (v5.8.1)

- **Added:** AI Assistant tab — on-device Q&A (MedGemma 2, ~3.3 GB, downloaded once from the app's GitHub Releases and SHA-256 verified) grounded in the bundled references: drug monographs, Merck Manual topics, DSM-5-TR entries, and lab reference ranges. Grounding-first: answers cite labeled `[S#]` excerpts and fall back to clearly-labeled general knowledge when the library has nothing relevant.
- **Added:** Model downloads survive interruptions — background session with resume, live speed/ETA, and disk-peak-safe assembly.
- **Added:** "Show reasoning steps" toggle (Settings → AI Assistant).
- **Fixed:** First-launch agreement gate never flipping to the app (`@State` → `@StateObject` on the ObservableObject).
- **Fixed:** LLM download stalling on device (background `URLSession` + delegate progress).
- **Reference data:** 2,556 drug monographs (173 added in 5.8.0); watch drug reference rebuilt in sync.

<details>
<summary>Earlier (v5.4.6)</summary>

- **Added:** Clinical Calculators section (174 medical calculators with offline HTML views)
- **Added:** Collection tube color indicators on all lab values (Gold, Lavender, Blue, Gray, Red, Green)
- **Added:** Code Blue resuscitation algorithms (ACLS + PALS)
- **Fixed:** Clinical Calculators manifest loading path
- **Fixed:** Sidebar visibility for Clinical Calculators and Code Blue sections

</details>

---

## What You Can Store

- **Files** — PDFs (in-app viewer), images (pinch-to-zoom viewer), text/RTF, and any other file up to **48 MB** each. Import via **Add → Import Files…**, **Add → Import Photos…**, or drag & drop (Mac/iPad).
- **Folders** — Drag a folder onto a list to import it as a vault folder: files become documents, subfolders are mirrored as nested vault folders. Oversized/unreadable files are skipped and reported.
- **Bundled drug reference** — Complete Merck Manual Professional drug dataset (2,495 drugs, ~350 MB in `DrugInfo/`). Lives in the app bundle, not the vault: always present, offline-capable, never synced to iCloud. Search by name, brand name (instant), or full content (few-second scan with snippets).
- **Notes** — Pure text references (**Add → New Note**).
- **Camera** — Capture from camera and store as a syncing image (iPhone/iPad).
- **Search** — Find documents by title, file name, notes, or file content (PDFs/text). Available in main app toolbar and watch search pages.

---

## How Sync Works

- Documents live in a Core Data store on each device, mirrored to your **private** CloudKit database (`iCloud.<your bundle ID>`).
- The private database is only readable/writable by your Apple ID — no one else can see or touch it.
- Everything works **offline**: changes save locally and sync automatically when connected.
- Remote edits appear on other devices when the app next connects (or immediately while open).

---

## First-Time Setup (one-time)

1. Open `NurseVault.xcodeproj` in Xcode (16+ required; 27 tested).
2. Pick a **team** — your Apple ID (personal team is fine for personal use).
3. Targets: **NurseVault** (iPhone/iPad/Mac), **NurseVault Watch**, and **NurseVault Watch Widget**.
4. Both apps have iCloud capability with container `iCloud.com.josephwoods.nursevault` preconfigured.
5. The watch app + widget share App Group `group.com.josephwoods.nursevault`.

---

## Signing & Provisioning requirements (what the build needs)

- **App Groups:** the shared suite is `group.com.josephwoods.nursevault`. The watch app and widget entitlement files (`Sources/Watch/WatchEntitlements.entitlements`, `Sources/Widget/WatchWidget.entitlements`) already declare it; the iOS target (`Sources/iOS/NurseVault.entitlements`) must declare it too, and **the provisioning profile must include the App Groups capability**.
- **CloudKit container:** `iCloud.com.josephwoods.nursevault` (both apps).
- **Increased memory limit:** `com.apple.developer.kernel.increased-memory-limit` is required for the on-device LLM (8 GB devices). The store profile `nv-store-580` carries it; the development profile was regenerated Dec 8 2026 and also carries it.
- **If the iOS provisioning profile lacks any of these capabilities**, the Release archive fails with: `Provisioning profile "…" doesn't include the … entitlement.`
- **Store profile regeneration:** the App Store distribution profile (`nv-store-580`, expires 2027-09-29) is maintained manually via `sigh` + ASC API key. Headless automatic signing cannot regenerate profiles (no Apple ID account visible outside the Xcode GUI). To regenerate:
  ```bash
  # Use the /tmp/sighfix pattern (temp Fastfile with sigh lane, API key auth)
  cd /tmp/sighfix && export HOME=/Users/josephwoods SPACESHIP_CONNECT_API_IN_HOUSE=false
  fastlane regen  # sigh lane: development:false, adhoc:false, force:true
  # Installs to ~/Library/Developer/Xcode/UserData/Provisioning Profiles/
  #         and ~/Library/MobileDevice/Provisioning Profiles/
  ```
- **Development vs store profiles:** Xcode cable installs use the development profile (`iOS Team Provisioning Profile: com.josephwoods.nursevault`, 1 provisioned device). TestFlight builds use the store profile (`nv-store-580`, no device limit). A second test device must be registered in the developer portal before a direct Xcode install.
- **Release:** bump version + build via `asc xcode version edit`, archive (`--configuration Release`), export, publish (`asc publish appstore`). Or use `fastlane upload` (builds + uploads, skips metadata).

## Building & Running

> **One-time prerequisite after cloning:** run `scripts/fetch_llama_artifact.sh`
> to assemble the on-device LLM xcframework. It combines the official,
> checksum-verified device + macOS slices from the pinned llama.cpp release
> with a locally built iOS-Simulator slice (upstream ships none — the builds
> and UI tests below need one). Requires `cmake` (`brew install cmake`) and
> Xcode; idempotent, ~1 min when the build cache is warm.

```bash
# Build for iOS simulator
xcodebuild -project NurseVault.xcodeproj -scheme "NurseVault" \
  -destination "generic/platform=iOS Simulator" build

# Build for macOS
xcodebuild -project NurseVault.xcodeproj -scheme "NurseVault" \
  -destination "platform=macOS,arch=x86_64" build

# Build watch app
xcodebuild -project NurseVault.xcodeproj -scheme "NurseVault Watch" \
  -destination "generic/platform=watchOS Simulator" build
```

---

## App Store Publishing (using `asc` CLI)

**App ID:** 6816576078 | **Bundle ID:** com.josephwoods.nursevault

### Version Bumping Strategy
- Bug fixes: bump patch version (e.g., 4.3 → 4.4) and increment build number
- New features: bump minor version (e.g., 4.4 → 5.0)
- Major changes: bump major version (e.g., 5.0 → 6.0)

```bash
# Check current version
asc xcode version view --project "NurseVault.xcodeproj" --target "NurseVault" --configuration "Release"

# Bump version and build number
asc xcode version edit --version "4.4" --build-number "68" \
  --project "NurseVault.xcodeproj" --target "NurseVault" --configuration "Release"
```

### Build and Upload Workflow
```bash
# Archive for iOS
asc xcode archive --project "NurseVault.xcodeproj" --scheme "NurseVault" \
  --configuration Release --clean \
  --archive-path ".asc/artifacts/NurseVault-4.4.xcarchive" --overwrite \
  --xcodebuild-flag=-destination --xcodebuild-flag="generic/platform=iOS"

# Export IPA
asc xcode export --archive-path ".asc/artifacts/NurseVault-4.4.xcarchive" \
  --ipa-path ".asc/artifacts/NurseVault-4.4.ipa" --overwrite

# Upload to App Store Connect (waits for processing)
asc publish appstore --app 6816576078 --ipa ".asc/artifacts/NurseVault-4.4.ipa" \
  --version 4.4 --wait
```

### Checking Upload Status
```bash
# List recent builds on App Store Connect
asc builds list --app 6816576078 --platform IOS --output table

# View app info
asc apps view --id 6816576078 --output json
```

### Known Issues & Notes
- The `asc publish appstore` command may report an error about "cannot create a new version" even after successful upload. Check the builds list to confirm the build was uploaded.
- Build processing on App Store Connect typically takes 5–15 minutes before the build appears in the builds list.
- Use `.asc/artifacts/` as the standard location for archives and IPAs.
- **ASC metadata bug:** `fastlane upload_metadata` (deliver) fails with "already exists. Try updating" because it tries to *create* the existing en-US localization. Workaround: direct spaceship `loc.update(attributes:)` with keys `description`, `whatsNew`, `promotionalText`, `keywords`, `marketingUrl`, `supportUrl` (NOT `release_notes`, `subtitle`, `privacy_url`, or `whatToTest` — those are not attributes of `appStoreVersionLocalizations`). The `locale` key must be **excluded** from UPDATE operations. Keywords are capped at 100 characters.
- **`whatsNew` lock:** the whatsNew field cannot be edited while a build is still processing. Retry after ASC shows the build as "Ready to Submit" or "Pending Apple Review".
- **HOME quirk:** tooling shells may resolve `HOME` to the project dir; all build/signing scripts must `export HOME=/Users/josephwoods` before running xcodebuild/fastlane/sigh.

---

## Watch Reference System

The Apple Watch companion includes two bundled reference datasets: **Drug Reference** (filtered high-priority drugs) and **Merck Manual** (full medical topics). These are separate from the iPhone's DrugInfo/ folder — the watch bundles its own optimized copies.

### Architecture

```
Sources/Watch/Resources/WatchReference/
├── drugs.index      # Plain-text index: title|preview|startByte|endByte|extra
├── drugs.content    # Brotli-compressed content blob (per-entry)
├── merck.index      # Same format for Merck topics
└── merck.content    # Brotli-compressed content blob
```

**Design principles:**
- **Index in RAM, content on disk**: The small index (~80-450 KB) loads entirely into memory for instant search/browse. Content is read per-entry only when the user taps a topic.
- **Per-entry compression**: Each entry is individually brotli-compressed with an 8-byte uncompressed size prefix, enabling random access without decompressing the entire file.
- **Plain-text index**: No runtime inflate needed for the index — loading can never depend on the compression path.

### Build Process

**Full drug reference (iPhone):** All 2,495 drugs from `DrugInfo/` are bundled directly into the iOS app. No build script needed.

**Watch drug reference:** All `DrugInfo/` drugs are bundled into the watch app
as a brotli-compressed per-entry content blob plus a small plain-text index
(`Sources/Watch/Resources/WatchReference/`). Rebuild after any `DrugInfo/`
change:

```bash
python3 scripts/build_watch_reference.py drugs   # or: merck | dsm | all
```

The script verifies brotli round-trip decompression of sampled entries.
**Always diff the output before committing** — the index line count must
match the `DrugInfo/` folder count. (The older filtered/truncated builders,
`build_watch_drugs.py` and `build_watch_drugs_truncated.py`, are deprecated
and kept for reference only.)

**Full reference build (all datasets):**
```bash
# Requires brotli Python package. System python3 may not have it;
# use a venv or install with --break-system-packages:
python3 -m venv /tmp/wrenv && /tmp/wrenv/bin/pip install brotli
/tmp/wrenv/bin/python scripts/build_watch_reference.py all    # or: drugs | merck | dsm
```
The script writes to `Sources/Watch/Resources/WatchReference/` and verifies round-trip decompression of sampled entries. **Always diff the output before committing** — the index line count must match the `DrugInfo/` folder count.

### Watch Reference Troubleshooting History

The watch drug/Merck reference went through several iterations to resolve a blank-detail-view issue where tapping an entry showed only the title and specialty/brand names with no body content.

#### Iteration 1: Full Drug Dataset on Watch (Builds ≤47)
- **Approach:** Bundled all drugs (~35 MB content file) to the watch
- **Result:** ❌ Failed — watch OOMed or became unresponsive after sync floods; too much data for watch memory constraints

#### Iteration 2: Filtered Drug Dataset (Build 48)
- **Approach:** Created `scripts/build_watch_drugs.py` to select ~600 high-priority drugs by therapeutic category keyword matching. Reduced content file from 35 MB → 13 MB, index from 293 KB → 79 KB.
- **Result:** ⚠️ Partial — list view worked (index loaded fine), but detail view showed only title + brand names with no body text. No error message displayed.

#### Iteration 3: Content Truncation (Build 50)
- **Approach:** Added 8 KB display cap in `WatchReferenceDetailView` to prevent rendering ~350 KB of text on the watch screen. Added diagnostic NSLog statements.
- **Result:** ❌ Failed — issue persisted for both drugs and Merck topics. Confirmed the problem was not text length but content loading itself.

#### Iteration 4: In-Memory Content Buffer (Build 51) ✅
- **Approach:** Replaced `FileHandle` seek/read with `Data(contentsOf:)` to load the entire content file into memory once (~8-13 MB, well within watch RAM), then slice entries from that buffer. Added extensive logging at every step: URL resolution, file load, byte range validation, brotli decompression, character count.
- **Rationale:** `FileHandle` seek/read on large bundled resources appears to fail silently on watchOS. Loading the full file into memory is simpler and more reliable; 13 MB fits comfortably in watch RAM (512 MB–1 GB).
- **Result:** ✅ Fixed — detail views now display content correctly for both Drug Reference and Merck Manual topics.

#### Iteration 5: Full Drug Coverage via Truncated Content (Build 52)
- **Approach:** Keep all 2,383 drugs on watch by truncating each `drug-information.txt` to the first 8 KB — enough for Nursing Quick-Reference Summary, Drug Class, Routes, Dosing, Side Effects, and Key Nursing Considerations. Build script `scripts/build_watch_drugs_truncated.py` replaces the filtered full-content build.
- **Result:** ❌ Failed — watch detail view still blank. The 8 KB byte truncation cut multi-byte UTF-8 characters in the middle of the file, producing invalid UTF-8 that `String(data:encoding:)` rejected.
- **Fix (Iteration 6, Build 54):** `truncate_utf8()` decodes/re-encodes through Python to guarantee a valid UTF-8 boundary, and `WatchReference.text(for:)` now memory-maps the content file (`.alwaysMapped`) instead of loading it all into RAM. Content is still ~4.78 MB; page-backed access avoids the flat RAM cost that was likely OOMing the watch after the user opened drug and Merck references in sequence.

**Key lessons learned:**
1. WatchOS has strict memory constraints — never bundle the full iPhone dataset to the watch
2. `FileHandle` seek/read on large bundled resources is unreliable on watchOS; prefer loading into memory
3. Always add diagnostic logging when debugging silent failures on embedded devices
4. The absence of an error message in a UI often indicates the async task never completed or failed before reaching the error-handling code path
5. Resource bundle resolution is complex — try multiple strategies and log which one succeeds
6. Memory mapping (`.alwaysMapped`) fails silently on watchOS; prefer loading entire file into memory
7. Always provide user-facing error messages, not just blank screens

#### Iteration 7: Comprehensive Fix with Error Handling (Build TBD)
- **Approach:** Multiple fixes based on audit findings and historical analysis:
  1. Reverted to Iteration 4 solution as primary strategy: load entire content file into memory (~8-13 MB fits in watch RAM)
  2. Added `loadError` property to WatchReference for UI error display
  3. Enhanced resource URL resolution with 7 strategies and comprehensive debug logging
  4. Added user-facing error messages in both list view and detail view
  5. Implemented retry mechanism when loading fails
  6. Added diagnostic code to list all available resources at runtime (DEBUG only)
- **Rationale:** Iteration 4 worked reliably; memory mapping is unreliable on watchOS; users need feedback when things fail
- **Result:** ⬜ Pending testing — requires device verification
- **Files modified:**
  - `Sources/Watch/WatchReferenceStore.swift` - Enhanced resourceURL(), added loadError property, simplified content loading
  - `Sources/Watch/WatchDrugReference.swift` - Added error display in list view and detail view with retry buttons
  - `Packages/NurseVaultCore/package.swift` - No changes (resources not in SPM package)
- **Remaining issues to investigate:**
  - Resource files may not be properly bundled by Xcode despite filesystem synchronization
  - Need to verify resources are included in watch app bundle at build time
  - May need to add explicit resource references to Xcode project or move to SPM package

### Iteration 8: Code Audit Fixes (Build TBD)
- **Approach:** Comprehensive code audit and fixes based on CODE_AUDIT.md findings:
  1. Fixed `if let self` error in Library.swift - changed to weak reference pattern
  2. Fixed unused save() return value warnings throughout codebase
  3. Made AppLimits enum public for cross-target access
  4. Enhanced watch reference error handling and user feedback
  5. Added comprehensive debug logging for resource resolution
- **Result:** ⬜ Pending testing - builds successfully with only minor warnings remaining
- **Files modified:**
  - `Packages/NurseVaultCore/Sources/NurseVaultCore/Library.swift` - Fixed weak reference pattern, added _ = save() handling
  - `Packages/NurseVaultCore/Sources/NurseVaultCore/Configuration/AppLimits.swift` - Made enum and properties public
  - `Sources/iOS/RootView.swift` - Added _ = save() for unused return value
  - `Sources/Watch/WatchReferenceStore.swift` - Enhanced resource URL resolution with debug logging
  - `Sources/Watch/WatchDrugReference.swift` - Added error display in list and detail views
- **Build status:** Both NurseVault and NurseVault Watch targets build successfully
- **Next steps for testing:**
  1. Build and run on actual Apple Watch device (not simulator)
  2. Test Drug Reference - verify all drugs load correctly
  3. Test Merck Manual - verify topics load correctly
  4. Check console logs for resource resolution diagnostics
  5. If still failing, investigate Xcode project resource bundling configuration

### Investigation Results (Post-Audit)

**Issue 1: Resource Bundling**
- ✅ RESOLVED: Resources ARE bundled correctly in the watch app bundle at root level
- Files found: drugs.index (295 KB), drugs.content (5 MB), merck.index (463 KB), merck.content (9.2 MB)
- Filesystem synchronization is working as expected

**Issue 2: Force-unwrap on Bundle.main.url**
- ❌ NOT FOUND: No force unwraps with Bundle.main.url found in codebase
- Audit finding was incorrect - no action needed

**Issue 3: Integer precision loss in compression_compat.c**
- ⚠️ LOW PRIORITY: Line 20 casts int to size_t, but won't cause issues with typical data sizes
- Not critical for current functionality

**Issue 4: Only first two drugs visible**
- 🔍 ROOT CAUSE IDENTIFIED:
  - Index file has 2,383 entries (correct)
  - List view uses pagination starting at 25 items
  - Potential issue with @Observable state not propagating through value parameters
  - Retry mechanism was blocked by guard condition preventing reload when isMissing=true
- ✅ FIXES APPLIED:
  - Removed guard that prevented retrying after failure
  - Added comprehensive debug logging for index parsing and resource resolution
  - Enhanced error handling in loadIfNeeded() to allow reloading

**Issue 5: @Observable state propagation**
- ⚠️ POTENTIAL ISSUE: WatchReference passed by value may not trigger UI updates
- Investigation ongoing - requires testing on actual device

---

## Drug Card Format & How to Add Drugs (keep this in mind for future data updates)

The Drug Reference card is one of the app's core surfaces. When new drug
information arrives (another book, a manual refresh, a one-off update),
format it the way this section describes and the card will render exactly
like the existing ones.

### 1. What the card looks like (the layout)

```
┌──────────────────────────────────────────────┐
│ ‹  Abiraterone                        [share]│
│ ┌──────────────────────────────────────────┐ │
│ │ Quick Reference Summary                  │ │
│ │ Class:         antineoplastics;          │ │
│ │              enzyme inhibitors           │ │
│ │ Routes:        PO (Adults): 1000 mg once │ │
│ │              daily; …                    │ │
│ │ Side Effects:  Sean arrhythmia, edema, … │ │
│ │ Overdose:      …                         │ │
│ │ Nursing:       Monitor BP and assess …   │ │
│ └──────────────────────────────────────────┘ │
│ Classification                              >│
│ Indications                                 >│
│ Action                                      >│
│ Pharmacokinetics                            >│
│ Contraindications and Precautions           >│
│ Adverse Reactions                           >│
│ Interactions                                >│
│ Route/Dosage                                >│
│ Availability                                >│
│ Nursing Implications                        >│
└──────────────────────────────────────────────┘
```

Rendering rules (`DrugDetailView` in `Sources/iOS/DrugReferenceViews.swift`,
parsing in `DrugLibrary.parse()` in `Sources/iOS/DrugReference.swift`):

- **Summary box** — key/value rows, key column is a fixed 120 pt leading
  column, values wrap. Only the lines that exist are shown; a drug missing
  e.g. an Overdose section simply has no Overdose row.
- **Summary line keys** (always these five, in this order):
  `Class`, `Routes`, `Side Effects`, `Overdose`, `Nursing`.
- **Value limits** — values are truncated at **300 characters** (250 for
  Nursing) with a `…`; anything shorter is shown whole. Keep the *first*
  sentence of each source field high-value, since that is what survives.
- **Section rows** — one tappable DisclosureGroup per non-empty section,
  in the order the headers appear in the file. Empty sections are hidden.
- **Boilerplate never displayed** — page-break banners (`====…`, ≥10 `=`
  chars), `[Page NNNN] - Source: …` lines, `Close`, and the Elsevier
  disclaimer lines are dropped automatically.

### 2. `drug-information.txt` — the two supported source formats

The parser picks the format from the header. A file whose text contains
`Updated with Davis` is treated as a Davis file; anything else is treated
as the Merck/Elsevier format. You can keep using either; the card looks
the same.

**Option A — Merck/Elsevier format (includes its own summary).** The
summary block is machine-readable and displayed verbatim:

```
=== NAME — Drug Information (Merck Manual) ===
Source: …

NURSING QUICK-REFERENCE SUMMARY
Auto-generated …

Drug Class: <one or two lines>

Routes: <one or two lines>

Common Side Effects (most common): <…>

In an Overdose: <…>

Key Nursing Considerations: <…>

<blank line — summary block ends>
<detail sections…>
```

- Pairs are read until the first non-blank, non-pair line.
- Pair key prefixes recognized: `Drug Class:`, `Routes:`, any line
  containing `Common Side Effects` + `:`, `In an Overdose:`,
  `Key Nursing Considerations:`.
- Detail section headers (exact case-sensitive match): `Brand Name(s)`,
  `Indication Specific Dosing`, `Contraindications And Precaution(s)`,
  `Pregnancy And Lactation`, `Interactions`, `Adverse Reaction(s)`,
  `Description`, `Mechanism Of Action`, `Pharmacokinetics`,
  `Administration`, `Maximum Dosage Limit(s)`, `Dosage Forms`,
  `Dosage Adjustment Guideline(s)`.

**Option B — Davis's Drug Guide format (no summary block; the app
synthesizes one).** This is the format scanned books currently use:

```
=== Updated with Davis's Drug Guide for Nurses (19th ed.) ===

Classification
Therapeutic: <class>
Pharmacologic: <class>

Indications
<text…>

Action
<text…>

Pharmacokinetics
<text…>

Contraindications/Precautions
<text…>

Adverse Reactions/Side Effects
<text…>

Interactions
<text…>

Route/Dosage
<text…>

Availability (generic available)
<text…>

NURSING IMPLICATIONS
Assessment
<text…>
Implementation
<text…>
Patient/Family Teaching
<text…>
```

How the synthesized summary is built (so you know what to write first):

| Card line      | Taken from                                                        |
|----------------|-------------------------------------------------------------------|
| Class          | `Therapeutic:` + `Pharmacologic:` values in **Classification**, joined with `; ` |
| Routes         | first line of **Route/Dosage** that starts with a route code: `po iv im sc sq sl inhaled topical rectal otic ophthalmic transdermal nasal sublingual` (followed by space or `(`) |
| Side Effects   | first non-empty line of **Adverse Reactions**                     |
| Overdose       | first non-empty line of **Overdose** (only if the section exists) |
| Nursing        | first non-sub-header bullet under **Nursing Implications** (leading OCR glyph `© @ • · ▪` or a stray `e `/`o ` is dropped) |

Matching tolerances (already handled — no need to fight the scanner):
Davis headers match case-insensitively with stray trailing `_-` removed, and
label words tolerate up to two clipped/OCR'd leading characters (`herapeutic:`,
`4 Therapeutic:`); lines wrapped mid-word by the scanner (trailing `-`) are
rejoined into the summary value. `NURSING IMPLICATIONS` sub-headers
(Assessment, Implementation, …) stay inside that section and are *not* their
own sections. Other recognized Davis headers: `Reactions/Side Effects`,
`Precautions`, `Contraindications`, `General Use`,
`General Action and Information`, `Pharmacologic Profile`, any
`Availability …` line.

**Practical tips for writing/refreshing files**
- Lead the first line of Reactions/Route/Dosage/Nursing with the most
  important fact — that line is the summary.
- Keep the `Therapeutic:` / `Pharmacologic:` values short (they *are* the
  Class line and also feed the watch summary).
- Blank lines between sections are fine and expected; repeated section
  headers (per-brand blocks) merge into one section.

### 3. `names.txt` (per drug folder)

```
Drug: cloZAPine
Generic name: Clozapine
Trade/Brand names (3):
  - Clozaril
  - Fazaclo
  - …
```

`Drug:` is the card title; `Generic name:` is the fallback when there is
no `Drug:` line (keep the real generic spelling there); the brand bullets
feed search and the watch index (first two). If names.txt is missing, the
app falls back to the folder name.

### 4. Watch reference data (`WatchReference/`)

The watch ships the **full** text of every drug, Merck topic, and DSM-5-TR
entry as two files per dataset in `Sources/Watch/Resources/WatchReference/`:
`<name>.index` (a tiny pipe-delimited manifest: title | preview |
startByte | endByte | extra) and `<name>.content` (one brotli-compressed
blob; the app reads only the selected entry's byte range). These are built —
never hand-edited — by:

```
python3 scripts/build_watch_reference.py
```

**After any `DrugInfo/`, Merck, or DSM data change, regenerate and diff.**
The old compact indices (`WatchDrugIndex.txt` via
`scripts/build_drug_guide_watch.py`, `WatchMerckIndex.txt.zlib` via
`scripts/build_merck_watch_index.py`) are **legacy** — nothing reads them
and they are no longer bundled; the scripts are kept for historical
reference only.

### 5. Check-list for adding or refreshing drugs

1. One folder per drug in `DrugInfo/`, named `<Generic> and <Brand1> <Brand2>…`.
2. Put `names.txt` (format above) + `drug-information.txt` (format A or B)
   in the folder — that's it for iOS; drug cards are discovered at launch,
   no code changes needed.
3. If the change should reach the watch: `python3 scripts/build_watch_reference.py`
   → review the diff before committing.
4. Build, then verify on a booted simulator:
   `xcrun simctl launch <device> com.josephwoods.nursevault -debugSelect drugs -debugSearch <name> -debugSelectResult <Exact Name>`
   and screenshot — the summary box must have values and no `====` banners.
5. Bump version/build in `NurseVault.xcodeproj/project.pbxproj`,
   `fastlane ios upload` (see App Store Publishing section above).

---

## Adding a New Manual / Reference Dataset (extensibility)

The app is built so new bundled references are mostly data + small glue, not
refactors:

**iOS side — searchable manual:**
1. Add the dataset's library class to `NurseVaultCore` (parse + load pattern:
   see `DrugLibrary`, `MerckTopicLibrary`, `DsmTopicLibrary`).
2. Conform it to `BundledReferenceLibrary`
   (`Sources/iOS/Search/BundledReferenceLibrary.swift`) — implement
   `isLoading`, `loadIfNeeded()`, and `nameSearchResults(for:)`.
3. Add the instance to the references array where `RootView` creates the
   `UniversalSearchManager`. Universal search now picks it up automatically;
   nothing else in the search path changes.
4. Build its tab/list UI (follow `DsmManualViews.swift`; reuse
   `ArticleHeaderStripper` from NurseVaultCore for metadata headers).

**Watch side — on-watch dataset:**
1. Add a case to `WatchReference.Name` (`Sources/Watch/WatchReferenceStore.swift`).
2. Generate `<name>.index` / `<name>.content` into
   `Sources/Watch/Resources/WatchReference/` (extend
   `scripts/build_watch_reference.py` if the source format is new).
3. Add a thin wrapper view — one line over the shared screen:
   `WatchReferenceScreen(name: .yourDataset, placeholder: "…")`. List,
   search debounce, diagnostics, and content-cache eviction are shared.

**Watch side — native clinical calculators:** watchOS has no WKWebView, so the
watch cannot render the 172 HTML calculator pages. Instead the watch — and,
native-first, the iPhone — ships a curated **native** set of 36 calculators
whose formulas were transcribed and verified against their source files in
`ClinicalCalculators/Data/`. Batch 1: anion gap ± albumin correction,
calculated osmolality, Katz-corrected sodium, hyponatremia correction rate,
sodium deficit, TBW weight-only & Watson, Parkland, Cockcroft-Gault SI,
measured CrCl, FENa, MELD, corrected calcium, Du Bois BSA. Batch 2:
CHADS2-VASc, Apgar, Glasgow, BISAP, PERC, Centor/McIsaac, Wells DVT/PE,
qSOFA, absolute cell counts, SAAG, A-a & delta-delta gradients, water
deficit, IBW, BMI, MAP, shock index.

All specs live in `Packages/NurseVaultCore/Sources/NurseVaultCore/`
(`WatchCalculatorCatalog` in `WatchCalculators.swift`, batch 2 in
`CalculatorSpecs2.swift`); the shared `NativeCalculatorDetailView` renders
results on both platforms. **Adding a calculator = adding one spec entry**
(title, category, fields, pure compute closure, source-file attribution) — the
watch list/detail UI renders from the catalog with no further changes.
Every result screen shows its formula/source and a verify-per-protocol
disclaimer; keep both when adding specs.

---

## Siri & Shortcuts

Nurse Vault ships five **App Intents** (`Sources/iOS/Intents/`): "Open
{drug} in Nurse Vault" (queryable over every card's generic + brand names),
universal search, open-a-reference-section, open-calculator, and
ask-the-AI-Assistant — plus **36 generated calculator intents** (one per
ported spec; `scripts/generate_calc_intents.py` keeps them in sync with the
catalog) and **scoped search** ("Search {scope} in Nurse Vault" — drugs,
Merck, DSM-5-TR, books, documents). On Apple Watch, "Open {drug} / {calculator}
on my Watch" works too: `WatchRouter` + the `WatchShortcuts` gallery route the
Watch app straight to the card or calculator. They enqueue routes on
`AppRouter` (NurseVaultCore), the same navigation machinery universal search
uses, so cold and warm launches both land on the right screen. Clinical
values are never spoken by Siri — every destination renders its own
verify-per-protocol disclaimer. Adding an intent = one `AppIntent` struct + a
`ReferenceRoute` case + a consumer branch; adding a phrase = one `AppShortcut`
entry in `NurseVaultShortcuts` (calculators: regenerate instead — never
hand-edit `Intents/Generated/`).

---

## Project Structure

```
Nursing app/
├── Sources/
│   ├── iOS/              # iPhone/iPad/Mac app (shared SwiftUI)
│   ├── Watch/            # Apple Watch companion app
│   │   └── Resources/WatchReference/  # Bundled watch reference data
│   └── Widget/           # Watch face complication widget
├── Packages/NurseVaultCore/  # Shared Swift package (models, library, views)
├── DrugInfo/             # Full drug dataset (2,495 drugs, iPhone only)
├── MerckTopics/          # Full Merck Manual topics (iPhone only)
├── scripts/              # Build & data processing scripts
│   ├── build_watch_reference.py      # Current: builds all 3 watch datasets
│   ├── build_watch_drugs.py          # Legacy (historical iterations)
│   └── build_merck_watch_index.py    # Legacy — compact indices unbundled
├── fastlane/             # App Store metadata & automation
└── NurseVault.xcodeproj  # Xcode project
```

---

## Bundled PDF Books (scaffold in place)

The app is wired for bundled PDF reference books end to end; the feature stays
**invisible until data ships** (no `Books/` resource → no sidebar entry, no
assistant grounding, no search contribution). Nothing more needs to be built
when the books arrive — drop the data in and package.

### Data layout & packaging

```
Books/                          # classic folder reference, like DrugInfo/
├── books_index.json            # produced by scripts/build_books_index.py
├── Critical Care/
│   ├── The Code Blue Handbook.pdf
│   ├── The Code Blue Handbook.meta.json     # optional: title/author/subject/edition/year
│   └── The Code Blue Handbook.pages.txt     # optional precomputed page text (form-feed separated)
└── ...                          # or flat PDFs (title = file stem)
```

```bash
python3 scripts/build_books_index.py Books/ --with-text   # --with-text needs: pip3 install pypdf
```

The index (`version: 1`) carries id (SHA-1 prefix — also the app's text-cache
key, so re-packaging a book invalidates stale caches automatically), title,
author, subject, edition, year, relative paths, page count, and file size.
Without pypdf the index still builds (page counts 0); the app learns page
counts from its first on-device extraction.

### App behavior (Sources/iOS/Books/)

- **Browse & search** — `PdfBookLibrary` (index or directory-scan fallback),
  title/author/subject name hits, and **page-aware content hits** with
  snippets; the sidebar "Books" entry appears only when books exist.
- **Reader** — PDFKit display, go-to-page bar, and a "Find in book" finder
  that jumps straight to the matching page.
- **Text resolution order** — precomputed `.pages.txt` → disk cache
  (Application Support/BookTextCache, keyed by book id) → PDFKit extraction
  (capped at `AppLimits.maxBookPagesToExtract`, cached to disk).
- **AI assistant grounding** — `PdfBookReferenceProvider` turns *matching
  pages* into ranked sections ("Page N" / "Pages N–M"), merged into the
  library-wide grounding pool alongside drugs, Merck, and DSM. Books whose
  text never matches contribute nothing (honest ungrounded fallback).
- **Memory discipline** — page text is folded once per book and cached under
  a byte budget (`AppLimits.maxBookTextCacheBytes`); queries never re-read or
  re-fold bundled text (the lesson of the 2026-12-09 audit, §4.2 F1).

**Curation note:** books without a text layer (pure image scans) are
readable but not searchable/groundable. Prefer text-layer PDFs, or run the
packaging script with `--with-text` on a machine that has the originals.

---

## On-Device LLM (NurseVaultLLM)

The AI assistant answers grounded questions with **MedGemma 2 E4B Instruct**
(UD quantization, IQ2_M, ~3.3 GB GGUF) running fully on-device via
`NurseVaultLLM` (llama.cpp). No prompt or answer ever leaves the device.

### Model distribution — GitHub Releases, split under the 2 GiB asset cap

The model is **not** in the app bundle (that keeps the IPA ~90 MB instead of
6+ GB). It is hosted on this repo's GitHub Releases — infrastructure we
control — and split into two 1.65 GiB pieces because GitHub caps each release
asset at 2 GiB:

- Tag [`models-v1`](https://github.com/woodzieman/NurseVault/releases/tag/models-v1):
  `medgemma-2-E4B-it-UD-IQ2_M.gguf.001` + `.002` + `SHA256SUMS.txt`
- SHA-256 of the assembled GGUF:
  `cde46226c11d6b0b946bfdc8a8d0a730dbbbda3298b379ce838c5a093acefc51`

Manual reassembly (the same thing `ModelDownloader` does automatically):

```bash
curl -L -O https://github.com/woodzieman/NurseVault/releases/download/models-v1/medgemma-2-E4B-it-UD-IQ2_M.gguf.001
curl -L -O https://github.com/woodzieman/NurseVault/releases/download/models-v1/medgemma-2-E4B-it-UD-IQ2_M.gguf.002
cat medgemma-2-E4B-it-UD-IQ2_M.gguf.001 medgemma-2-E4B-it-UD-IQ2_M.gguf.002 > medgemma-2-E4B-it-UD-IQ2_M.gguf
curl -L -O https://github.com/woodzieman/NurseVault/releases/download/models-v1/SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
```

### App behavior

- On first use the assistant offers a one-time download (user-initiated only).
- `ModelDownloader` (`Packages/NurseVaultLLM`) fetches missing pieces — pieces
  already on disk at full size are skipped, so interrupted downloads resume at
  piece granularity — streams them into `Application Support/Models/`,
  verifies SHA-256, then loads via `LlamaEngine`. Unit tests for the pure
  stages live in `ModelDownloaderTests.swift`.
- Builds that bundle the model inline skip the download:
  `ModelDownloader.resolvedModelURL()` prefers a copy under `LLMModels/` in the
  app bundle. The shipped app does **not** bundle it — the model and its
  `HAI-DEF-NOTICE.txt` live in repo-root `LLMModels/` (git-ignored) as the
  source of truth for releases, and the notice ships with the release assets.
- ⚠️ Keep model files out of `Sources/`: those directories are Xcode
  file-system-synchronized groups that auto-include everything on disk. That
  is what ballooned the 6.4 GB IPA — the synchronized group *and* a folder
  reference each copied the 3.3 GB GGUF once. The folder reference is removed
  from the project; the model's repo-root location is what keeps the
  synchronized groups from picking it up.

### Publishing a new model version

1. Split the new GGUF under the cap and hash everything:
   `split -b 1900m new-model.gguf .model_splits/part_` then
   `shasum -a 256 .model_splits/part_* new-model.gguf`
2. `gh release create models-vN <pieces> SHA256SUMS.txt --repo woodzieman/NurseVault`
3. Update `ModelDownloader.hostedModel` in
   `Packages/NurseVaultLLM/Sources/NurseVaultLLM/ModelDownloader.swift`
   (fileName, partURLs, partSizes, totalSizeBytes, sha256).
4. Caveat: the rolling `releases/latest/download/…` URL only resolves when the
   newest release carries that asset — always re-upload pieces with each tag.

---

## Privacy

- **Zero data collection** — no analytics, no crash reporting to third parties, no telemetry.
- All user content stays in your private iCloud container or on-device.
- Bundled reference data (drugs, Merck) is read-only and never leaves the device.
- See [Privacy Policy](https://woodzieman.github.io/NurseVault/privacy.html) for details.

### Post-Quantum Security posture

The app's only networking is the user-initiated on-device LLM model download
(`URLSession`, straight from this repo's GitHub Releases — no analytics, no
telemetry, no server of our own), and its only cryptographic code is SHA-256
integrity verification of that download (CryptoKit — integrity, not
confidentiality). All user-data confidentiality remains delegated to Apple
platform services, so quantum-safety tracks the OS rather than app releases:

- **In transit:** on iOS 26+/macOS 26+, all Apple network traffic (including
  CloudKit sync via system daemons) negotiates quantum-secure hybrid TLS key
  exchange (`X25519MLKEM768`) by default — per *Apple Platform Security*
  (2026). The iPhone↔Apple Watch link adds ML-KEM key exchange in watchOS 26.
- **At rest:** Data Protection with AES-256 and Secure Enclave-backed keys.
  NSA CNSA 2.0 mandates AES-256 at all classification levels, so stored data
  is quantum-resistant (Grover's algorithm gives only a quadratic speedup;
  AES-256 retains a 128-bit effective margin).
- **PQ3** is Apple's iMessage-only post-quantum protocol with no third-party
  API; it does not apply to this app, and no custom crypto should be added —
  the platform-managed path above is the compliant posture. If Nurse Vault ever
  grows its own server protocol, use CryptoKit's ML-KEM/ML-DSA (iOS 26+).

---

## License

Private use. Not for commercial distribution without permission.

---

## ⚠️ Development Note — 2026-11-05

**Books and Clinical Calculators removed**

Per user request:
- The Books category and book ingestion engine have been fully removed from the codebase.
  - `Sources/iOS/BookShelf/`, `BookReader/`, `Czur/` deleted.
  - All `ImportKind.book`, `bookReaderPath`, `bookShelf` helpers, and sidebar references removed.
- Clinical Calculators have been deleted and all references stripped:
  - `Sources/iOS/Calculators/` folder deleted.
  - All `SidebarItem.mediCalc`, `MedCalcCatalog`, `MedCalcDeepLink`, `CalculatorInfo`, `calculatorPath`, `PendingItem.calculator`, and search integration removed from `RootView.swift`, `SearchResult.swift`, `UniversalSearchManager.swift`, and `UniversalSearchResultsView.swift`.
  - The app now builds without calculators. A future rebuild may re-introduce a clean calculators module from scratch if desired.

**Current status:**
- App launches and builds (with existing NurseVaultCore module warnings unrelated to this change).
- Books UI/category is gone.
- Calculators UI/category is gone; search no longer indexes calculators.

## Running the UI suite

```sh
scripts/fetch_llama_artifact.sh   # once per machine (assembles the xcframework)
scripts/run_ui_tests.sh           # runs NurseVaultUITests on the simulator
```

The suite covers the first-run agreement gate, document import, note
creation + persistence, and the sync-status surface in Settings. Test
selectors were corrected against hierarchy dumps of the real app; when the
UI changes, re-dump rather than guess (see the test file header).
