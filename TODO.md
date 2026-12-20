# NurseVault — Open Items

**Slimmed 2026-12-20 (cleanup pass):** completed task records removed — the
"Code Audit Fix Plan" (67 items, source `CODE_AUDIT.md`, remediated Oct–Dec) and
scanner Phases 1–3 (runtime client, scan loop, OCR, runtime capabilities,
device-reachability docs — all DONE) are gone; full history lives in git.
Completed session paperwork (SESSION_HANDOFF.md, INVESTIGATION_SUMMARY.md,
WATCH_REFERENCE_FIX.md, AUDIT_FIXES_SUMMARY.md, DSM5TR_TODO.md,
NURSE-VAULT-2.0-REWRITE-PLAN.md) was deleted in the same pass.
What remains is the one open workstream — **CZUR scanner Phase 4/5** — plus its
SDK reference findings.

## Scanner Phase 4 — iPad/iPhone-alone via Linux runtime (IN PROGRESS)

**User direction:** iPhone-alone via Linux Flatpak runtime (user's Phase 4 ask);
Mac-as-hub remains the user-approved fallback.

**Open tasks:**
- [ ] Provision Linux runtime host: `czur-open runtime install`, start `sdk-open.service`, run `czur-open doctor`, open demo site, validate end-to-end.
- [ ] Confirm Flatpak packaging option for the runtime (deb-hosted Linux runtime is the current Linux host path).
- [ ] Validate iPhone-alone device flow: iPhone Wi-Fi → Linux runtime host → scanner → OCR → barcode → save → CloudKit sync.
- [ ] Wire caller-side host selection to `CzurOpenRuntimeClient.configure(commandWebSocketURL:assetBaseURL:)` (endpoint-override API shipped 2026-11-02; caller wiring to a specific host still pending).

## Scanner Phase 5 — UI elements (not started)

Design scan-connection status, device picker, page preview, save destination flows.

**Kickoff research (2026-11-02, live CZUR Open Platform sources):**
- The CZUR Open SDK runtime's implemented platform is currently **Linux**; Windows/macOS support is listed as "to be added gradually" (GitHub `CZUR-Developer/czur-sdk-open`).
- Linux install path: official release package (GitHub Releases / Gitee Releases) shipping a **deb** package (`sdk_open_<version>_<arch>_common.deb`); runtime installs as a local background service (`sudo apt install ./…`; `sudo systemctl enable --now sdk-open.service`); CLI: `czur-open runtime install`, `czur-open doctor` (`@czur/open-cli`).
- Default external SDK endpoints: Admin HTTP `http://127.0.0.1:17080`, Demo HTTP `http://127.0.0.1:17081`, Asset HTTPS `https://sdk-runtime.localhost:18082`, Command WSS `wss://sdk-runtime.localhost:18090`, Video WSS `wss://sdk-runtime.localhost:18091`.
- SANE scanning capability (`sane.*`) is **Linux-only** (`supported_platforms[]` currently `["linux"]`, provider `private-sane-provider`); non-Linux runtimes report `sane.status.available=false`.
- TLS: external SDK enables TLS by default; plaintext `ws://127.0.0.1:17090` / `http://127.0.0.1:17082` are compatibility-only.

**Fallback:** **Mac-as-hub (user-approved fallback — accepted)** if the Linux Flatpak/deb runtime route fails.

### Device flows (documented)
- **iPhone / iPad (NurseVault app):** scanner → USB dongle / Wi‑Fi → CZUR Open Runtime (hosted on Mac) → NurseVault iOS/iPadOS app over local network (Command WS `ws://…:17090`, Local HTTP `…:17082`) → scan → OCR → barcode → save → CloudKit sync. Runtime host override via configurable endpoints.
- **Mac (NurseVault Mac app):** scanner → USB → runtime on Mac → app control via loopback/LAN.

### CZUR SDK reference (research 2026-11-01/02 — kept for Phase 4/5 work)
- CZUR Open Platform reference (`open.czur.com/docs/en/reference/sdk-open/`) capability areas: Auth, Device, Video, Capture, Image, OCR, File Conversion, SANE Device, Local HTTP.
- Capture API: `capture.take` (params `device_id` + required `profile: CaptureProfile`; optional `output_dir`, `include_base64`, `timeout_ms=15000`, `pipeline: ImageEnhancePipeline`), `capture.get` (task snapshot: `status`, `assets[]`, `stages[]`, `warnings[]`, `error`), `capture.session.get`, `capture.set_turn_detect` (page-turn/auto-capture enable).
- CaptureProfile knobs: `capture.page_processing` (`single_page|curved_book|selected_area|keep_original`), `capture.color_mode` (`auto_optimize|no_optimize|color_enhance|black_white|grayscale|white_paper_seal|certificate|ancient`), single-page/curved-book/selected-area options, `output.format` (jpg|png|tif→image/*), `output.quality`, `output.target_size`, thumbnails; ImageEnhancePipeline (`image.enhance.pipeline.v1`, steps[], target, options).
- Task lifecycle statuses: `queued|running|succeeded|failed`; capture trigger interval fixed at 1500 ms; `RateLimited(1004)` w/ `retry_after_ms`; `DeviceBusy(1201)`.
- Events: `capture.started`, `capture.stage.updated`, `capture.completed`, `capture.failed`, `capture.turn_detected`, `capture.hardgrab_detected`, `capture.session.updated`.
- File conversion: `file.convert` — images→PDF (multi-page), PDF→images, image→jpg/png/tiff; `export_type` single/multi-page; `render_dpi=144` default; cross-doc conversion doesn't preserve text/vector semantics.
- OCR: `ocr.extract_text` returns `recognized`, `width`/`height`, `blocks[]` (`text`, `x`/`y`, `width`/`height`, `confidence`, `font_size`), provider `czur-ocr-provider`; `ocr.recognize` export formats txt|pdf|docx|...; `recognition.barcode_detect` (formats incl. qrcode/pdf417/code128/ean13...).
- Local HTTP asset base in docs: `https://sdk-runtime.localhost:18082/api/assets/{task_id}/{asset_id}/download` — NOTE: differs from client's default `http://127.0.0.1:17082`; client also receives `download_url` in task assets, so prefer asset-driven download.
- SANE device API mentioned — relevant to "scanner supports Linux" / driver story.
- iOS/iPadOS cannot host the CZUR Open Runtime (desktop-only) — confirmed; Mac-as-hub is the accepted fallback.

### Notes
- iOS/iPadOS cannot host the CZUR Open Runtime (desktop-only); scanner realistically hosts to Mac, app control via local network, vault sync carries content across devices.
- Phase 4 direction (2026-11-02): runtime host moves to **Linux** (deb / Flatpak candidate) so the iPhone/iPad can operate the scanner **alone** (iPhone-alone); Mac remains the accepted fallback.
