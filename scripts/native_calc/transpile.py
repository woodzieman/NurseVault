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
    try:
        v = float(x)  # exponent literals: 1e-07, 2.5E3
    except ValueError:
        raise Manual('bad numeric literal: ' + x)
    return repr(v) if not v.is_integer() else f'{int(v)}.0'

def swift_str(s):
    """String literal valid in both JSON and Swift: raw Unicode
    (json.dumps default \\uXXXX escapes are not Swift syntax)."""
    return json.dumps(str(s), ensure_ascii=False)


def js_str_to_sw(content):
    """JS string-literal CONTENTS -> Swift double-quoted literal,
    decoding JS escapes (\\r, \\n, \\t, \\\") first."""
    s = content.replace("\\'", "'").replace('\\"', '"')
    s = s.replace('\\r', chr(13)).replace('\\n', chr(10)).replace('\\t', chr(9)).replace('\\\\', chr(92))
    return json.dumps(s, ensure_ascii=False)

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
        # Markers first — the generic /* comment skip below would
        # swallow them (this ordering bug made every INPUT/RADIO
        # marker unreachable).
        handled = False
        for prefix, kind, off in [('/*RADIO:', 'radio', 8),
                                  ('/*INPUT:', 'input', 8),
                                  ('/*OUTUNIT:', 'outunit', 10),
                                  ('/*COUNTBOX:', 'countbox', 11),
                                  ('/*REQNUM:', 'reqnum', 9),
                                  ('/*RADIOX:', 'radiox', 9)]:
            if body.startswith(prefix, i):
                j = body.find('*/', i)
                stmts.append((kind, body[i+off:j].strip()))
                i = j + 2; handled = True; break
        if handled: continue
        if body.startswith('/*', i):
            j = body.find('*/', i); i = n if j < 0 else j + 2; continue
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
            elif ch in ')]}':
                depth -= 1
                if depth < 0: break  # `}` closes the enclosing block
            elif ch == ';' and depth == 0: break
            elif ch == '\n' and depth == 0 and j > i:
                # Semicolon-less JS: a newline before a fresh assignment /
                # if / var ends the statement.
                k = j + 1
                while k < n and body[k] in ' \t\r': k += 1
                if re.match(r'[A-Za-z_]\w*\s*(=|\+=|-=|\*=|/=)|if\s*\(|var\s', body[k:]):
                    break
            j += 1
        stmt = body[i:min(j+1, n)].strip()
        if stmt and stmt not in ('}', ';'): stmts.append(('stmt', stmt))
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
        elif ch in ')]}':
            depth -= 1
            if depth < 0: break  # `}` closes the enclosing block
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

def _split_top_level_else(chain):
    """Split on `else` at brace depth 0 only — inner if/else chains
    live inside the outer block's braces and must stay intact."""
    parts, depth, instr, start, i = [], 0, None, 0, 0
    while i < len(chain):
        ch = chain[i]
        if instr:
            if ch == '\\': i += 2; continue
            if ch == instr: instr = None
        elif ch in '"\'': instr = ch
        elif ch == '{': depth += 1
        elif ch == '}': depth -= 1
        elif depth == 0 and chain[i:i+4] == 'else' and i > start and chain[i-1] in ' \t\r\n' and i+4 < len(chain) and chain[i+4] in ' \t\r\n':
            parts.append(chain[start:i]); i += 4; start = i
            while start < len(chain) and chain[start] in ' \t\r\n': start += 1
            continue
        i += 1
    parts.append(chain[start:])
    return parts


