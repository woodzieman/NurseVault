#!/usr/bin/env python3
"""Transpile Merck EBMcalc IR -> native Swift WatchCalculatorSpec code.

Mechanical coverage of the EBMcalc template:
  - text params with single/multi unit selects (factor|offset conversion)
  - scored radio groups (X_radio[N] / ccN[N] .checked) -> required choices
  - true checkboxes (X.checked) -> one multiChoice "checklist" field
  - scored selects (parseFloat(X.options[X.selectedIndex].value)) -> choices
  - if/else-if chains, arithmetic, shared JS helper library
    (log=log10, ln, sq, sqr, power, eTo, fixDP, fixNearest, Math.*)
  - output-field writes (X_param.value = ...) -> result rows
  - interpretation bands (rr1_N bgColor + interptxt) -> rows
  - alert('literal') -> warning rows

Anything outside the grammar raises Manual(reason); the file is skipped.
Never emits half-verified medical code.

Usage: python3 transpile.py [--stems a,b,c]
Writes gen/report.json {stem: {manual:[...], fields:[...], computed, ...}}
"""
import json, os, re, sys, html as htmlmod

HERE = os.path.dirname(os.path.abspath(__file__))
IR_DIR = os.path.join(HERE, 'ir')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DATA = os.path.join(ROOT, 'Sources/iOS/Resources/ClinicalCalculators/Data')
OUT = os.path.join(HERE, 'gen')

KEYWORDS = {'default','case','where','for','in','if','else','let','var','return',
            'self','super','init','deinit','class','struct','enum','func','import',
            'try','catch','throw','switch','while','repeat','break','continue',
            'do','guard','defer','as','is','await','some','any','Type','Protocol',
            'extension','operator','subscript','true','false','nil','Result','Error'}

class Manual(Exception):
    pass

def swift_name(js_name):
    n = re.sub(r'[^0-9A-Za-z_]', '_', js_name)
    if not n or n[0].isdigit(): n = 'v_' + n
    if n in KEYWORDS: n = n + '_'
    return n

def sanitize_label(s):
    s = htmlmod.unescape(str(s))
    s = re.sub(r'<[^>]+>', ' ', s)
    s = re.sub(r'\s+', ' ', s).strip()
    return s.replace(',', ';').replace('"', "'")

def clean_text(s):
    return sanitize_label(str(s).replace('\\n', ' '))

def fmt_num(x):
    x = str(x).strip()
    if re.match(r'^-?\d+$', x): return x + '.0'
    if re.match(r'^-?\d+\.\d*$', x): return x
    if re.match(r'^-?\.\d+$', x): return '0' + x
    raise Manual('bad numeric literal: ' + x)

def js_str_to_sw(content):
    """JS string-literal CONTENTS -> Swift double-quoted literal."""
    s = content.replace("\\'", "'")
    return json.dumps(s)

# ---------------------------------------------------------------- statements
def block_end(s, i):
    depth, instr = 0, None
    while i < len(s):
        c = s[i]
        if instr:
            if c == '\\': i += 2; continue
            if c == instr: instr = None
        elif c in '"\'': instr = c
        elif c == '{': depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0: return i
        i += 1
    raise Manual('unbalanced block')

def split_statements(body):
    stmts, i, n = [], 0, len(body)
    while i < n:
        c = body[i]
        if c in ' \t\r\n': i += 1; continue
        if body.startswith('//', i):
            j = body.find('\n', i); i = n if j < 0 else j + 1; continue
        if body.startswith('/*', i):
            j = body.find('*/', i); i = n if j < 0 else j + 2; continue
        if body.startswith('/*RADIO:', i):
            j = body.find('*/', i)
            stmts.append(('radio', body[i+7:j].strip()))
            i = j + 2; continue
        if body.startswith('/*INPUT:', i):
            j = body.find('*/', i)
            stmts.append(('input', body[i+8:j].strip()))
            i = j + 2; continue
        if re.match(r'if\s*\(', body[i:]):
            chain, i = parse_chain(body, i)
            stmts.append(('if', chain)); continue
        j, depth, instr = i, 0, None
        while j < n:
            ch = body[j]
            if instr:
                if ch == '\\': j += 2; continue
                if ch == instr: instr = None
            elif ch in '"\'': instr = ch
            elif ch in '([{': depth += 1
            elif ch in ')]}': depth -= 1
            elif ch == ';' and depth == 0: break
            j += 1
        stmt = body[i:min(j+1, n)].strip()
        if stmt: stmts.append(('stmt', stmt))
        i = j + 1
    return stmts

