# Nurse Vault Code Audit — Clean Pass

Generated 2026-12-08, after the 5.8.0 (build 106) App Store Connect upload and the repo commit/cleanup session. Scope: all four app targets (**NurseVault** iOS/macOS, **NurseVault Watch**, **NurseVault Watch Widget**, **Widget**), both SPM packages (**NurseVaultCore**, **NurseVaultLLM**), bundled data assets, and the release/signing pipeline. Supersedes the 2026-12-05 audit (archived at `CODE_AUDIT_BACKUPS/2026-12-05/CODE_AUDIT.md`; the 2026-11-11 and 2026-11-10 passes were deleted in the 2026-12-08 junk cleanup but remain recoverable from git history / Trash).

Method: (1) re-verified a sample of the 2026-12-05 audit's §13 "implemented" claims against current code; (2) fresh review of the December workstream the old audit never saw (LLM package, agreement gate, watch rebuild, download pipeline); (3) pipeline-state documentation; (4) drug-card replacement readiness for the planned **IV set + all-others set** refresh. Ground truth for this pass: 5.8.0(106) archived and uploaded cleanly; `NurseVaultLLM` tests **21/21 passed** (2026-12-08); `NurseVaultCore` has **no test target**.

---

## 1. Executive summary

Priority order:

1. **[High] Watch drug index is stale and internally inconsistent.** `Sources/Watch/Resources/WatchReference/drugs.{index,content}` were built **Nov 3** (4,004 index entries) but `DrugInfo/` now holds **2,556** monographs — the 173 folders added **Nov 12** postdate the build, and the entry count doesn't match either the old 2,383 baseline or the current 2,556. The watch drug reference cannot be trusted until `python3 scripts/build_watch_reference.py` is rerun and the diff reviewed (the README's own rule). This must happen before any card work so the rebuild baseline is known.
2. **[Medium] `monograph_report.csv` flag counts undercounted by naive parsing.** The CSV is properly quoted (verified with Python `csv` module: all 319 rows have exactly 6 fields). However, naive `awk -F,` parsing miscounts because brand names contain quoted commas. Correct totals: **59** `pronunciation_like` + **31** `no_drug_name` + **2** `short_or_numeric` = **92 flags** across 318 data rows. Use `csv.reader` (not field-splitting) when consuming this file for curation.
3. **[Medium] No automated tests for NurseVaultCore.** The vault engine (store load/save, import pipeline, search cache, eviction) has zero test coverage; the two highest-risk areas from the Dec 5 audit (§5.1 store-load failure, §5.2 save failures) were fixed but are unverified by tests. `NurseVaultLLM` by contrast has 21 passing tests including real-monograph grounding.
4. **[Medium] 5.8.0 store metadata (description + what's-new) is not yet pushed.** `fastlane upload_metadata` hits the ASC API bug where deliver tries to *create* the existing `en-US` localization ("already exists. Try updating."). A direct spaceship update works; the correct attribute payload is documented in §5.4 and still needs one run.
5. **[Medium] App Store distribution profile is manually maintained.** `nv-store-580` (created via `sigh` + API key, expires **2027-09-29**) is the only store profile carrying `increased-memory-limit`. Headless automatic signing cannot regenerate profiles (no Apple ID account visible outside the Xcode GUI session). Procedure documented in §5.3 — keep it there until a `match`-style setup exists.
6. **[Low] Stale count comments.** `Sources/iOS/RootView.swift:743,1021` still say "2,383 drug monographs"; README and App Store metadata say 2,556. Fold into the card replacement.
7. **[Low] Repo hygiene (done this session, monitor):** 13 GB of stale `.asc` artifacts and 4 old root `.ipa` files moved to Trash; `.asc/` trimmed 14 GB → 875 MB; `.gitignore` now excludes `.fastlane/`, `.local/`, `/Library/` (stray Xcode HOME output). The tracked `.asc` artifacts (875 MB) remain a deliberate pattern — consider untracking in a future session.

---

## 2. Repository overview

| Asset | State (2026-12-08) |
|---|---|
| Version | 5.8.0 (106), `com.josephwoods.nursevault`, team `2LFBN27WK8` |
| Targets | NurseVault (iOS/macOS), Watch, Watch Widget, Widget complication |
| Packages | `NurseVaultCore` (vault engine), `NurseVaultLLM` (engine bridge, downloader, grounding) |
| Drug monographs | `DrugInfo/` — **2,556** folders, all validated (drug-information.txt > 100 B + names.txt); classic folder reference in Resources (pbxproj `A10000000000000000000201`) |
| Merck Manual | `MerckTopics/` — 28 specialty folders (README claims 2,834 topics; recount at next data pass) |
| DSM-5-TR | `DSM5TR/` at repo root — 54 `.txt` disorders (+1 non-txt), tracked, folder-referenced |
| Calculators | `Sources/iOS/Resources/ClinicalCalculators/Data/` — exactly **174** `.htm` + `manifest.json` + shared CSS |
| Watch reference | `Sources/Watch/Resources/WatchReference/{drugs,dsm,merck}.{index,content}` — Nov 3 build; **stale** (§1.1). Index format: `title\|preview\|startByte\|endByte\|brand`; content: brotli blob, byte-range reads |
| On-device LLM | 3.3 GB MedGemma GGUF **not bundled** (commit `5b72272`); downloaded from GitHub Releases parts, checksum-verified, resumable. 5.8.0 IPA = 100 MB with **0** GGUF entries (verified) |
| New December code | Agreement gate (Core `Agreement.swift` 377 L, `AgreementView` 241 L, `AgreementSettingsView` 177 L), `ModelDownloader` 408 L, `LlamaEngine` 362 L, `BundledReferenceLibrary` 37 L, `WatchCalculators`, `ArticleHeaderStripper`, `DrugAssistant` |

---

## 3. Re-verification of the 2026-12-05 audit

Sampled the §13 implementation log against current code (not a full re-verification):

| Claim | Status |
|---|---|
| §5.1 store-load failure keeps `isReady=false`, exposes `retryStoreLoad` | **Confirmed** — 7 references in `Library.swift` |
| §6.1 summary writes use `writeProtected`/`applyCompleteFileProtection` | **Confirmed** — 5 references in `StoreLocation.swift` |
| §7.1 watch content blob released on background, dead eviction chain deleted | **Confirmed (moved)** — `setupAutomaticEviction` gone; `scenePhase` release now lives in `WatchDrugReference.swift:23,81` after the December refactor |
| §7.3 search-cache eviction fires on EITHER limit | **Confirmed** — `Search.swift:283` (`\|\| totalSize > AppLimits.maxSearchCacheBytes`) |
| §9.3 `ArticleHeaderStripper` adopted by DSM, Merck, watch | **Confirmed** — 4 files reference it |

No regressions found in the sampled items. The remaining §13 claims were not re-checked line-by-line this pass; the December workstream touched `WatchReferenceStore`, `Library*`, and `Search.swift`, so a future pass should re-verify §5.2/§5.6/§5.7/§7.2/§7.7 specifically.

---

## 4. New-code review (December workstream)

### 4.1 NurseVaultLLM package
- `ModelDownloader` (408 L): rewired from the deprecated Hugging Face URL to GitHub Release parts (commit `5b72272`); checksum verification and resume implemented; parts concatenate client-side.
- **Known caveat (carried forward):** rolling `latest/download/…` URLs only resolve if the *newest* release carries the asset; pinned `models-v1` URLs never break. Any `models-v2` publish must re-upload parts to the rolling tag or the links 404.
- `LlamaEngine` (362 L): bridge to the local engine; memory ceiling raised via `com.apple.developer.kernel.increased-memory-limit` (entitlement, Dec 7) for 8 GB devices.
- **Tests: 21/21 passed** (2026-12-08) across 5 suites — `ModelDownloaderTests`, `GroundingTests`, `RealMonographIntegrationTests` (retrieves real monograph text from `DrugInfo/`, e.g. "Clinical question retrieves the right drug's content"). This is the strongest test coverage in the repo and the template to copy for Core (§9.5).

### 4.2 Agreement gate
- `Agreement.swift` (Core, 377 L): versioned professional-use agreement, HAI-DEF §3.1 flow-down; re-prompts when the agreement version changes.
- `NurseVaultApp.swift`: first-launch blocking `AgreementView` gate; re-acceptance presented as a non-blocking sheet that re-prompts next launch if dismissed.
- `AgreementSettingsView` (177 L): acceptance status + re-read from Settings.
- Review note: the gate is UI-complete; nothing in this pass found a bypass path, but there are no tests pinning the version-comparison logic (§9.5).

### 4.3 Watch rebuild
- Legacy `WatchDrugLibrary`/`WatchMerckLibrary`/`WatchIndexBundle` + bundled indices deleted; single source is `scripts/build_watch_reference.py` → `WatchReference/*.{index,content}`.
- `WatchReferenceScreen` consolidated (§9.1 of the old audit held); `WatchCalculators` added.
- **The data itself is stale (§1.1) — the code is fine, the artifacts predate 173 monographs.**

### 4.4 Search / settings
- `BundledReferenceLibrary` (37 L): thin facade over the bundled corpora for search/grounding; small enough to audit trivially — no findings.
- `UniversalSearchManager` refactor + `VaultSettingsView`: compiled warning-free into the 5.8.0 archive; not independently reviewed this pass.

---

## 5. Release & signing pipeline (operational state)

### 5.1 Lanes (`fastlane/Fastfile`)
- `upload`: `build_app` (automatic signing, `-allowProvisioningUpdates`, export `app-store`) → `upload_to_app_store` (binary only; metadata/screenshots skipped; IPA path pinned to `build/export/fastlane/NurseVault.ipa` to avoid the newest-`.ipa`-in-cwd trap).
- `upload_metadata`: `app_version` pinned **5.8.0** (was stale "2.4"), `ignore_language_directory_validation: true` for the `version/` helper dir. **Currently fails** on the ASC localization bug (§5.4).

### 5.2 Auth
- ASC API key `Y9YADVN9Z2` (issuer `c8e01104-d43c-4d1a-9e8f-c09f5bc5dfea`); `.p8` gitignored. `sigh`/spaceship calls need `SPACESHIP_CONNECT_API_IN_HOUSE=false` (standard team).
- App record: `6816576078`; 5.8.0 version `0a4c3184-3cd2-478e-8aa1-2e00edd4b2a3` (state `PREPARE_FOR_SUBMISSION`); en-US localization `8e41f5db-6ace-4e39-8ab4-7cc07f7ae10c`.

### 5.3 Profiles (hard-won — keep this)
- **Development:** `iOS Team Provisioning Profile: com.josephwoods.nursevault` (Xcode-regenerated Dec 8 12:55) — carries `increased-memory-limit`, `get-task-allow: true`, **1 provisioned device**. Used for cable installs / Xcode runs. A second test device must be registered before a direct Xcode install.
- **App Store:** `nv-store-580` (`AppStore_com.josephwoods.nursevault.mobileprovision`, created via `sigh` + API key) — `increased-memory-limit` ✓, `get-task-allow: false`, iCloud + App Groups ✓, cert `Apple Distribution: JOSEPH TOMAS WOODS (2LFBN27WK8)` (B1105523…), expires **2027-09-29**, installed in both `~/Library/Developer/Xcode/UserData/Provisioning Profiles/` and `~/Library/MobileDevice/Provisioning Profiles/`. **TestFlight builds signed with this profile have no device limit.**
- Headless caveat: background processes see no Apple ID account, so automatic signing cannot regenerate profiles outside the Xcode GUI. If the store profile ever stops matching entitlements, regenerate with the `sigh` lane pattern (temp Fastfile + API key hash) — do not fight Xcode's automatic signing headlessly.
- Environment caveat: tooling shells may resolve `HOME` to the project dir; xcodebuild/security then miss the keychain and write stray `Library/` output. All build scripts must `export HOME=/Users/josephwoods` (done; `.gitignore` covers the stray dir).

### 5.4 The ASC metadata bug + verified workaround
- Symptom: `upload_to_app_store` (deliver) → `409 Entity with locale: en-us already exists. Try updating.`
- Verified working path (spaceship): fetch the localization for the version, then `loc.update(attributes: {...})` with **exactly** these keys: `description`, `whatsNew` (NOT `release_notes`), `promotionalText`, `keywords`, `marketingUrl`, `supportUrl`, `locale`. `subtitle`, `privacy_url`, and `whatToTest` are **not** attributes of `appStoreVersionLocalizations` (subtitle/privacy live on the app record; whatToTest on the build record).
- **Pending action:** push `fastlane/metadata/en-US/description.txt` + `release_notes.txt` for 5.8.0 with the corrected payload (one lane run).

### 5.5 5.8.0 (106) release state
- Uploaded 2026-12-08 13:07 via `fastlane upload` (exit 0). IPA 100 MB; `CFBundleShortVersionString=5.8.0`, `CFBundleVersion=106`; dSYM exported (28 MB); model confirmed absent from the bundle. Apple processing → TestFlight.

---

## 6. Drug-card system & replacement readiness

### 6.1 Current pipeline (all paths verified this pass)
1. **Bundle:** `DrugInfo/` is a classic folder reference → app Resources; ships read-only, never synced.
2. **Discovery:** `DrugLibrary` (`Sources/iOS/DrugReference.swift`) enumerates the bundle folder in the background (`:87` resolves `bundle.resourceURL/DrugInfo` — the path is **hardcoded**, `:92` background enumeration). Per folder: `names.txt` (`Drug:` title, `Generic name:` fallback, brand bullets → search + watch index) and `drug-information.txt` (`:270 parse()` → `DrugInfoParsed` summary + sections).
3. **Search:** name/brand instant from the loaded index; full-content scan with snippets (debounce + cancellation guards per the Dec 5 parity fix).
4. **Watch:** `scripts/build_watch_reference.py` → `drugs.index`/`drugs.content`; byte-range reads, per-entry inflate bounded by `AppLimits.maxEntryDecompressedBytes`.
5. **AI grounding:** `DrugAssistant.swift` + `NurseVaultLLM` retrieval over monograph text (pinned by `RealMonographIntegrationTests`).
6. **Count surfaces:** README, App Store description (2,556), `RootView.swift:743,1021` comments (stale 2,383).

### 6.2 Quality signals for the refresh
- `monograph_report.csv`: 319 rows (318 data + header); properly quoted CSV (verified with Python `csv` module). Flags: **59** `pronunciation_like` + **31** `no_drug_name` + **2** `short_or_numeric` = **92 total**. These flags are exactly the OCR/pronunciation noise the "clean cards" effort should eliminate. **Parse with `csv.reader`, not `awk -F,`** — brand names contain quoted commas that break naive field splitting.
- 173 monographs added Nov 12 postdate the watch build — any card work should start from a regenerated index (§1.1).

### 6.3 Replacement plan — IV set + all-others set

**Option A — two folder references** (`DrugInfo/` + `DrugInfoIV/`, two sidebar sections):
- Pros: clean curation boundary; IV cards can carry their own template (dilution, compatibility, infusion rates, Y-site data) without polluting the general parser; independent counts for metadata.
- Cons: second `DrugLibrary` instance (parameterize the hardcoded folder at `DrugReference.swift:87`), second watch dataset (or a merged index with a set column), doubled search/grounding plumbing.

**Option B — one folder + classification field** (`Set: IV` / `Set: ALL` line in `names.txt`; UI partitions into two sections):
- Pros: single source of truth and single watch index (the `extra` column already carries free text — the set flag fits); reclassification is a data edit, not a file move; a validation script can enforce exclusivity mechanically.
- Cons: one bundle; IV-specific *template* differences still need a parser branch keyed on the set.

**Recommendation:** decide on one question — *will IV cards use a different section layout?* If yes → **Option A**. If the cards share the current template and it's purely a curation split → **Option B** (far less code churn). Either way the migration checklist below holds.

**Migration checklist:**
1. Regenerate + diff the watch reference now (baseline before any card edits).
2. Fix the `monograph_report.csv` writer (quote fields); rerun the ingestion audit; derive the IV candidate list (route data + report flags).
3. Settle the template question; write the card format spec (shared sections vs IV-specific section list).
4. Add the `Set:` field (B) or create `DrugInfoIV/` (A); backfill all 2,556 folders; enforce exclusivity with a validation script.
5. Parameterize discovery (`DrugReference.swift:87`) and add the second library/section in `RootView` (or partition by set).
6. Search parity: `UniversalSearchManager` + `BundledReferenceLibrary` must cover both sets; AI grounding labels the set in retrieval context.
7. Watch: rerun `build_watch_reference.py`; review the diff (README rule).
8. Update counts everywhere: README, App Store description, `RootView.swift:743,1021` comments.
9. Lint pass on the new cards: reuse the report's checks (`pronunciation_like`, `no_drug_name`, `short_or_numeric`) as acceptance criteria — zero flags is the "clean" bar.
10. Bump version; rebuild watch data; device-test both sections (search, watch, AI grounding).

---

## 7. Known issues & risks (current short list)

1. Watch drug index stale/inconsistent (§1.1) — **High**, blocks trust in the watch reference.
2. `monograph_report.csv` parsing caveat (§1.2) — **Medium**: file is correctly quoted, but naive parsers miscount; use `csv.reader`.
3. NurseVaultCore untested (§1.3) — **Medium**.
4. 5.8.0 whatsNew/description push pending (§5.4) — **Medium**, 5-minute fix, payload verified.
5. Store profile is hand-maintained; headless signing cannot regenerate (§5.3) — **Medium**, documented.
6. Rolling model-download URLs break if a new release lacks the asset (§4.1) — **Low** while `models-v1` pinned URLs are used.
7. Stale 2,383 comments in `RootView.swift` (§1.6) — **Low**, fold into card work.
8. Tracked `.asc` artifacts (875 MB) keep growing the repo — **Low**, pattern decision for a future session.

---

## 8. Test & build status

- `NurseVaultLLM`: **21/21 passed** (2026-12-08, `swift test --package-path Packages/NurseVaultLLM`).
- `NurseVaultCore`: **no test target exists** — `swift test` reports "no tests found". Gap, not failure.
- UI test targets (`AppUITests/`, `WatchUITests/`): not run this pass.
- Build ground truth: 5.8.0(106) archived and signed cleanly on 2026-12-08 (all targets, zero signing errors after the profile fix); December code compiled warning-free into the archive.

---

## 9. Recommended next actions (ordered)

1. **Regenerate the watch reference** and review the diff (`scripts/build_watch_reference.py`) — unblocks everything drug-related.
2. **Fix the report CSV writer**, rerun the ingestion audit, produce the IV candidate list.
3. **Answer the template question** (IV cards: same layout or IV-specific?) and execute the §6.3 checklist.
4. **Push 5.8.0 metadata** with the corrected spaceship payload (§5.4).
5. **Add a minimal Core test target** pinning the two highest-risk fixed behaviors (store-load failure path, save-failure surfacing) and the agreement version comparison.
6. **Document the signing procedure** (§5.3) in the README so the next release session doesn't relive the profile hunt.

---

*Findings cite `path:LINE` where line numbers were verified this pass; items marked "not re-checked" carry the 2026-12-05 audit's citations (archived). If a cited line doesn't reproduce, flag it and it gets re-investigated.*