def parse_if(chain):
    parts = _split_top_level_else(chain)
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
    # helper library (JS template definitions: sq=i*i, sqr=sqrt,
    # power=pow, eTo=exp, ln=Math.log, log=Math.log*LOG10E=log10,
    # fixDP->calcFixed, fixNearest->calcFixNearest, Math.round is
    # half-toward-+inf so it maps to calcJsRound, not Swift rounded()).
    e = re.sub(r'\bZtoPercentile\(', 'calcZtoPercentile(', e)
    e = re.sub(r'\bzScoreInterp\(', 'calcZScoreInterp(', e)
    e = re.sub(r'\bgetLMS\(', 'calcGetLMS(', e)
    e = re.sub(r'\binterpSpline\(', 'calcInterpSpline(C, ', e)
    e = re.sub(r'\bzScoreLN\(', 'calcZScoreLN(', e)
    e = re.sub(r'\bfixDP\(', 'calcFixed(', e)
    e = re.sub(r'\bfixNearest\(', 'calcFixNearest(', e)
    e = _replace_call(e, 'sq', lambda a: f'({a}) * ({a})')
    e = _replace_call(e, 'sqr', lambda a: f'sqrt({a})')
    e = _replace_call(e, 'power', lambda a: f'pow({a})')
    e = _replace_call(e, 'eTo', lambda a: f'exp({a})')
    # `log` before `ln`: ln->log must not be re-converted to log10.
    e = _replace_call(e, 'log', lambda a: f'log10({a})')
    e = _replace_call(e, 'ln', lambda a: f'log({a})')
    # parseFloat(x) on an already-numeric expression is a no-op; only
    # DOM reads (.options/.value/.split) are untranslatable here.
    while True:
        m = re.search(r'parseFloat\(', e)
        if not m: break
        depth, j = 0, m.end() - 1
        while j < len(e):
            if e[j] == '(': depth += 1
            elif e[j] == ')':
                depth -= 1
                if depth == 0: break
            j += 1
        inner = e[m.end():j]
        if re.search(r'\.(options|value|selectedIndex|split|length)\b', inner):
            raise Manual('expr unsupported: \\bparseFloat\\( :: ' + e[:70])
        e = e[:m.start()] + inner + e[j+1:]
    e = re.sub(r'\bMath\.pow\(', 'pow(', e)
    e = re.sub(r'\bMath\.sqrt\(', 'sqrt(', e)
    e = re.sub(r'\bMath\.exp\(', 'exp(', e)
    e = re.sub(r'\bMath\.abs\(', 'abs(', e)
    e = re.sub(r'\bMath\.log10\(', 'log10(', e)
    e = re.sub(r'\bMath\.log\(', 'log(', e)
    e = re.sub(r'\bMath\.round\(', 'calcJsRound(', e)
    e = re.sub(r'\bMath\.floor\(', 'floor(', e)
    e = re.sub(r'\bMath\.ceil\(', 'ceil(', e)
    e = re.sub(r'\bMath\.PI\b', 'Double.pi', e)
    e = re.sub(r'\bMath\.E\b', 'exp(1.0)', e)
    e = re.sub(r'\bMath\.LN2\b', 'log(2.0)', e)
    e = re.sub(r'\bMath\.LOG10E\b', 'log10(exp(1.0))', e)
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
                r'\bnew Date\b', r'\bdocument\b', r'\bisNaN\(',
                r'\.checked\b', r'\.value\b', r'\.toString\(', r'\bsetTimeout\b',
                r'\bloadQueryParams\b', r'\bmainTrunk\b', r'\bloadBranch\b',
                r'\baDelay\b', r'\bwindow\b', r'\bString\(', r'\bfor\s*\(',
                r'\.push\(', r'\.length\b', r'\bvar\b', r'\.slice\(', r'\.split\(',
                r'\.options\b', r'\.selectedIndex\b']:
        if re.search(bad, e):
            raise Manual('expr unsupported: ' + bad + ' :: ' + e[:70])
    e = re.sub(r'\b([A-Za-z_]\w*)\.indexOf\(([^()]*)\)', r'calcIndexOf(\1, \2)', e)
    e = re.sub(r'\(([^()]*)\)\.indexOf\(([^()]*)\)', r'calcIndexOf(\1, \2)', e)
    e = re.sub(r'parseFloat\(pulldownValue\(([^()]*)\)\)', r'(Double(pulldownValue(\1)) ?? 0.0)', e)
    # `exp(- X)` / `Age *12` style adjacencies Swift lexes badly.
    e = re.sub(r'\(\s*([+-])\s+', r'(\1', e)
    e = re.sub(r'([*/])(\d)', r'\1 \2', e)
    # JS Math.abs(bool-comparison) coerces true->1, false->0.
    e = re.sub(r'abs\(([^()]*?(?:==|!=|<=|>=|<|>)[^()]*?)\)', r'(\1 ? 1.0 : 0.0)', e)
    # Swift operator-spacing: `Weight/ 2.205` lexes `/` as postfix.
    e = re.sub(r'(\w|\]|\))([*\/])', r'\1 \2', e)
    e = re.sub(r'([*\/])(\w|\d|\()', r'\1 \2', e)
    e = re.sub(r'(\w|\]|\))(?<!<)(<=?|>=?|==|!=)', r'\1 \2', e)
    e = re.sub(r'(<=?|>=?|==|!=)(\w|\d|\()', r'\1 \2', e)
    # Bare-identifier subscripts are JS numeric indices; Swift needs Int.
    e = re.sub(r'\b([A-Za-z_]\w*)\[([A-Za-z_]\w*)\]', r'\1[Int(\2)]', e)
    e = re.sub(r'\]\[([A-Za-z_]\w*)\]', r'][Int(\1)]', e)
    e = re.sub(r'\b([A-Za-z_]\w*)\[(\d+)\]', r'\1[Int(\2)]', e)
    e = re.sub(r'\]\[(\d+)\]', r'][Int(\1)]', e)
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

def _replace_call(e, name, fn):
    """Replace bare `name(...)` calls (not Math.name) via balanced scan."""
    out, i = '', 0
    while True:
        m = re.search(rf'(?<![A-Za-z_.]){re.escape(name)}\(', e[i:])
        if not m: return out + e[i:]
        start = i + m.start(); depth, j = 0, i + m.end() - 1
        while j < len(e):
            if e[j] == '(': depth += 1
            elif e[j] == ')':
                depth -= 1
                if depth == 0: break
            j += 1
        out += e[i:start] + fn(e[i + m.end():j])
        i = j + 1


def restore_ints(e):
    """calcFixed(x, 2.0) -> calcFixed(x, 2) (dp/decimals args are Int)."""
    e = re.sub(r'calcFixed\((.+),\s*(\d+)\.0\)', r'calcFixed(\1, \2)', e)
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
    r'(\w+)\s*(?:=\s*\3\s*\+\s*(-?[\d.]+)|=\s*(-?[\d.]+)|\+=\s*(-?[\d.]+))\s*;?\s*\}')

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
    r"^document\.getElementById\('[^']+'\)\.innerHTML = .*;$",
    r"^(interptxt|calctxt|xmltxt|htmtxt|interphtm|interpxml) (=|\+=) .*;$",
    r"^document\.getElementById\('[^']+'\)\.ariaLabel = .*;$",
    r"^sttJS\('[^']+'\);$",
    r"^document\.getElementById\('\w+'\)\.bgColor = .*;$",
    r'^rbchk = (true|false);$',
    r'^if \(!rbchk\) doCalc = false;$',
    r'^param_value = .*;$',
    r'^unit_parts = .*;$',
    r'^doCalc = (true|false);$',
    r'^var\s+[\w\s,]+;$',
    r'^\w+\.selectedIndex = .*;$',
    r'^document\.[\w.]+\.value = .*;$',
    r'^alert\(".*"\);$',
    r'^\w+\.disabled = .*;$',
    r'^na\w*\(\);$',  # N/A-painting helpers (na30s/na10s/nasdig)
    r'^return;$',
    r'^\w+\[\d+\]\.checked = .*;$',  # force-select side effects
    r"^if \(\w+\.value == 'NaN'\) \w+\.value = '';$" ,
    r"^if \(isNaN\(\w+_param\.value\)\) \w+_param\.value = '';$" ,
    r"^\w+\.value = '';$",
    r'^\w+ = null;$',
    r"^if \(typeof \w+ == 'function'\) \{ rrclr\(\); \}$",
    r'^clrValue\(\w+\);$',
]

OUTUNIT_RE = re.compile(
    r"unit_parts\s*=\s*(\w+)_unit\.options\[\1_unit\.selectedIndex\]\.value\.split\('\|\'\);\s*"
    r"(?:if\s*\(doCalc\)\s*)?\1_param\.value\s*=\s*fixDP\((.+?)\s*-\s*parseFloat\(unit_parts\[1\]\)\)\s*/\s*parseFloat\(unit_parts\[0\]\)\s*,\s*dp\s*\);"
)

