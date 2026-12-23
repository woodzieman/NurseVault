#!/usr/bin/env python3
"""Extract structured IR from Merck EBMcalc .htm sources.

Parses each calculator page into a JSON intermediate representation:
fields (text/checkbox/radio/select with labels + unit options), output
targets (result fields, rr1_* bands), the equation as printed, the calc
function body, file-specific helpers, and any data tables.

Used by transpile.py (IR -> Swift specs) and validated against the
original JS via oracle.js (Node DOM shim). Output: ir/<stem>.json
"""
import json, os, re, sys, html as htmlmod

DATA = os.path.join(os.path.dirname(__file__), '..', '..',
                    'Sources/iOS/Resources/ClinicalCalculators/Data')
OUT = os.path.join(os.path.dirname(__file__), 'ir')

def brace_match(src, start):
    """Return (body, end) of the brace-delimited block starting at src[start]=='{'."""
    depth = 0
    i = start
    in_str = None
    while i < len(src):
        c = src[i]
        if in_str:
            if c == '\\': i += 2; continue
            if c == in_str: in_str = None
        elif c in '"\'':
            in_str = c
        elif c == '{': depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0: return src[start:i+1], i+1
        i += 1
    return src[start:], len(src)

def clean(s):
    s = htmlmod.unescape(s)
    s = re.sub(r'<[^>]+>', ' ', s)
    s = re.sub(r'\s+', ' ', s)
    return s.strip()

def parse_options(sel_html):
    """<option value="f|o|label" ...>Label</option> -> [{value,label}]"""
    opts = []
    for m in re.finditer(r'<option\b([^>]*)>(.*?)</option>', sel_html, re.S):
        attrs, text = m.group(1), clean(m.group(2))
        vm = re.search(r'value="([^"]*)"', attrs)
        value = htmlmod.unescape(vm.group(1)) if vm else text
        sel = 'selected' in attrs
        opts.append({'value': value, 'label': text or value, 'selected': sel})
    return opts