def read_simple_stmt(body, k):
    """Read one ;-terminated statement (no blocks) starting at k."""
    j, depth, instr = k, 0, None
    while j < len(body):
        ch = body[j]
        if instr:
            if ch == '\\': j += 2; continue
            if ch == instr: instr = None
        elif ch in '"\'': instr = ch
        elif ch in '([{': depth += 1
        elif ch in ')]}': depth -= 1
        elif ch == ';' and depth == 0: break
        j += 1
    if j >= len(body): raise Manual('unterminated statement')
    return body[k:j+1], j + 1

def parse_chain(body, i):
    start = i
    m = re.match(r'if\s*\(', body[i:])
    k = i + m.end() - 1
    depth = 0
    while k < len(body):
        if body[k] == '(': depth += 1
        elif body[k] == ')':
            depth -= 1
            if depth == 0:
                k += 1
                break
        k += 1
    while k < len(body) and body[k] in ' \t\r\n': k += 1
    if body[k] == '{':
        j = block_end(body, k)
        chain = body[start:j+1]
        i = j + 1
    else:
        # brace-less single statement: wrap in a block for uniform handling
        stmt, i = read_simple_stmt(body, k)
        chain = body[start:k] + '{ ' + stmt + ' }'
    while True:
        kk = i
        while kk < len(body) and body[kk] in ' \t\r\n': kk += 1
        if not body.startswith('else', kk): break
        kk += 4
        while kk < len(body) and body[kk] in ' \t\r\n': kk += 1
        if body.startswith('if', kk) and re.match(r'if\s*\(', body[kk:]):
            sub, i2 = parse_chain(body, kk)
            chain += ' else ' + sub
            i = i2
            continue
        if body[kk] == '{':
            j2 = block_end(body, kk)
            chain += ' else ' + body[kk:j2+1]
            i = j2 + 1
            continue
        # brace-less else statement
        stmt, i = read_simple_stmt(body, kk)
        chain += ' else { ' + stmt + ' }'
    return chain, i

def parse_if(chain):
    parts = re.split(r'\selse\s', chain)
    out = []
    for p in parts:
        p = p.strip()
        if p.startswith('if'):
            m = re.match(r'if\s*\(', p)
            k = p.index('(', m.end()-1)
            depth = 0
            while k < len(p):
                if p[k] == '(': depth += 1
                elif p[k] == ')':
                    depth -= 1
                    if depth == 0:
                        k += 1
                        break
                k += 1
            cond = p[m.end():k-1]
            while k < len(p) and p[k] in ' \t\r\n': k += 1
            body = p[k+1:block_end(p, k)]
            out.append((cond, split_statements(body)))
        elif p.startswith('{') and p.endswith('}'):
            out.append((None, split_statements(p[1:-1])))
        else:
            raise Manual('malformed else branch: ' + p[:60])
    return out

# ---------------------------------------------------------------- expressions
def split_args(s):
    args, depth, cur, instr = [], 0, '', None
    for ch in s:
        if instr:
            cur += ch
            if ch == instr: instr = None
            continue
        if ch in '"\'': instr = ch; cur += ch; continue
        if ch == '(': depth += 1
        if ch == ')': depth -= 1
        if ch == ',' and depth == 0:
            args.append(cur.strip()); cur = ''
        else: cur += ch
    if cur.strip(): args.append(cur.strip())
    return args