COUNTBOX_RE = re.compile(
    r"for\s*\(\s*(\w+)\s*=\s*0\s*;\s*\1\s*<\s*(\d+)\s*;\s*\1\+\+\s*\)\s*\{"
    r"\s*if\s*\(\s*(\w+)\[\1\]\.checked\s*\)\s*(\w+)\s*=\s*\4\s*\+\s*1\s*;?\s*\}"
)

_REQNUM_RE = re.compile(r"if\s*\(\s*(\w+)\.value\s*&&\s*isNaN\(\s*\1\.value\s*\)\s*\)")


def preprocess_reqnum(body):
    """`if (X.value && isNaN(X.value)) { plumbing } else { thisvalue =
    parseFloat(X.value); ... }` -> a required-number guard for X plus
    the else body (its first parseFloat(X.value) becomes X)."""
    while True:
        m = _REQNUM_RE.search(body)
        if not m: return body
        name = m.group(1)
        k = m.end()
        while k < len(body) and body[k] in ' \t\r\n': k += 1
        if k >= len(body) or body[k] != '{':
            raise Manual('reqnum if without block: ' + name)
        end_if = block_end(body, k)
        kk = end_if + 1
        while kk < len(body) and body[kk] in ' \t\r\n': kk += 1
        else_inner, end = '', kk
        if body.startswith('else', kk):
            kk += 4
            while kk < len(body) and body[kk] in ' \t\r\n': kk += 1
            if kk < len(body) and body[kk] == '{':
                e2 = block_end(body, kk)
                else_inner = body[kk+1:e2]
                end = e2 + 1
            else:
                stmt, end = read_simple_stmt(body, kk)
                else_inner = stmt
        else_inner = re.sub(rf'(?m)^\s*(\w+)\s*=\s*parseFloat\({re.escape(name)}\.value\);',
                            rf'\1 = {name};', else_inner, count=1)
        body = body[:m.start()] + f'/*REQNUM:{name}*/\n' + else_inner + '\n' + body[end:]


def preprocess_pulldowns(body, tp):
    """Plain `<select>` reads via .options[..].value / .text (not the
    parseFloat scored-select form): emit a choice field of labels and
    rewrite accesses to inputs[...] / pulldownValue(...)."""
    # Select aliases: `var acetUnit = document.X_form.Acetaminophen_Level_unit`
    # — rewrite alias accesses against the target field (a number
    # field's unit_options when the target is a `_unit` select).
    number_by_id = {f['id']: f for f in tp.ir['fields'] if f['kind'] == 'number'}
    for alias, target in re.findall(r'var\s+(\w+)\s*=\s*document\.\w+_form\.(\w+)\s*;', body + '\n' + tp.src):
        base = target[:-5] if target.endswith('_unit') else None
        if base and base in number_by_id:
            opts = number_by_id[base].get('unit_options') or []
            labels = [sanitize_label(o['label']) for o in opts]
            by_label = '[' + ', '.join(f'{swift_str(l)}: {swift_str(o.get("value", l))}' for l, o in zip(labels, opts)) + ']'
            body = re.sub(rf'\b{re.escape(alias)}\.options\[{re.escape(alias)}\.selectedIndex\]\.value',
                          f'pulldownValue(inputs, "{target}", {by_label})', body)
            body = re.sub(rf'\b{re.escape(alias)}\.options\[{re.escape(alias)}\.selectedIndex\]\.text',
                          f'(inputs["{target}"] ?? "")', body)
    # Protect parseFloat(scored) accesses from rewriting; rewrite only
    # the plain .value/.text accesses.
    protected = []
    def _protect(m):
        protected.append(m.group(0))
        return f'\x01{len(protected) - 1}\x02'
    body = re.sub(r'parseFloat\((\w+)\.options\[\1\.selectedIndex\]\.value\)', _protect, body)
    for sid, f in tp.select_fields.items():
        if not re.search(rf'\b{re.escape(sid)}\.options\[{re.escape(sid)}\.selectedIndex\]\.(value|text)', body):
            continue
        opts = f.get('options', [])
        if not opts:
            continue
        labels = [sanitize_label(o['label']) for o in opts]
        tp.add_field(field_line(sid, sanitize_label(f.get('label') or sid), 'choice', labels))
        by_label = '[' + ', '.join(f'{swift_str(l)}: {swift_str(o.get("value", l))}' for l, o in zip(labels, opts)) + ']'
        body = re.sub(rf'\b{re.escape(sid)}\.options\[{re.escape(sid)}\.selectedIndex\]\.value',
                      f'pulldownValue(inputs, "{sid}", {by_label})', body)
        body = re.sub(rf'\b{re.escape(sid)}\.options\[{re.escape(sid)}\.selectedIndex\]\.text',
                      f'(inputs["{sid}"] ?? "")', body)
    for i, orig in enumerate(protected):
        body = body.replace(f'\x01{i}\x02', orig)
    return body


