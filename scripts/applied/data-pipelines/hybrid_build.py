import os, re, json, difflib
SRC_ORDER = sorted(f for f in os.listdir('.ocr_out') if f.endswith('.txt'))
HDR_A = re.compile(r'^\s*(\d{1,4})\s+([A-Za-z][A-Za-z\-]{2,30})\s*$')
HDR_B = re.compile(r'^\s*([A-Za-z][A-Za-z\-]{2,30})\s+(\d{1,4})\s*$')
CLASSY = set("""pharmacogenomics antianginals antiarrhythmics antiasthmatics anticholinergics anticoagulants
anticonvulsants antidepressants antidiabetics antidiarrheals antiemetics antifungals antihistamines
antihypertensives antineoplastics antipsychotics antiretrovirals antirheumatics antituberculars antivirals
immunosuppressants diuretics hormones laxatives analgesics anti-infectives corticosteroids thrombolytics
aminoglycosides calcium-channel-blockers""".split())
# page sequence: (order_idx, half, page_num_or_None, token, header_line, body_lines)
seq = []
for oi, fn in enumerate(SRC_ORDER):
    stem = fn.rsplit('.',1)[0]
    lines = open(f'.ocr_out/{fn}', encoding='utf-8', errors='replace').read().splitlines()
    hdrs = []
    for i, l in enumerate(lines):
        m = HDR_A.match(l) or HDR_B.match(l)
        if not m: continue
        g1, g2 = m.groups()
        if g1 and g1.isdigit(): pg, tok = int(g1), g2.lower()
        else: pg, tok = int(g2), g1.lower()
        if len(tok) < 3: continue
        hdrs.append((i, pg, tok))
    # dedupe: keep first header per (half-ish) — a spread has left then right header in line order
    for k, (ln, pg, tok) in enumerate(hdrs):
        end = hdrs[k+1][0] if k+1 < len(hdrs) else len(lines)
        seq.append({'oi': oi, 'stem': stem, 'half': k, 'page': pg, 'tok': tok, 'line': ln,
                    'body': '\n'.join(lines[ln+1:end])})
print("pages in sequence:", len(seq))

def contig(p1, p2):
    if p1 is None or p2 is None: return None   # unknown
    if p2 == p1 + 1: return True
    s1, s2 = str(p1+1), str(p2)
    if len(s1) == len(s2) and sum(a!=b for a,b in zip(s1,s2)) == 1: return True  # one-digit misread
    return False

runs = []
cur = None
for p in seq:
    if cur is None:
        cur = {'tok': p['tok'], 'pages': [p], 'start_oi': p['oi']}
        continue
    last = cur['pages'][-1]
    same = difflib.SequenceMatcher(None, p['tok'], cur['tok']).ratio() >= 0.8 or p['tok'] in cur['tok'] or cur['tok'] in p['tok']
    c = contig(last['page'], p['page'])
    if same and c is not False:
        cur['pages'].append(p)
    else:
        runs.append(cur); cur = {'tok': p['tok'], 'pages': [p], 'start_oi': p['oi']}
if cur: runs.append(cur)
print("runs:", len(runs))
json.dump([{ 'tok': r['tok'], 'n': len(r['pages']),
              'pages': [(x['page'], x['stem'], x['half']) for x in r['pages']],
              'first_line': r['pages'][0]['line'],
              'body_head': r['pages'][0]['body'][:200]} for r in runs],
          open('.hybrid_runs.json','w'), indent=1)
import collections
print("run size hist:", dict(sorted(collections.Counter(len(r['pages']) for r in runs).items())))
for r in runs[:12]:
    print(f"  {r['tok'][:16]:16} n={len(r['pages'])} pages={[x['page'] for x in r['pages']][:6]}")