def tr_expr(e):
    """JS expression -> Swift expression. Strings protected during rewrites."""
    e = e.strip()
    e = re.sub(r'document\.\w+\.', '', e)
    # stash string literals
    strings = []
    def stash(m):
        strings.append(m.group(0))
        return f'\x00{len(strings)-1}\x00'
    e = re.sub(r"'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\"", stash, e)
    # helper library
    e = re.sub(r'\bfixDP\(', 'calcFixed(', e)
    e = re.sub(r'\bfixNearest\(', 'calcFixNearest(', e)
    e = re.sub(r'(?<![A-Za-z_.])sq\(', 'calcSq(', e)
    e = re.sub(r'(?<![A-Za-z_.])sqr\(', 'calcSqr(', e)
    e = re.sub(r'\bpower\(', 'calcPower(', e)
    e = re.sub(r'\beTo\(', 'calcETo(', e)
    e = re.sub(r'(?<![A-Za-z_.])ln\(', 'calcLn(', e)
    e = re.sub(r'(?<![A-Za-z_.])log\(', 'calcLog10(', e)
    e = re.sub(r'\bMath\.pow\(', 'pow(', e)
    e = re.sub(r'\bMath\.sqrt\(', 'sqrt(', e)
    e = re.sub(r'\bMath\.exp\(', 'exp(', e)
    e = re.sub(r'\bMath\.abs\(', 'abs(', e)
    e = re.sub(r'\bMath\.log10\(', 'calcLog10(', e)
    e = re.sub(r'\bMath\.log\(', 'log(', e)
    e = re.sub(r'\bMath\.round\(', 'calcJsRound(', e)
    e = re.sub(r'\bMath\.floor\(', 'floor(', e)
    e = re.sub(r'\bMath\.ceil\(', 'ceil(', e)
    e = re.sub(r'\bMath\.PI\b', 'Double.pi', e)
    e = re.sub(r'\bMath\.E\b', 'calcE', e)
    e = re.sub(r'\bMath\.LN2\b', 'calcLn2', e)
    e = re.sub(r'\bMath\.LOG10E\b', 'calcLog10E', e)
    def nest(fn):
        def rep(m):
            args = split_args(m.group(1))
            out = args[-1]
            for a in reversed(args[:-1]): out = f'{fn}({a}, {out})'
            return out
        return rep
    e = re.sub(r'\bMath\.max\(((?:[^()]|\([^()]*\))*)\)', nest('max'), e)
    e = re.sub(r'\bMath\.min\(((?:[^()]|\([^()]*\))*)\)', nest('min'), e)
    for bad in [r'\balert\(', r'\balertNaN\(', r'getElementById', r'\.innerHTML',
                r'\bnew Date\b', r'\bdocument\b', r'\bparseFloat\(', r'\bisNaN\(',
                r'\.checked\b', r'\.value\b', r'\.toString\(', r'\bsetTimeout\b',
                r'\bloadQueryParams\b', r'\bmainTrunk\b', r'\bloadBranch\b',
                r'\baDelay\b', r'\bwindow\b', r'\bString\(', r'\bfor\s*\(',
                r'\.push\(', r'\.length\b', r'\bvar\b', r'\.slice\(', r'\.split\(',
                r'\.options\b', r'\.selectedIndex\b']:
        if re.search(bad, e):
            raise Manual('expr unsupported: ' + bad + ' :: ' + e[:70])
    # numeric literals -> Double (outside strings, now stashed)
    e = re.sub(r'(?<![\w.\x00])(\d+)(?![\w.\x00])', r'\1.0', e)
    e = re.sub(r'(?<![\w.])\.(\d+)', r'0.\1', e)
    # restore strings as Swift literals
    def unstash(m):
        lit = strings[int(m.group(1))]
        if lit.startswith("'"):
            return js_str_to_sw(lit[1:-1])
        return lit  # already double-quoted
    e = re.sub(r'\x00(\d+)\x00', unstash, e)
    return e

def restore_ints(e):
    """calcFixed(x, 2.0) -> calcFixed(x, 2) (dp/decimals args are Int)."""
    e = re.sub(r'(calcFixed\([^()]*?), (\d+)\.0\)', r'\1, \2)', e)
    return e