def extract(path):
    src = open(path, encoding='utf-8', errors='replace').read()
    stem = os.path.basename(path)[:-4]
    ir = {'file': os.path.basename(path), 'stem': stem, 'fields': [],
          'outputs': [], 'bands': [], 'tables': [], 'alerts': []}

    tm = re.search(r'medCalcFontTitleBox">\s*(.*?)\s*</span>', src, re.S)
    ir['title'] = clean(tm.group(1)) if tm else stem

    em = re.search(r'id="calc_equation"(.*?)</div>', src, re.S)
    if em:
        ir['equation'] = clean(re.sub(r'<[^>]*>', ' ', em.group(1)))

    # ---- input area ----
    inp = re.search(r'<div id="calc_input">(.*?)<div id="calc_result">', src, re.S)
    inp_html = inp.group(1) if inp else src
    res = re.search(r'<div id="calc_result">(.*?)(?:<div id="calc_d|</form>|<div id="pretextrefs")', src, re.S)
    res_html = res.group(1) if res else ''

    # text params + unit selects (input side)
    for m in re.finditer(r'name="(\w+)_param"[^>]*>', inp_html):
        name = m.group(1)
        if name == 'decpts': continue
        # label: nearest preceding medCalcFontOneBold span
        pre = inp_html[:m.start()]
        lm = re.findall(r'medCalcFontOneBold">(.*?)</span>', pre, re.S)
        label = clean(lm[-1]) if lm else name
        um = re.search(r'name="%s_unit"[^>]*>(.*?)</select>' % re.escape(name), inp_html, re.S)
        units = parse_options(um.group(1)) if um else []
        ir['fields'].append({'kind': 'number', 'id': name, 'label': label,
                             'unit_options': units})
    # checkboxes: the option's own text follows the input (joint names
    # in checkbox arrays); fall back to the preceding bold label.
    for m in re.finditer(r'<input[^>]*type="checkbox"[^>]*name="(\w+)"[^>]*>', inp_html):
        name = m.group(1)
        post = inp_html[m.end():m.end() + 200].split('</')[0]
        label = clean(post)
        if not label or label == name:
            pre = inp_html[:m.start()]
            lm = re.findall(r'medCalcFontOneBold">(.*?)</span>', pre, re.S)
            label = clean(lm[-1]) if lm else name
        ir['fields'].append({'kind': 'checkbox', 'id': name, 'label': label})
    # radio groups
    for m in re.finditer(r'<input[^>]*type="radio"[^>]*name="(\w+)"[^>]*>', inp_html):
        gname = m.group(1)
        if any(f['kind'] == 'radio' and f['group'] == gname for f in ir['fields'] if 'group' in f):
            continue
        # gather all radios of this group
        grp = re.findall(r'<input[^>]*type="radio"[^>]*name="%s"[^>]*>' % re.escape(gname), inp_html)
        opts = []
        for g in grp:
            vm = re.search(r'value="([^"]*)"', g)
            # "The variable option is X." (abc.htm) or "The option is X." (AUDIT-style)
            am = re.search(r'The (?:variable )?option is (.*?)\.', g)
            if vm and '|' in vm.group(1):
                parts = vm.group(1).split('|')
                opts.append({'value': htmlmod.unescape(parts[0]),
                             'score': parts[1],
                             'label': clean(am.group(1)) if am else htmlmod.unescape(parts[0])})
            elif am:
                lab = clean(am.group(1))
                opts.append({'value': lab, 'score': lab, 'label': lab})
            elif vm:
                opts.append({'value': htmlmod.unescape(vm.group(1)),
                             'score': htmlmod.unescape(vm.group(1)),
                             'label': htmlmod.unescape(vm.group(1))})
            else:
                opts.append({'value': 'Option %d' % (len(opts) + 1),
                             'score': 'Option %d' % (len(opts) + 1),
                             'label': 'Option %d' % (len(opts) + 1)})
        pre = inp_html[:m.start()]
        lm = re.findall(r'medCalcFontOneBold">(.*?)</span>', pre, re.S)
        label = clean(lm[-1]) if lm else None
        if not label:
            # Question headers use medCalcFontCCTabBold in most pages.
            lm = re.findall(r'medCalcFontCCTabBold">(.*?)</span>', pre, re.S)
            label = clean(lm[-1]) if lm else gname.replace('_radio', '').replace('_', ' ')
        ir['fields'].append({'kind': 'radio', 'group': gname, 'id': gname.replace('_radio', ''),
                             'label': label, 'options': opts})
    # non-unit selects on input side (exclude decpts and *_unit)
    for m in re.finditer(r'<select\b([^>]*)name="(\w+)"[^>]*>(.*?)</select>', inp_html, re.S):
        attrs, name, body = m.group(1), m.group(2), m.group(3)
        if name.endswith('_unit') or name == 'decpts': continue
        pre = inp_html[:m.start()]
        lm = re.findall(r'medCalcFontOneBold">(.*?)</span>', pre, re.S)
        label = clean(lm[-1]) if lm else None
        if not label:
            lm = re.findall(r'medCalcFontCCTabBold">(.*?)</span>', pre, re.S)
            label = clean(lm[-1]) if lm else name
        ir['fields'].append({'kind': 'select', 'id': name, 'label': label,
                             'options': parse_options(body)})

    # ---- result area: output fields + bands ----
    for m in re.finditer(r'name="(\w+)_param"[^>]*aria-readonly="true"[^>]*>', res_html):
        name = m.group(1)
        pre = res_html[:m.start()]
        lm = re.findall(r'medCalcFontResultParam">(.*?)</span>', pre, re.S)
        label = clean(lm[-1]) if lm else name
        um = re.search(r'name="%s_unit"[^>]*>(.*?)</select>' % re.escape(name), res_html, re.S)
        units = parse_options(um.group(1)) if um else []
        ir['outputs'].append({'kind': 'field', 'id': name, 'label': label, 'unit_options': units})
    for m in re.finditer(r'id="(rr1_\d+|rr2_\d+|tttxt)"', res_html):
        ir['outputs'].append({'kind': 'div', 'id': m.group(1)})

    # ---- calc function (brace-matched) ----
    fxnames = re.findall(r'function (\w*[Ff]x\w*)\s*\(', src)
    # prefer the one matching the form name or the first
    formname = None
    fm = re.search(r'with\(document\.(\w+)_form\)', src)
    if fm: formname = fm.group(1)
    pick = None
    for n in fxnames:
        if formname and n.lower().startswith(formname.lower()[:6]): pick = n; break
    if not pick and fxnames: pick = fxnames[0]
    ir['fx_names'] = fxnames
    ir['fx_name'] = pick
    if pick:
        i = src.find('function %s(' % pick)
        bs = src.find('{', i)
        body, _ = brace_match(src, bs)
        ir['fx_body'] = body

    # ---- file-specific helpers (minMaxCheck ranges etc.) ----
    helpers = {}
    for hn in ['minMaxCheck', 'unitConvert', 'ZtoPercentile', 'showToValue', 'setDecPts']:
        hm = re.search(r'function %s\(\)' % hn, src)
        if hm:
            bs = src.find('{', hm.start())
            hb, _ = brace_match(src, bs)
            helpers[hn] = hb
    ir['helpers'] = helpers

    # ---- tables (for lookup calculators) ----
    for ti, tm in enumerate(re.finditer(r'<table\b[^>]*>(.*?)</table>', src, re.S)):
        rows = []
        for rm in re.finditer(r'<tr\b[^>]*>(.*?)</tr>', tm.group(1), re.S):
            cells = [clean(c) for c in re.findall(r'<t[dh]\b[^>]*>(.*?)</t[dh]>', rm.group(1), re.S)]
            if cells: rows.append(cells)
        if rows:
            ir['tables'].append({'index': ti, 'rows': rows})

    return ir

def main():
    os.makedirs(OUT, exist_ok=True)
    man = json.load(open(os.path.join(DATA, 'manifest.json')))
    files = sorted({c['file'] for c in man['calculators']})
    n = 0
    for fn in files:
        p = os.path.join(DATA, fn)
        if not os.path.exists(p):
            print(f"MISSING {fn}", file=sys.stderr); continue
        ir = extract(p)
        json.dump(ir, open(os.path.join(OUT, ir['stem'] + '.json'), 'w'), indent=1)
        n += 1
    print(f"extracted {n} -> {OUT}")

if __name__ == '__main__':
    main()