def field_line(fid, label, kind, unit_or_opts, units=None):
    label = sanitize_label(label)
    if kind == 'number':
        u = swift_str(unit_or_opts) if isinstance(unit_or_opts, str) else 'nil'
        return f'CalcField("{fid}", "{label}", .number(unit: {u})),'
    if kind in ('choice', 'multiChoice'):
        opts = unit_or_opts if isinstance(unit_or_opts, list) else []
        arr = '[' + ', '.join(swift_str(sanitize_label(o)) for o in opts) + ']'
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
        self.used_checklist = False
        self.hoists = {}  # sn -> init expr, first declared inside an if
        self.suppress_param_write = set()
        # sttJS interpretation texts: var interps = { "rr1row1": "..." }
        self.interps = dict(re.findall(r'"(rr\w+)":\s*"((?:[^"\\]|\\.)*)"', src))
        self.checkbox_arrays = {}  # checkbox-array id -> ordered labels
        for f in ir['fields']:
            if f['kind'] == 'checkbox':
                self.checkbox_arrays.setdefault(f['id'], []).append(f.get('label') or f['id'])
        self.outputs = {}
        self.bands = []
        self.radio_groups = {}   # gid -> {'labels': [...], 'accs': [(var, op, [scores])]}
        self.seen_radio_emit = set()
        self.select_fields = {}  # select id -> {'label':..., 'options': [...]}
        seen_labels = {}
        for f in ir['fields']:
            if f['kind'] == 'checkbox':
                lab = f['label']
                if lab in seen_labels:
                    seen_labels[lab] += 1
                    lab = f'{lab} ({seen_labels[lab]})'
                else:
                    seen_labels[lab] = 1
                self.checkbox_map[f['id']] = lab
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
        self.used_checklist = True
        return f'calcSelected(inputs, "checklist").contains("{sanitize_label(label)}")'

    def tr_cond(self, cond):
        # doCalc is implied by the input guards: drop it from conjunctions.
        cond = re.sub(r'^doCalc\s*&&\s*', '', cond)
        cond = re.sub(r'\s*&&\s*doCalc$', '', cond)
        if cond.strip() == 'doCalc':
            return 'true'
        if cond.strip() == '!doCalc':
            return 'false'
        # JS `!X` on a numeric var means X == 0 (unprovided optional).
        cond = re.sub(r'!([A-Za-z_]\w*)(?![\w.])', r'\1 == 0.0', cond)
        # Bare numeric var as a standalone boolean operand means != 0.
        cond = re.sub(r'(\bif\s+)(\w+)\s*(?=(?:&&|\|\||\)|$))', lambda m: m.group(1) + m.group(2) + ' != 0.0 ', cond)
        cond = re.sub(r'^(\w+)\s*(?=(?:&&|\|\|))', lambda m: m.group(1) + ' != 0.0 ', cond)
        cond = re.sub(r'(&&|\|\|)\s*(\w+)\s*(?=(?:&&|\|\||\)|$))', lambda m: m.group(1) + ' ' + m.group(2) + ' != 0.0 ', cond)
        if re.match(r"^document\.getElementById\(.*\)$", cond.strip()):
            return 'false'  # element-existence UI plumbing only
        # `X.value == 'NaN'` guards the JS string coercion; native
        # guards already guarantee finite values, so it is always false.
        if re.match(r"^(\w+)\.value\s*==\s*'NaN'$", cond.strip()):
            return 'false'
        c = re.sub(r'(\w+)\.checked', lambda m: self.cb_contains(m.group(1)), cond)
        # Hidden accumulator fields (cctotal.value) read as plain vars.
        c = re.sub(r'(\w+)\.value\b', lambda m: swift_name(m.group(1)) if not m.group(1).endswith('_param') else m.group(0), c)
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
        opts_js = '[' + ', '.join(swift_str(l) for l in labels) + ']'
        out = [f'{indent}guard let {gid}Sel = inputs["{gid}"],',
               f'{indent}    let {gid}Idx = {opts_js}.firstIndex(of: {gid}Sel) else {{ return nil }}']
        for var, acc in g['accs'].items():
            n = max(acc['scores']) + 1
            if len(acc['scores']) != len(labels):
                raise Manual(f'radio {group} score/label count mismatch')
            scores = [fmt_num(acc['scores'].get(i, 0.0)) for i in range(len(labels))]
            arr = '[' + ', '.join(scores) + f']'
            sn = swift_name(var)
            if acc['op'] == '=' and sn not in self.declared:
                out.append(f'{indent}let {sn} = {arr}[{gid}Idx]')
                self.declared[sn] = 'let'
            else:
                out.append(f'{indent}{sn} {acc["op"]} {arr}[{gid}Idx]')
                self.mark_var(sn)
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
        # Separator rows carry an empty value and no score; the native
        # field drops them (selecting one yields no score -> nil).
        opts = [o for o in f.get('options', []) if o.get('value') not in ('', None)]
        if not opts: raise Manual('select has no scored options: ' + sel_id)
        sid = swift_name(sel_id)
        title = sanitize_label(f.get('label') or sel_id)
        labels = [sanitize_label(o['label']) for o in opts]
        # Pulldown pre-pass may already have emitted this field (when
        # the select is used in both .value and parseFloat forms).
        if not any(f.startswith(f'CalcField("{sid}"') for f in self.fields):
            self.add_field(field_line(sid, title, 'choice', labels))
        dict_js = '[' + ', '.join(f'{swift_str(l)}: {fmt_num(o["value"])}'
                                  for l, o in zip(labels, opts)) + ']'
        out = [f'{indent}guard let {sid}Sel = inputs["{sid}"],',
               f'{indent}    let {sid}Score = {dict_js}[{sid}Sel] else {{ return nil }}']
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
            elif kind == 'outunit':
                fid, _, expr = text.partition(':')
                out.extend(self.tr_outunit(fid, expr, depth))
            elif kind == 'countbox':
                array, _, var = text.partition(':')
                out.extend(self.tr_countbox(array, var, depth))
            elif kind == 'reqnum':
                out.extend(self.tr_reqnum(text, depth))
            elif kind == 'radiox':
                out.extend(self.tr_radiox(text, depth))
            elif kind == 'if':
                out.extend(self.tr_if(text, depth))
            else:
                out.extend(self.tr_stmt(text, depth))
        return out

    def tr_if(self, chain, depth):
        branches = parse_if(chain)
        # Drop branches whose only statement is plumbing (isNaN clears,
        # innerHTML/ariaLabel writes) without translating the condition.
        def _keep_branch(b):
            if len(b) == 1 and b[0][0] == 'stmt':
                m = re.match(r"^sttJS\('([^']+)'\);$", b[0][1].strip())
                if m and m.group(1) in self.interps:
                    return True
            return True
        branches = [(c, b) for c, b in branches
                    if _keep_branch(b) and not (len(b) == 1 and b[0][0] == 'stmt'
                            and any(re.match(pat, ' '.join(b[0][1].split()), re.S) for pat in DROP_PATTERNS)
                            and not re.match(r"^sttJS\('([^']+)'\);$", b[0][1].strip()))]
        if not branches:
            return []
        indent = '    ' * (depth + 2)
        # Input guards already return nil on missing/invalid input, so
        # `if (doCalc)` wrappers are unconditional in the closure —
        # translate only the doCalc branch (its else is unreachable).
        if branches and branches[0][0] == 'doCalc':
            return self.tr_stmts(branches[0][1], depth)
        if len(branches) == 1 and branches[0][0] in ('!doCalc', '!(doCalc)'):
            return []
        # `if (cond) return;` is an input guard in JS; in the closure it
        # is a guard returning nil. doCalc guards are implied by the
        # input guards, so drop those branches.
        guards, kept = [], []
        for cond, bstmts in branches:
            if cond in ('!doCalc', '!(doCalc)'):
                continue  # unreachable: input guards return nil first
            if cond is not None and len(bstmts) == 1 and bstmts[0][0] == 'stmt' and bstmts[0][1].strip() == 'return;':
                if 'doCalc' not in cond:
                    guards.append(f'{indent}guard !({self.tr_cond(cond)}) else {{ return nil }}')
                continue
            kept.append((cond, bstmts))
        if not kept:
            return guards
        branches = kept
        band_branches = []
        for cond, bstmts in branches:
            texts, pure = [], True
            for kind, t in bstmts:
                if kind != 'stmt': pure = False; break
                t = t.strip()
                m = re.match(r"^interptxt = '((?:[^'\\]|\\.)*)';$", t)
                if m: texts.append(clean_text(m.group(1).replace("\\'", "'").replace('\\\\', '\\'))); continue
                if re.match(r"^(calctxt|xmltxt|htmtxt) \+= .*;$", t, re.S): continue
                if re.match(r"^document\.getElementById\('\w+'\)\.bgColor = .*;$", t, re.S): continue
                m = re.match(r"^document\.getElementById\('rr1_\d+'\)\.innerHTML = '((?:[^'\\]|\\.)*)';$", t, re.S)
                if m: texts.append(clean_text(m.group(1).replace("\\'", "'").replace('\\\\', '\\'))); continue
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
                out.append(f'{indent}    rows.append(WatchCalcRow("Interpretation", {swift_str(text)}))')
                self.bands.append(text)
            out.append(f'{indent}}}')
            return out
        hoists_before = set(self.hoists)
        out = []
        inner_all = []
        for bi, (cond, bstmts) in enumerate(branches):
            stt = None
            if len(bstmts) == 1 and bstmts[0][0] == 'stmt':
                m = re.match(r"^sttJS\('([^']+)'\);$", bstmts[0][1].strip())
                if m and m.group(1) in self.interps:
                    stt = self.interps[m.group(1)]
            if stt is not None:
                self.bands.append(stt)
                inner = [f"{'    ' * (depth + 3)}rows.append(WatchCalcRow(\"Interpretation\", {swift_str(stt)}))"]
            else:
                inner = self.tr_stmts(bstmts, depth + 1)
            if bi == 0: head = f'{indent}if {self.tr_cond(cond)} {{'
            elif cond is not None: head = f'{indent}}} else if {self.tr_cond(cond)} {{'
            else: head = f'{indent}}} else {{'
            inner_all.append((head, inner))
        # if every branch translates to nothing (all-dropped plumbing), skip the if
        if all(not inner for _, inner in inner_all):
            for sn in list(self.hoists):
                if sn not in hoists_before: del self.hoists[sn]
            return []
        for sn in list(self.hoists):
            if sn not in hoists_before:
                out.append(f'{indent}var {sn} = {self.hoists[sn]}')
                del self.hoists[sn]
        for head, inner in inner_all:
            out.append(head)
            out.extend(inner)
        out.append(f'{indent}}}')
        return out

    def tr_stmt(self, text, depth):
        out = []
        t = ' '.join(text.split())  # normalize whitespace
        indent = '    ' * (depth + 2)
        if not t or t == ';' or t == '}': return out
        if t.startswith('if ('):
            return self.tr_if(t, depth)  # nested brace-less if
        # scored select
        m = SCORED_SELECT.match(t)
        if m:
            var, op, sel = m.group(1), m.group(2), m.group(3)
            lines, score_expr = self.tr_scored_select(var, sel, indent)
            out.extend(lines)
            sn = swift_name(var)
            is_acc = bool(re.search(rf'{re.escape(var)}\s*\+', t.split('parseFloat')[0]))
            if not is_acc and sn not in self.declared:
                depth = len(indent) // 4 - 2
                if depth > 0:
                    # Hoist a placeholder; the score binds in the guard
                    # inside the branch, then assigns here.
                    if sn not in self.hoists:
                        self.hoists[sn] = '0.0'
                    self.declared[sn] = 'var'
                    out.append(f'{indent}{sn} = {score_expr}')
                else:
                    out.append(f'{indent}let {sn} = {score_expr}')
                    self.declared[sn] = 'let'
            else:
                out.append(f'{indent}{sn} {"+=" if is_acc else "="} {score_expr}')
                if is_acc:
                    self.mark_var(sn)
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
        # output write (must precede the bare .value branch, which
        # would otherwise capture X_param as fid 'X_param')
        m = re.match(r'^(\w+)_param\.value = (.+);$', t, re.S)
        if m and m.group(1) in self.suppress_param_write and 'fixDP(' in m.group(2):
            return out  # placeholder formatting write; literal writes below still emit
        if m:
            fid, expr = m.group(1), m.group(2)
            label, unit = self.outputs.get(fid, (fid, ''))
            e = restore_ints(tr_expr(expr))
            if not e.startswith('"') and 'calcFixed(' not in e and 'String(' not in e:
                e = f'calcFixed({e})'
            suffix = f' + " {unit}"' if unit and unit not in ('[No Unit]', '') else ''
            out.append(f'{indent}rows.append(WatchCalcRow("{sanitize_label(label)}", {e}{suffix}))')
            return out
        # bare .value write: a declared output field, or a hidden
        # accumulator (cctotal.value = Score) which becomes a var.
        m = re.match(r'^(\w+)\.value = (.+);$', t, re.S)
        if m:
            fid, expr = m.group(1), m.group(2)
            if fid in self.outputs:
                label, unit = self.outputs[fid]
                e = restore_ints(tr_expr(expr))
                suffix = f' + " {unit}"' if unit and unit not in ('[No Unit]', '') else ''
                out.append(f'{indent}rows.append(WatchCalcRow("{sanitize_label(label)}", {e}{suffix}))')
            elif "'" in expr or '"' in expr:
                e = restore_ints(tr_expr(expr))
                if '"' in e and '+' in e:
                    e = self.coerce_string_expr(e)
                out.append(f'{indent}rows.append(WatchCalcRow("Result", {e}))')
            else:
                out.extend(self.tr_assign(fid, '=', expr, indent))
            return out
        # alert literal
        m = re.match(r"^alert\('((?:[^'\\]|\\.)*)'\);$", t)
        if m:
            msg = clean_text(m.group(1).replace("\\'", "'"))
            out.append(f'{indent}rows.append(WatchCalcRow("⚠️ Alert", {swift_str(msg)}))')
            return out
        # increment
        m = re.match(r'^(\w+)(\+\+|--);$', t)
        if m:
            return self.tr_assign(m.group(1), '+=' if m.group(2) == '++' else '-=', '1', indent)
        # self-assignment is a no-op (X = X) — except for output
        # fields, whose following _param fixDP write is a placeholder
        # for the literal writes in the if-chain that follows; suppress
        # that placeholder row and mark the field declared.
        m_self = re.match(r'^(?:var\s+)?([A-Za-z_]\w*)\s*=\s*\1\s*;?$', t)
        if m_self:
            fid = m_self.group(1)
            if fid in self.outputs and fid in getattr(self, 'literal_param_ids', set()):
                self.declared[fid] = 'var'
                self.suppress_param_write.add(fid)
            elif fid in self.outputs and fid not in self.declared:
                self.declared[fid] = 'var'
                out.append(f'{indent}var {fid} = 0.0')
            return out
        # assignment (with optional var; semicolon optional in braces)
        m = re.match(r'^(?:var\s+)?([A-Za-z_]\w*)\s*(=|\+=|-=|\*=|/=)\s*(.+?);?$', t, re.S)
        if m:
            return self.tr_assign(m.group(1), m.group(2), m.group(3), indent)
        raise Manual('untranslated stmt: ' + t[:80])

    def tr_outunit(self, fid, expr, depth):
        """Output written in the field's unit: JS converts (X - offset)
        / factor with the selected unit. Native renders the source
        default unit (batch-3 posture: no output-unit selector)."""
        indent = '    ' * (depth + 2)
        raw = next((o for o in self.ir['outputs'] if o['id'] == fid), None)
        if raw is None: raise Manual('outunit for unknown output: ' + fid)
        units = [u for u in raw.get('unit_options', []) if u.get('value')]
        if not units: raise Manual('outunit with no unit options: ' + fid)
        sel = next((u for u in units if u.get('selected')), units[0])
        parts = sel['value'].split('|')
        factor, offset = float(parts[0]), float(parts[1]) if len(parts) > 1 else 0.0
        if factor == 0: raise Manual('outunit zero factor: ' + fid)
        dp = 'dp' if 'dp' in self.declared else '2'
        e = restore_ints(tr_expr(expr))
        return [f'{indent}rows.append(WatchCalcRow("{sanitize_label(raw["label"])}", calcFixed(({e} - {fmt_num(offset)}) / {fmt_num(factor)}), {dp})))']

    def tr_countbox(self, array, var, depth):
        indent = '    ' * (depth + 2)
        labels = self.checkbox_arrays.get(array, [])
        if len(labels) < 2:
            raise Manual('countbox array not in IR: ' + array)
        if len(set(labels)) != len(labels):
            # Duplicate labels collapse in calcSelected's Set and would
            # undercount; fall back to positional labels.
            labels = [f'Joint {i + 1}' for i in range(len(labels))]
        self.add_field(field_line(array, sanitize_label(array.replace('_', ' ')).title(), 'multiChoice', labels))
        sn = swift_name(var)
        if sn in self.declared:
            self.mark_var(sn)
            return [f'{indent}{sn} = Double(calcSelected(inputs, "{array}").count)']
        self.declared[sn] = 'let'
        return [f'{indent}let {sn} = Double(calcSelected(inputs, "{array}").count)']

    def tr_reqnum(self, name, depth):
        indent = '    ' * (depth + 2)
        self.add_field(field_line(name, name, 'number', None))
        sn = swift_name(name)
        self.declared[sn] = 'let'
        return [f'{indent}guard let {sn} = calcNumber(inputs, "{name}") else {{ return nil }}']

    def tr_radiox(self, text, depth):
        indent = '    ' * (depth + 2)
        group, _, rest = text.partition('|')
        segments = []
        for seg in rest.split('|'):
            if '=' in seg:
                idx_s, _, a = seg.partition('=')
                segments.append((idx_s, seg))
            else:
                # continuation: idx|assigns...
                pass
        # Re-split: segments are `idx|assign,assign|idx|assign` — parse
        # by walking parts: a part without '=' starts a new idx group.
        parts = rest.split('|')
        segments = []
        cur_idx, cur_assigns = None, []
        for part in parts:
            if re.fullmatch(r'\d+', part):
                if cur_idx is not None:
                    segments.append((cur_idx, ','.join(cur_assigns)))
                cur_idx, cur_assigns = part, []
            elif '=' in part:
                cur_assigns.append(part)
        if cur_idx is not None:
            segments.append((cur_idx, ','.join(cur_assigns)))
        idx, assigns = segments[0]
        g = self.radio_groups.get(group)
        if g is None:
            raise Manual(f'radiox group not in IR: {group}')
        ir_f = g['ir']
        gid = swift_name(ir_f['id'])
        labels = [sanitize_label(o['label']) for o in ir_f.get('options', [])]
        if not labels: raise Manual('radiox group has no IR labels: ' + group)
        if g.get('radiox_emitted'):
            return []  # merged marker: emitted once below
        g['radiox_emitted'] = True
        self.add_field(field_line(gid, sanitize_label(ir_f.get('label') or gid.replace('_', ' ')).title(), 'choice', labels))
        opts_js = '[' + ', '.join(swift_str(l) for l in labels) + ']'
        out = [f'{indent}guard let {gid}Sel = inputs["{gid}"],',
               f'{indent}    let {gid}Idx = {opts_js}.firstIndex(of: {gid}Sel) else {{ return nil }}']
        # Collect per-variable values by option index.
        by_var = {}
        for idx_s, assigns_str in segments:
            for assign in assigns_str.split(','):
                var, _, val = assign.partition('=')
                by_var.setdefault(var, {})[int(idx_s)] = val
        for var, by_idx in by_var.items():
            sn = swift_name(var)
            if all(v.startswith("'S:") for v in by_idx.values()):
                def _unquote(v):
                    body = v[3:]
                    if body.endswith("'"):
                        body = body[:-1]
                    return body.replace(chr(92) + chr(39), chr(39))
                dict_js = '[' + ', '.join(
                    f'{swift_str(labels[int(i)])}: {swift_str(_unquote(v))}'
                    for i, v in sorted(by_idx.items())) + ']'
                rendered = f'{dict_js}[{gid}Sel] ?? ""'
            else:
                arr = '[' + ', '.join(fmt_num(by_idx.get(i, 0.0)) for i in range(len(labels))) + ']'
                rendered = f'{arr}[{gid}Idx]'
            if sn in self.declared:
                self.mark_var(sn)
                out.append(f'{indent}{sn} = {rendered}')
            else:
                out.append(f'{indent}let {sn} = {rendered}')
                self.declared[sn] = 'let'
        return out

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
               f'{indent}    let {sn}Ui = {json.dumps(opts, ensure_ascii=False)}.firstIndex(of: {sn}U) else {{ return nil }}',
               f'{indent}let {sn}: Double',
               f'{indent}switch {sn}Ui {{']
        for i, u in enumerate(units):
            f_, o_ = fac(u)
            out.append(f'{indent}case {i}: {sn} = {sn}Raw * {fmt_num(f_)} + {fmt_num(o_)}')
        out.append(f'{indent}default: {sn} = {sn}Raw')
        out.append(f'{indent}}}')
        self.declared[sn] = 'let'
        return out

    def mark_var(self, sn):
        if self.declared.get(sn) == 'let':
            self.declared[sn] = 'var'; self.decl_to_var.add(sn)

    def coerce_string_expr(self, e):
        """JS `+` coerces numbers to strings; Swift does not. Wrap every
        non-literal top-level operand of a `+` chain that contains a
        string literal in String(...) (valid for String operands too)."""
        if '+' not in e or '"' not in e:
            return e
        parts, depth, cur, instr = [], 0, '', None
        for ch in e:
            if instr:
                cur += ch
                if ch == instr: instr = None
                continue
            if ch in '"\'': instr = ch; cur += ch; continue
            if ch == '(': depth += 1
            elif ch == ')': depth -= 1
            if ch == '+' and depth == 0:
                parts.append(cur.strip()); cur = ''
            else: cur += ch
        parts.append(cur.strip())
        if not any(part.startswith('"') for part in parts):
            return e
        return ' + '.join(part if part.startswith('"') else f'String({part})' for part in parts)

    def tr_assign(self, var, op, expr, indent):
        sn = swift_name(var)
        e = restore_ints(tr_expr(expr))
        if '"' in e and '+' in e:
            e = self.coerce_string_expr(e)
        if op == '=' and e.startswith('calcFixed('):
            if sn in self.declared:
                # JS `X = fixDP(X, dp)` reassigns a formatted string;
                # Swift keeps X numeric (coercion is a numeric no-op)
                # and formats at display time.
                return []
            # First assignment via fixDP: declare the numeric inner
            # expression (later uses do arithmetic on it, as JS coerces).
            depth, j = 0, e.index('(')
            while j < len(e):
                if e[j] == '(': depth += 1
                elif e[j] == ')':
                    depth -= 1
                    if depth == 0: break
                j += 1
            inner = e[len('calcFixed('):j]
            # Strip the trailing `, dp` argument (top-level comma).
            d2, cut = 0, len(inner)
            for k, ch in enumerate(inner):
                if ch == '(': d2 += 1
                elif ch == ')': d2 -= 1
                elif ch == ',' and d2 == 0: cut = k; break
            self.declared[sn] = 'let'
            return [f'{indent}let {sn} = {inner[:cut].strip()}']
        if op == '=':
            if sn in self.declared:
                self.mark_var(sn)
                return [f'{indent}{sn} = {e}']
            depth = len(indent) // 4 - 2
            if depth > 0:
                # JS function-scope var first declared inside a branch:
                # hoist `var` before the enclosing if (see tr_if).
                if sn not in self.hoists:
                    self.hoists[sn] = e
                self.declared[sn] = 'var'
                return [f'{indent}{sn} = {e}']
            self.declared[sn] = 'let'
            return [f'{indent}let {sn} = {e}']
        # compound
        if sn not in self.declared:
            raise Manual('compound assign to undeclared: ' + var)
        self.mark_var(sn)
        return [f'{indent}{sn} {op} {e}']