# ---------------------------------------------------------------- patterns
INPUT_IDIOM = re.compile(
    r'param_value = parseFloat\((\w+)_param\.value\);\s*'
    r'(?:if \(isNaN\(param_value\)\)\{param_value = ""; doCalc = false;\}\s*)?'
    r'(?:unit_parts = \1_unit\.options\[\1_unit\.selectedIndex\]\.value\.split\(\'\|\'\);\s*)?'
    r'(?:\1 = param_value \* parseFloat\(unit_parts\[0\]\) \+ parseFloat\(unit_parts\[1\]\);'
    r'|\1 = param_value;)')

RADIO_BLOCK = re.compile(
    r'(?:rbchk = false;\s*)?'
    r'if \((\w+)\[(\d+)\]\.checked\)\{\s*'
    r'(?:rbchk = true;\s*)?'
    r'(\w+)\s*(?:=\s*\3\s*\+\s*([\d.]+)|=\s*([\d.]+)|\+=\s*([\d.]+))\s*;?\s*\}')

SCORED_SELECT = re.compile(
    r'^(\w+)\s*(?:(=|\+=)\s*(?:\1\s*\+\s*)?)?'
    r'parseFloat\((\w+)\.options\[\3\.selectedIndex\]\.value\);$')

INPUT_MARKER = re.compile(
    r'param_value = parseFloat\((\w+)_param\.value\);\s*'
    r'(?:if \(isNaN\(param_value\)\)\{\s*param_value = ""; doCalc = false;\s*\}\s*)?'
    r'(?:unit_parts = \1_unit\.options\[\1_unit\.selectedIndex\]\.value\.split\(\'\|\'\);\s*)?'
    r'(?:\1 = param_value \* parseFloat\(unit_parts\[0\]\) \+ parseFloat\(unit_parts\[1\]\);'
    r'|\1 = param_value;)')

DROP_PATTERNS = [
    r'^(rrclr\(\)|clrResults\(\)|resetInTime\(\));?$',
    r"^document\.getElementById\('inputchk'\)\.innerHTML = .*;$",
    r"^(interptxt|calctxt|xmltxt|htmtxt|interphtm|interpxml) (=|\+=) .*;$",
    r"^document\.getElementById\('rr1_tag'\)\.ariaLabel = .*;$",
    r"^document\.getElementById\('\w+'\)\.bgColor = .*;$",
    r'^rbchk = (true|false);$',
    r'^if \(!rbchk\) doCalc = false;$',
    r'^param_value = .*;$',
    r'^unit_parts = .*;$',
    r'^doCalc = (true|false);$',
    r"^if \(\w+\.value == 'NaN'\) \w+\.value = '';$",
    r"^\w+\.value = '';$",
    r'^\w+ = null;$',
    r"^if \(typeof \w+ == 'function'\) \{ rrclr\(\); \}$",
    r'^clrValue\(\w+\);$',
]

def field_line(fid, label, kind, unit_or_opts, units=None):
    label = sanitize_label(label)
    if kind == 'number':
        u = json.dumps(unit_or_opts) if isinstance(unit_or_opts, str) else 'nil'
        return f'CalcField("{fid}", "{label}", .number(unit: {u})),'
    if kind in ('choice', 'multiChoice'):
        opts = unit_or_opts if isinstance(unit_or_opts, list) else []
        arr = '[' + ', '.join(json.dumps(sanitize_label(o)) for o in opts) + ']'
        return f'CalcField("{fid}", "{label}", .{kind}(options: {arr})),'
    raise Manual('bad field kind')

