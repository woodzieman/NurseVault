#!/usr/bin/env python3
"""Generate App Intents for every calculator in the native catalog.

Input:  the compiled WatchCalculatorCatalog, via
            swift run --package-path Packages/NurseVaultCore CatalogDump
        (reading the compiled catalog — not Swift source — means the
        generator can never drift from the specs).
Output: Sources/iOS/Intents/Generated/CalculatorIntents.generated.swift

No generated AppShortcuts gallery: Apple hard-caps an app at ONE
AppShortcutsProvider and 10 AppShortcuts total, so per-calculator voice
phrases cannot be registered. Full catalog reachability is provided by the
hand-written OpenCalculatorIntent + the CalculatorEntity AppEnum (one
gallery entry, all calculators as options).

Usage:
  python3 scripts/generate_calc_intents.py           # dump + generate
  python3 scripts/generate_calc_intents.py --check   # exit 1 on drift
  python3 scripts/generate_calc_intents.py --json f  # reuse an existing dump

Regenerate after ANY catalog change (a Part B porting batch, a rename).
The Core test GeneratedCalculatorIntentsTests fails when the catalog and
the generated files drift; this script is the only way to fix that.

Design (plan §A-R2, SIRI_INTEGRATION_TODO.md):
  * @Parameters must be static, so full-catalog coverage means codegen.
  * number      -> Double parameter (unit folded into the title)
  * choice      -> generated AppEnum (rawValue = the option string the
                   spec's compute expects; display name = the option)
  * multiChoice -> one Bool per option (all 37 today are single-option
                   "Present" toggles; the multi-option form stays generic)
  * perform() maps parameters to the [String: String] input dictionary
    the calculator UI uses and delegates every decision to Core's
    CalculatorIntentEngine — generated code is a thin, tested shell.
    On success it enqueues the calculator route (detail view behind the
    dialog) and donates the OpenCalculator shortcut; on invalid inputs
    it still enqueues the route so the user lands on the form to fix
    the values the dialog named.
  * Safety: computed values render only in the in-app detail view under
    the verify-per-protocol line; the IntentDialog is navigational
    ("Opening X in Nurse Vault") and never speaks a value.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GEN = ROOT / "Sources" / "iOS" / "Intents" / "Generated"
INTENTS = GEN / "CalculatorIntents.generated.swift"

KEYWORDS = {
    "for", "if", "while", "var", "let", "return", "in", "is", "as", "try",
    "throw", "catch", "class", "struct", "enum", "func", "import", "init",
    "self", "super", "true", "false", "nil", "default", "where", "switch",
    "case", "guard", "else", "do", "repeat", "break", "continue", "fallthrough",
    "defer", "extension", "protocol", "typealias", "associatedtype", "some",
    "any", "open", "public", "internal", "private", "fileprivate", "static",
    "final", "lazy", "weak", "unowned", "required", "convenience", "override",
    "mutating", "nonmutating", "operator", "inout", "Type", "Protocol",
    "get", "set", "willSet", "didSet", "subscript", "Quote", "associativity",
    "precedence", "left", "right",
}


def fail(msg: str) -> None:
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def load_catalog(path: str | None):
    if path:
        # Built-in open() with a str path/mode: the studio sandbox shim
        # forwards pathlib's int OS flags as the mode and breaks.
        with open(str(path), "r", encoding="utf-8") as fh:
            return json.loads(fh.read())
    proc = subprocess.run(
        ["swift", "run", "--package-path", str(ROOT / "Packages/NurseVaultCore"), "CatalogDump"],
        capture_output=True, text=True,
    )
    if proc.returncode != 0:
        fail(f"CatalogDump failed:\n{proc.stderr[-800:]}")
    return json.loads(proc.stdout)


def ident(s: str) -> str:
    """Sanitize to a valid, non-keyword Swift identifier."""
    out = "".join(c if (c.isalnum() or c == "_") else "_" for c in s)
    if out and out[0].isdigit():
        out = "_" + out
    if not out:
        out = "field"
    if out in KEYWORDS:
        out += "_"
    return out


def swift_str(s: str) -> str:
    if "\\" in s or '"' in s or "\n" in s:
        return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return s


def cap(s: str) -> str:
    return s[:1].upper() + s[1:] if s else s


def gen_intent(spec: dict) -> tuple[str, str]:
    """Return (struct name, full Swift source for enums + struct)."""
    sid, title = spec["id"], spec["title"]
    category = spec.get("category") or ""
    safe = cap(ident(sid))
    struct = f"Calc{safe}Intent"
    if struct in KEYWORDS:
        fail(f"spec id '{sid}' sanitizes to keyword '{struct}'")

    enums: list[str] = []
    params: list[str] = []
    prelines: list[str] = []
    inputs: list[str] = []
    seen: set[str] = set()

    for field in spec["fields"]:
        fid, label, kind = field["id"], field["label"], field["kind"]
        var = ident(fid)
        if var in seen:
            fail(f"{sid}: field id '{fid}' collides with another parameter")
        seen.add(var)

        if kind == "number":
            unit = field.get("unit") or ""
            ptitle = f"{label} ({unit})" if unit else label
            params.append(
                f'    @Parameter(title: "{swift_str(ptitle)}")\n    var {var}: Double'
            )
            inputs.append(f'            "{swift_str(fid)}": String({var}),')

        elif kind == "choice":
            options = field.get("options") or []
            if not options:
                fail(f"{sid}.{fid}: choice field with no options")
            ename = f"Calc{safe}{cap(ident(fid))}Options"
            cases = "\n".join(f"    case option{i}" for i in range(len(options)))
            reps = ",\n".join(
                f'        .option{i}: DisplayRepresentation(title: "{swift_str(o)}")'
                for i, o in enumerate(options)
            )
            enums.append(
                f"""