RADIOX_RE = re.compile(
    r"if\s*\(\s*(\w+)\s*\[\s*(\d+)\s*\]\.checked\s*\)\s*\{([^}]*)\}"
)

def scan_radiox(body):
    """Replace multi-assignment radio blocks with markers. The single-
    assignment RADIO_BLOCK handles most; blocks assigning several
    variables (Sex_radio: Mult_Factor + Add_Factor) need this."""
    def rep(m):
        group, idx, inner = m.group(1), int(m.group(2)), m.group(3)
        assigns = []
        for stmt in inner.split(';'):
            mm = re.match(r'\s*(?:rbchk\s*=\s*true|\s*)$', stmt)
            if mm: continue
            mm = re.match(r"\s*(\w+)\s*=\s*(-?[\d.]+|'((?:[^'\\]|\\.)*)')\s*$", stmt)
            if not mm:
                return m.group(0)  # not a simple literal block: leave it
            if mm.group(2).startswith("'"):
                assigns.append(f"{mm.group(1)}='S:{mm.group(3)}'")
            else:
                assigns.append(f'{mm.group(1)}={mm.group(2)}')
        if len(assigns) < 2 and not any(a.startswith('') and "'S:" in a for a in assigns):
            return m.group(0)  # numeric single-assignment: RADIO_BLOCK handles it
        return f'/*RADIOX:{group}|{idx}|' + ','.join(assigns) + '*/'
    return RADIOX_RE.sub(rep, body)