# ---------------------------------------------------------------- transpiler
class Transpiler:
    def __init__(self, ir, src):
        self.ir = ir
        self.src = src
        self.stem = ir['stem']
        self.fields = []
        self.declared = {}
        self.decl_to_var = set()
        self.checkbox_map = {}
        self.outputs = {}
        self.bands = []
        self.radio_groups = {}   # gid -> {'labels': [...], 'accs': [(var, op, [scores])]}
        self.seen_radio_emit = set()
        self.select_fields = {}  # select id -> {'label':..., 'options': [...]}
        for f in ir['fields']:
            if f['kind'] == 'checkbox':
                self.checkbox_map[f['id']] = f['label']
            elif f['kind'] == 'select':
                self.select_fields[f['id']] = f
            elif f['kind'] == 'radio':
                self.radio_groups.setdefault(f.get('group') or f['id'],
                                             {'ir': f, 'accs': {}, 'emitted': False})
        for o in ir['outputs']:
            if o['kind'] == 'field':
                unit = ''
                for u in o.get('unit_options', []):
                    if u.get('selected'): unit = u['label']
                if not unit and o.get('unit_options'):
                    unit = o['unit_options'][0]['label']
                self.outputs[o['id']] = (o['label'], sanitize_label(unit))

    def add_field(self, line):
        if line not in self.fields: self.fields.append(line)

    def cb_contains(self, js_id):
        label = self.checkbox_map.get(js_id)
        if label is None: raise Manual('unknown checkbox: ' + js_id)
        return f'calcSelected(inputs, "checklist").contains("{sanitize_label(label)}")'

    def tr_cond(self, cond):
        c = re.sub(r'(\w+)\.checked', lambda m: self.cb_contains(m.group(1)), cond)
        return tr_expr(c)

    # ---- radio groups ----
    def scan_radios(self, body):
        """Replace radio blocks with markers; record groups/accs."""
        def rep(m):
            group, idx, var = m.group(1), int(m.group(2)), m.group(3)
            score = m.group(4) or m.group(5) or m.group(6)
            op = '+=' if (m.group(4) or m.group(6)) else '='
            g = self.radio_groups.get(group)
            if g is None:
                raise Manual(f'radio group not in IR: {group}')
            accs = g['accs'].setdefault(var, {'op': op, 'scores': {}})
            if accs['op'] != op: raise Manual('mixed radio ops in group ' + group)
            accs['scores'][idx] = float(score)
            return f'/*RADIO:{group}|{idx}|{var}|{op}|{score}*/'
        return RADIO_BLOCK.sub(rep, body)

    def emit_radio(self, group, depth):
        g = self.radio_groups[group]
        if g['emitted']: return []
        g['emitted'] = True
        ir_f = g['ir']
        gid_raw = ir_f['id']
        gid = swift_name(gid_raw)
        labels = [sanitize_label(o['label']) for o in ir_f.get('options', [])]
        if not labels: raise Manual('radio group has no IR labels: ' + group)
        indent = '    ' * (depth + 2)
        # field line
        title = sanitize_label(ir_f.get('label') or gid_raw.replace('_', ' ')).title()
        self.add_field(field_line(gid, title, 'choice', labels))
        opts_js = '[' + ', '.join(json.dumps(l) for l in labels) + ']'
        out = [f'{indent}guard let {gid}Sel = inputs["{gid}"],',
               f'{indent}    {gid}Idx = {opts_js}.firstIndex(of: {gid}Sel) else {{ return nil }}']
        for var, acc in g['accs'].items():
            n = max(acc['scores']) + 1
            if len(acc['scores']) != len(labels):
                raise Manual(f'radio {group} score/label count mismatch')
            scores = [fmt_num(acc['scores'].get(i, 0.0)) for i in range(len(labels))]
            arr = '[' + ', '.join(scores) + f']'
            sn = swift_name(var)
            out.append(f'{indent}{sn} {acc["op"]} {arr}[{gid}Idx]')
            self.note_assign(sn, acc['op'])
        return out

    def note_assign(self, sn, op):
        if op == '=' and sn not in self.declared:
            # will be declared by a later/earlier normal assign; treat as var use
            pass
        elif op == '!=' :
            pass

    # ---- scored selects ----
    def tr_scored_select(self, var, sel_id, indent):
        f = self.select_fields.get(sel_id)
        if f is None: raise Manual('scored select not in IR: ' + sel_id)
        opts = f.get('options', [])
        if not opts: raise Manual('select has no options: ' + sel_id)
        sid = swift_name(sel_id)
        title = sanitize_label(f.get('label') or sel_id)
        labels = [sanitize_label(o['label']) for o in opts]
        self.add_field(field_line(sid, title, 'choice', labels))
        dict_js = '[' + ', '.join(f'{json.dumps(l)}: {fmt_num(o["value"])}'
                                  for l, o in zip(labels, opts)) + ']'
        out = [f'{indent}guard let {sid}Sel = inputs["{sid}"],',
               f'{indent}    {sid}Score = {dict_js}[{sid}Sel] else {{ return nil }}']
        return out, f'{sid}Score'

    # ---- statements ----
    def tr_stmts(self, stmts, depth):
        out = []
        for kind, text in stmts:
            if kind == 'radio':
                group = text.split('|')[0]
                out.extend(self.emit_radio(group, depth))
            elif kind == 'input':
                out.extend(self.tr_input_name(text, depth))
            elif kind == 'if':
                out.extend(self.tr_if(text, depth))
            else:
                out.extend(self.tr_stmt(text, depth))
        return out

    def tr_if(self, chain, depth):
        branches = parse_if(chain)
        indent = '    ' * (depth + 2)
        band_branches = []
        for cond, bstmts in branches:
            texts, pure = [], True
            for kind, t in bstmts:
                if kind != 'stmt': pure = False; break
                t = t.strip()
                m = re.match(r"^interptxt = '((?:[^'\\]|\\.)*)';$", t)
                if m: texts.append(clean_text(m.group(1))); continue
                if re.match(r"^(calctxt|xmltxt|htmtxt) \+= .*;$", t, re.S): continue
                if re.match(r"^document\.getElementById\('\w+'\)\.bgColor = .*;$", t, re.S): continue
                m = re.match(r"^document\.getElementById\('rr1_\d+'\)\.innerHTML = '((?:[^'\\]|\\.)*)';$", t, re.S)
                if m: texts.append(clean_text(m.group(1))); continue
                pure = False; break
            band_branches.append((cond, texts if (pure and texts) else None))
        if any(b is not None for _, b in band_branches):
            out = []
            for bi, (cond, texts) in enumerate(band_branches):
                if texts is None: raise Manual('mixed band/non-band branch')
                text = texts[0]
                if bi == 0: out.append(f'{indent}if {self.tr_cond(cond)} {{')
                elif cond is not None: out.append(f'{indent}}} else if {self.tr_cond(cond)} {{')
                else: out.append(f'{indent}}} else {{')
                out.append(f'{indent}    rows.append(WatchCalcRow("Interpretation", {json.dumps(text)}))')
                self.bands.append(text)
            out.append(f'{indent}}}')
            return out
        out = []
        inner_all = []
        for bi, (cond, bstmts) in enumerate(branches):
            inner = self.tr_stmts(bstmts, depth + 1)
            if bi == 0: head = f'{indent}if {self.tr_cond(cond)} {{'
            elif cond is not None: head = f'{indent}}} else if {self.tr_cond(cond)} {{'
            else: head = f'{indent}}} else {{'
            inner_all.append((head, inner))
        # if every branch translates to nothing (all-dropped plumbing), skip the if
        if all(not inner for _, inner in inner_all):
            return []
        for head, inner in inner_all:
            out.append(head)
            out.extend(inner)
        out.append(f'{indent}}}')
        return out

    def tr_stmt(self, text, depth):
        out = []
        t = ' '.join(text.split())  # normalize whitespace
        indent = '    ' * (depth + 2)
        if not t or t == ';': return out
        # scored select
        m = SCORED_SELECT.match(t)
        if m:
            var, op, sel = m.group(1), m.group(2), m.group(3)
            lines, score_expr = self.tr_scored_select(var, sel, indent)
            out.extend(lines)
            sn = swift_name(var)
            is_acc = bool(re.search(rf'{re.escape(var)}\s*\+', t.split('parseFloat')[0]))
            out.append(f'{indent}{sn} {"+=" if is_acc else "="} {score_expr}')
            return out
        # non-_param output write: X.value = expr;
        m = re.match(r'^(\w+)\.value = (.+);$', t)
        if m:
            fid, expr = m.group(1), m.group(2)
            label, unit = self.outputs.get(fid, (fid, ''))
            e = restore_ints(tr_expr(expr))
            suffix = f' + " {unit}"' if unit and unit not in ('[No Unit]', '') else ''
            out.append(f'{indent}rows.append(WatchCalcRow("{sanitize_label(label)}", {e}{suffix}))')
            return out
        # dp
        m = re.match(r'^dp = decpts\.options\[decpts\.selectedIndex\]\.text;$', t)
        if m:
            out.append(f'{indent}let dp = 2'); self.declared['dp'] = 'let'; return out
        m = re.match(r'^dp = (\d+);$', t)
        if m:
            out.append(f'{indent}let dp = {m.group(1)}'); self.declared['dp'] = 'let'; return out
        # drops
        for pat in DROP_PATTERNS:
            if re.match(pat, t, re.S): return out
        # output write
        m = re.match(r'^(\w+)_param\.value = (.+);$', t, re.S)
        if m:
            fid, expr = m.group(1), m.group(2)
            label, unit = self.outputs.get(fid, (fid, ''))
            e = restore_ints(tr_expr(expr))
            suffix = f' + " {unit}"' if unit and unit not in ('[No Unit]', '') else ''
            out.append(f'{indent}rows.append(WatchCalcRow("{sanitize_label(label)}", {e}{suffix}))')
            return out
        # alert literal
        m = re.match(r"^alert\('((?:[^'\\]|\\.)*)'\);$", t)
        if m:
            msg = clean_text(m.group(1).replace("\\'", "'"))
            out.append(f'{indent}rows.append(WatchCalcRow("⚠️ Alert", {json.dumps(msg)}))')
            return out
        # increment
        m = re.match(r'^(\w+)(\+\+|--);$', t)
        if m:
            return self.tr_assign(m.group(1), '+=' if m.group(2) == '++' else '-=', '1', indent)
        # assignment (with optional var)
        m = re.match(r'^(?:var\s+)?([A-Za-z_]\w*)\s*(=|\+=|-=|\*=|/=)\s*(.+);$', t, re.S)
        if m:
            return self.tr_assign(m.group(1), m.group(2), m.group(3), indent)
        raise Manual('untranslated stmt: ' + t[:80])

    def tr_input_name(self, name, depth):
        indent = '    ' * (depth + 2)
        ir_f = next((f for f in self.ir['fields'] if f['kind'] == 'number' and f['id'] == name), None)
        label = ir_f['label'] if ir_f else name
        units = (ir_f['unit_options'] if ir_f else []) or []
        sn = swift_name(name)
        def fac(u):
            p = u['value'].split('|')
            return float(p[0]), float(p[1])
        real = [u for u in units if fac(u) != (1.0, 0.0)]
        if not real:
            unit_label = next((u['label'] for u in units if u.get('selected')),
                              units[0]['label'] if units else None)
            self.add_field(field_line(sn, label, 'number',
                                      sanitize_label(unit_label) if unit_label else None))
            self.declared[sn] = 'let'
            return [f'{indent}guard let {sn} = calcNumber(inputs, "{name}") else {{ return nil }}']
        opts = [sanitize_label(u['label']) for u in units]
        self.add_field(field_line(sn, label, 'number', None))
        self.add_field(field_line(sn + '_unit', sanitize_label(label) + ' unit', 'choice', opts))
        out = [f'{indent}guard let {sn}Raw = calcNumber(inputs, "{name}") else {{ return nil }}',
               f'{indent}guard let {sn}U = inputs["{name}_unit"],',
               f'{indent}    {sn}Ui = {json.dumps(opts)}.firstIndex(of: {sn}U) else {{ return nil }}',
               f'{indent}let {sn}: Double',
               f'{indent}switch {sn}Ui {{']
        for i, u in enumerate(units):
            f_, o_ = fac(u)
            out.append(f'{indent}case {i}: {sn} = {sn}Raw * {fmt_num(f_)} + {fmt_num(o_)}')
        out.append(f'{indent}default: {sn} = {sn}Raw')
        out.append(f'{indent}}}')
        self.declared[sn] = 'let'
        return out

    def tr_assign(self, var, op, expr, indent):
        sn = swift_name(var)
        e = restore_ints(tr_expr(expr))
        if op == '=':
            if sn in self.declared:
                if self.declared[sn] == 'let':
                    self.declared[sn] = 'var'; self.decl_to_var.add(sn)
                return [f'{indent}{sn} = {e}']
            return [f'{indent}let {sn} = {e}']
        # compound
        if sn not in self.declared:
            raise Manual('compound assign to undeclared: ' + var)
        if self.declared[sn] == 'let':
            self.declared[sn] = 'var'; self.decl_to_var.add(sn)
        return [f'{indent}{sn} {op} {e}']