enum {ename}: String, AppEnum {{
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "{swift_str(label)}"

{cases}

    static let caseDisplayRepresentations: [{ename}: DisplayRepresentation] = [
{reps}
    ]
}}"""
            )
            params.append(
                f'    @Parameter(title: "{swift_str(label)}")\n    var {var}: {ename}'
            )
            inputs.append(f'            "{swift_str(fid)}": {var}.rawValue,')

        elif kind == "multiChoice":
            options = field.get("options") or []
            if not options:
                fail(f"{sid}.{fid}: multiChoice field with no options")
            for o in options:
                if "," in o:
                    fail(f"{sid}.{fid}: option '{o}' contains a comma — the "
                         "comma-joined encoding would corrupt it")
            if len(options) == 1:
                params.append(
                    f'    @Parameter(title: "{swift_str(label)}?")\n    var {var}: Bool'
                )
                inputs.append(
                    f'            "{swift_str(fid)}": {var} ? "{swift_str(options[0])}" : "",'
                )
            else:
                for i, o in enumerate(options):
                    params.append(
                        f'    @Parameter(title: "{swift_str(label)} — {swift_str(o)}?")\n'
                        f"    var {var}_opt{i}: Bool"
                    )
                conds = ", ".join(
                    f'{var}_opt{i} ? "{swift_str(o)}" : nil' for i, o in enumerate(options)
                )
                prelines.append(f"        let {var}_selected = [{conds}].compactMap {{ $0 }}")
                inputs.append(
                    f'            "{swift_str(fid)}": {var}_selected.joined(separator: ","),'
                )
        else:
            fail(f"{sid}.{fid}: unknown field kind '{kind}'")

    pre = ("\n".join(prelines) + "\n") if prelines else ""
    param_block = "\n\n".join(params)
    input_block = "\n".join(inputs)
    enum_block = "\n".join(enums)
    source = f"""{enum_block}

/// {title} — one of the bundled native calculators{f" ({category})" if category else ""}.
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct {struct}: AppIntent {{
    static let title: LocalizedStringResource = "{swift_str(title)}"
    static let description = IntentDescription(
        "Computes {swift_str(title)} from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: {sid}
{param_block}

    func perform() async throws -> some IntentResult {{
{pre}        let inputs: [String: String] = [
{input_block}
        ]
        let outcome = CalculatorIntentEngine.run(specID: "{sid}", inputs: inputs)
        switch outcome {{
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "{sid}"))
            await IntentDonations.donateCalculator(specID: "{sid}")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "{sid}"))
        case .unknownSpec:
            break
        }}
        return .result(dialog: IntentDialog(
            "\\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }}
}}
"""
    return struct, source


INTENTS_HEADER = """import AppIntents\nimport NurseVaultCore\n\n//  CalculatorIntents.generated.swift
//
//  GENERATED FILE — DO NOT EDIT BY HAND.
//  Source of truth: WatchCalculatorCatalog (Packages/NurseVaultCore).
//  Regenerate:      python3 scripts/generate_calc_intents.py
//  Verify:          python3 scripts/generate_calc_intents.py --check
//                   (Core test GeneratedCalculatorIntentsTests fails on drift)
//
//  Every intent is a thin shell: @Parameters map to the [String: String]
//  input dictionary the calculator UI uses, and all decision logic lives in
//  Core's CalculatorIntentEngine (unit-tested without App Intents/device).
//  Safety: computed values render only in the calculator's detail view
//  under the verify-per-protocol line; the dialog is navigational
//  ("Opening X in Nurse Vault") and never speaks a value.
"""

def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true",
                    help="verify the generated files match the catalog (no writes)")
    ap.add_argument("--json", help="reuse an existing CatalogDump JSON file")
    args = ap.parse_args()

    specs = load_catalog(args.json)
    if not specs:
        fail("catalog is empty")
    ids = [s["id"] for s in specs]
    if len(set(ids)) != len(ids):
        fail("duplicate spec ids in catalog")

    struct_by_id: dict[str, str] = {}
    parts = [INTENTS_HEADER]
    for spec in specs:
        struct, source = gen_intent(spec)
        if struct in struct_by_id:
            fail(f"spec id '{spec['id']}' and another sanitize to the same struct name")
        struct_by_id[struct and spec["id"]] = struct
        parts.append(source)
    intents_text = "\n".join(parts)

    if args.check:
        def current(p: Path) -> str | None:
            if not p.exists():
                return None
            with open(str(p), "r", encoding="utf-8") as fh:
                return fh.read()

        drift = [str(p) for p, t in ((INTENTS, intents_text),) if current(p) != t]
        if drift:
            fail("generated files are stale or missing — run without --check:\n  "
                 + "\n  ".join(drift))
        print(f"--check OK: {len(specs)} specs in sync")
        return

    GEN.mkdir(parents=True, exist_ok=True)
    for path, text in ((INTENTS, intents_text),):
        with open(str(path), "w", encoding="utf-8") as fh:
            fh.write(text)
    print(f"generated {len(specs)} intents -> {INTENTS.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
