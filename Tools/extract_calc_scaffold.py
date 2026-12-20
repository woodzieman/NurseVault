#!/usr/bin/env python3
"""PoC: extract fields + formula from a Merck EBMcalc .htm and emit a
WatchCalculatorSpec scaffold. Feasibility demo for watch calculator scaling."""
import re, sys, html

def extract(path):
    src = open(path, encoding='utf-8', errors='replace').read()
    stem = path.split('/')[-1][:-4]
    # Title: medCalcTitleBox span
    t = re.search(r'medCalcFontTitleBox">\s*(.*?)\s*</span>', src, re.S)
    title = html.unescape(t.group(1)).strip() if t else stem
    # _fx body
    fx = re.search(r'function \w+_fx\(\)(.*?)\n\}', src, re.S)
    body = fx.group(1) if fx else ''
    # Fields: labeled input rows
    fields = []
    for m in re.finditer(r'medCalcFontOneBold">(.*?)</span>.*?name="(\w+?)(_param|_unit|)"', src, re.S):
        pass  # simpler: iterate rows
    rows = re.findall(r'<tr>(.*?)</tr>', src, re.S)
    seen = set()
    for row in rows:
        lab = re.search(r'medCalcFontOneBold">(.*?)</span>', row, re.S)
        inp = re.search(r'name="(\w+)_param"', row)
        sel = re.search(r'name="(\w+)_unit"[^>]*>(.*?)</select>', row, re.S)
        chk = re.search(r'name="(\w+)"[^>]*type="checkbox"', row) or re.search(r'type="checkbox"[^>]*name="(\w+)"', row)
        if inp and lab and inp.group(1) not in seen:
            seen.add(inp.group(1))
            unit = ''
            usel = re.search(r'name="%s_unit".*?<option value="[^"]*"[^>]*>(.*?)</option>' % inp.group(1), row, re.S)
            if usel: unit = html.unescape(usel.group(1)).strip()
            fields.append(('number', inp.group(1), html.unescape(lab.group(1)).strip(), unit))
        elif sel and lab and sel.group(1) not in seen:
            seen.add(sel.group(1))
            opts = re.findall(r'<option value="([^"]*)"[^>]*>(.*?)</option>', sel.group(2), re.S)
            fields.append(('choice', sel.group(1), html.unescape(lab.group(1)).strip(),
                           [html.unescape(o[1]).strip() for o in opts]))
        elif chk and lab and chk.group(1) not in seen:
            seen.add(chk.group(1))
            fields.append(('checkbox', chk.group(1), html.unescape(lab.group(1)).strip(), ''))
    return stem, title, fields, body

if __name__ == '__main__':
    for path in sys.argv[1:]:
        stem, title, fields, body = extract(path)
        print(f"// ── {stem} ──")
        print(f'public static let {stem} = WatchCalculatorSpec(')
        print(f'    id: "{stem}", title: "{title}", category: "TODO",')
        print(f'    formulaNote: "Transcribed from {stem}.htm (source _fx)",')
        print(f'    fields: [')
        for kind, name, label, extra in fields:
            if kind == 'number':
                print(f'        CalcField("{name}", "{label}", .number(unit: {"nil" if not extra else chr(34)+extra+chr(34)})),')
            elif kind == 'choice':
                print(f'        CalcField("{name}", "{label}", .choice(options: {extra})),')
            else:
                print(f'        CalcField("{name}", "{label}", .multiChoice(options: ["Present"])),  // checkbox')
        print('    ],')
        print('    compute: { inputs in')
        print('        // TODO: transcribe from source _fx — see below')
        print('        return nil')
        print('    })')
        print()
        print(f"// source _fx ({len(body.splitlines())} lines):")
        for line in body.strip().splitlines()[:14]:
            print(f"//   {line.strip()}")
        if len(body.splitlines()) > 14: print(f"//   ... (+{len(body.splitlines())-14} lines)")
        print()