def prepare_body(body):
    body = body.strip()
    if body.startswith('{'): body = body[1:]
    body = body.rstrip()
    if body.endswith('}'): body = body[:-1]
    body = re.sub(r'with\s*\(\s*document\.\w+\s*\)\s*\{', '', body)
    body = body.rstrip()
    if body.endswith('}'): body = body[:-1]
    return body

def transpile_file(stem):
    ir = json.load(open(os.path.join(IR_DIR, stem + '.json')))
    src = open(os.path.join(DATA, ir['file']), encoding='utf-8', errors='replace').read()
    report = {'stem': stem, 'file': ir['file'], 'title': ir['title'], 'manual': []}
    body = ir.get('fx_body')
    if not body:
        report['manual'].append('no _fx (TreeCalc/MultiCalc/converter)')
        return report
    if any(k in src for k in ['loadBranch', 'mainTrunk', 'alertRestart']):
        report['manual'].append('MultiCalc/TreeCalc state machine')
        return report
    tp = Transpiler(ir, src)
    try:
        body = prepare_body(body)
        body = tp.scan_radios(body)
        body = INPUT_MARKER.sub(lambda m: f'/*INPUT:{m.group(1)}*/', body)
        body = body.replace('doCalc = true;', '')
        stmts = split_statements(body)
        computed = tp.tr_stmts(stmts, 0)
        text = '\n'.join(computed)
        for sn in tp.decl_to_var:
            text = re.sub(rf'\blet {re.escape(sn)}\b', f'var {sn}', text, count=1)
        if tp.checkbox_map:
            labels = [sanitize_label(l) for l in tp.checkbox_map.values()]
            arr = '[' + ', '.join(json.dumps(l) for l in labels) + ']'
            tp.fields.append(f'CalcField("checklist", "Checklist", .multiChoice(options: {arr})),')
        report['fields'] = tp.fields
        report['computed'] = text
        report['bands'] = tp.bands
        report['outputs'] = [list(v) for v in tp.outputs.values()]
        report['equation'] = ir.get('equation', '')
    except Manual as e:
        report['manual'].append(str(e))
    return report