def prepare_body(body):
    body = body.strip()
    if body.startswith('{'): body = body[1:]
    had_with = bool(re.search(r'with\s*\(\s*document\.\w+\s*\)\s*\{', body))
    body = re.sub(r'with\s*\(\s*document\.\w+\s*\)\s*\{', '', body)
    # The body is wrapped in { with(...) { ... } } — strip one trailing
    # brace per wrapper removed (fx bodies with a trailing extra brace
    # from the extractor used to leave an unbalanced block).
    # Strip one trailing brace per wrapper removed (outer + with).
    # The doCalc block's close is real structure parse_chain needs.
    for _ in range(2 if had_with else 1):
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
        body = preprocess_reqnum(body)
        body = COUNTBOX_RE.sub(lambda m: f'/*COUNTBOX:{m.group(3)}:{m.group(4)}*/', body)
        body = OUTUNIT_RE.sub(lambda m: f'/*OUTUNIT:{m.group(1)}:{m.group(2)}*/', body)
        body = preprocess_pulldowns(body, tp)
        body = scan_radiox(body)
        # Merge consecutive RADIOX markers for one group (all indices)
        # so string dicts / score arrays are emitted complete, once.
        while True:
            merged = re.sub(r'(/\*RADIOX:(\w+)\|(\d+)\|[^*]*?)\*/\s*(/\*RADIOX:\2\|(\d+)\|[^*]*?)\*/',
                            lambda m: f'/*RADIOX:{m.group(2)}|{m.group(3)}|{m.group(1).split("|", 2)[-1]}|{m.group(5)}|{m.group(4).split("|", 2)[-1]}*/', body)
            if merged == body:
                break
            body = merged
        body = tp.scan_radios(body)
        body = INPUT_MARKER.sub(lambda m: f'/*INPUT:{m.group(1)}*/', body)
        body = body.replace('doCalc = true;', '')
        stmts = split_statements(body)
        tp.literal_param_ids = set(re.findall(r"(\w+)_param\.value\s*=\s*['\"]", body))
        # Pre-declare vars whose first assignment lives inside an if
        # chain: JS function-scope vars must be visible across branches
        # and after the chain, which Swift branch scopes do not allow.
        predeclared = []  # (name, is_string)
        plumbing = {'unit_parts', 'param_value', 'doCalc', 'rbchk', 'dp',
                    'interptxt', 'calctxt', 'xmltxt', 'htmtxt', 'interphtm',
                    'interpxml', 'postNow', 'printing', 'currenttimeout',
                    'currentvar'}
        input_ids = {f['id'] for f in tp.ir['fields'] if f['kind'] == 'number'}
        top_assigned = set()
        assign_re = r'([A-Za-z_]\w*)\s*(?:\+=|-=|\*=|/=|=(?![=>]))\s*([\'\"]?)'
        for kind, text in stmts:
            if kind == 'if':
                for m in re.finditer(assign_re, text):
                    name = m.group(1)
                    seg_end = text.find('\n', m.start())
                    rhs = text[m.start():seg_end if seg_end >= 0 else len(text)]
                    if name not in top_assigned and name not in input_ids and name not in plumbing and all(n != name for n, _ in predeclared):
                        predeclared.append((name, ("'" in rhs or '"' in rhs)))
                        # Array-returning helpers (zScoreLN): pre-declare as [Double].
                        if re.search(r'zScoreLN\s*\(', rhs):
                            predeclared[-1] = (name, 'array')
            elif kind == 'stmt':
                for name, _quote in re.findall(assign_re, text):
                    top_assigned.add(name)
        for name, _is_str in predeclared:
            tp.declared[name] = 'var'
        computed = [f'        var {name}: [Double] = []' if is_str == 'array' else (f'        var {name} = ""' if is_str else f'        var {name} = 0.0') for name, is_str in predeclared]
        computed.extend(tp.tr_stmts(stmts, 0))
        text = '\n'.join(computed)
        # JS lookup tables (NF[i] = [...], n[i] = v) used by the formula:
        # emit Swift constants so NAME[..][..] indexing works as-is.
        tables = {}
        for m in re.finditer(r'(\w+)\[(\d+)\]\s*=\s*\[([-+\d.eE\s,]+)\];', src):
            tables.setdefault(m.group(1), {})[int(m.group(2))] = [float(x) for x in m.group(3).split(',') if x.strip()]
        for m in re.finditer(r'(\w+)\[(\d+)\]\s*=\s*(-?[\d.]+);', src):
            existing = tables.get(m.group(1))
            if existing is not None and existing and isinstance(next(iter(existing.values())), list):
                continue  # 2D table: scalar assignments belong to another shape
            tables.setdefault(m.group(1), {})[int(m.group(2))] = float(m.group(3))
        # Literal arrays: NAME = [..] / NAME = [[..], [..]]
        prelude = []
        for m in re.finditer(r'(\w+)\s*=\s*(\[\[.*?\]\]|\[[-+\d.eE\s,]+\])\s*;', src, re.S):
            name, body = m.group(1), m.group(2)
            if name in tables or not re.search(rf'\b{re.escape(name)}\b', text):
                continue
            if body.startswith('[['):
                rows = []
                for row in re.findall(r'\[([-+\d.eE\s,]+)\]', body):
                    rows.append('[' + ', '.join(fmt_num(x) for x in row.split(',') if x.strip()) + ']')
                tables[name] = None  # marker: literal 2D, handled below
                prelude.append(f'        let {name}: [[Double]] = [{", ".join(rows)}]')
            else:
                vals = ', '.join(fmt_num(x) for x in body[1:-1].split(',') if x.strip())
                prelude.append(f'        let {name}: [Double] = [{vals}]')
        for name, entries in sorted(tables.items()):
            if entries is None:
                continue  # literal array, already emitted above
            if not re.search(rf'\b{re.escape(name)}\b', text):
                continue
            if entries and isinstance(next(iter(entries.values())), list):
                width = max(len(v) for v in entries.values())
                rows = ', '.join('[' + ', '.join(fmt_num(v) for v in entries.get(i, [0.0] * width)) + ']'
                                 for i in range(max(entries) + 1))
                prelude.append(f'        let {name}: [[Double]] = [{rows}]')
            else:
                vals = ', '.join(fmt_num(entries.get(i, 0.0)) for i in range(max(entries) + 1))
                prelude.append(f'        let {name}: [Double] = [{vals}]')
        if prelude:
            computed = prelude + computed
            text = '\n'.join(computed)
        if 'unit_parts' in text or 'doCalc' in text:
            raise Manual('leaked JS plumbing in computed: unit_parts/doCalc')
        for sn in tp.decl_to_var:
            text = re.sub(rf'\blet {re.escape(sn)}\b', f'var {sn}', text, count=1)
        if tp.used_checklist:
            labels = [sanitize_label(l) for l in tp.checkbox_map.values()]
            arr = '[' + ', '.join(swift_str(l) for l in labels) + ']'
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
              'Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs2.swift',
              'Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs3.swift',
              'Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs4.swift',
              'Packages/NurseVaultCore/Sources/NurseVaultCore/CalculatorSpecs5.swift']:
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