def main():
    os.makedirs(OUT, exist_ok=True)
    args = sys.argv[1:]
    man = json.load(open(os.path.join(DATA, 'manifest.json')))
    all_files = sorted({c['file'] for c in man['calculators']})
    core = ''
    for p in ['Packages/NurseVaultCore/Sources/NurseVaultCore/WatchCalculators.swift',
              'Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs2.swift']:
        core += open(os.path.join(ROOT, p)).read()
    ported = {i.lower() for i in re.findall(r'id:\s*"([^"]+)"', core)}
    ported |= {'meanvascpres', 'tbw_m_watson', 'tbw_w_watson'}
    todo = [f[:-4] for f in all_files if f[:-4].lower() not in ported]
    if '--stems' in args:
        todo = [s for s in args[args.index('--stems') + 1].split(',') if s]
    results = {stem: transpile_file(stem) for stem in todo}
    prev_path = os.path.join(OUT, 'report.json')
    if os.path.exists(prev_path) and '--stems' in args:
        prev = json.load(open(prev_path)); prev.update(results); results = prev
    json.dump(results, open(prev_path, 'w'), indent=1)
    clean = [s for s, r in results.items() if not r['manual']]
    manual = [s for s, r in results.items() if r['manual']]
    print(f"mechanical: {len(clean)}  manual: {len(manual)}")
    if manual and '--quiet' not in args:
        print("MANUAL:", ', '.join(sorted(manual)))

if __name__ == '__main__':
    main()
