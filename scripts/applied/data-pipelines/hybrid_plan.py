import os, re, json, difflib
runs = json.load(open('.hybrid_runs.json'))
# rebuild seq with bodies from .ocr_out (rerun light): recompute bodies per page tuple
import importlib.util
folders = sorted(os.listdir('DrugInfo'))
def folder_for(tok):
    hits = [d for d in folders if (d.split(' and ')[0] if ' and ' in d else d).lower() == tok]
    return hits[0] if len(hits) == 1 else None
MISREAD = {'azathloprine':'azathioprine','busplrone':'buspirone','clonlidine':'clonidine','clsplatin':'cisplatin',
 'cyclosporinet':'cyclosporine','darbepoetin':'darbepoetin alfa','diclofenact':'diclofenac','diltlazem':'diltiazem',
 'efaviren':'efavirenz','hydroxychloroguine':'hydroxychloroquine','ketorolact':'ketorolac','loperidone':'iloperidone',
 'medroxyprogesteronet':'medroxyprogesterone','paricitinib':'baricitinib','qabapentin':'gabapentin',
 'qguanfacine':'guanfacine','qlipizide':'glipizide','qranisetron':'granisetron','dexlanso':'dexlansoprazole',
 'ado-trastuzumab':'trastuzumab','lanthanum':'lanthanum'}
def resolve(tok):
    f = folder_for(tok)
    if f: return f
    if tok in MISREAD: return folder_for(MISREAD[tok])
    m = difflib.get_close_matches(tok, [ (d.split(' and ')[0] if ' and ' in d else d).lower() for d in folders], n=1, cutoff=0.85)
    if m:
        hits = [d for d in folders if (d.split(' and ')[0] if ' and ' in d else d).lower() == m[0]]
        if len(hits) == 1: return hits[0]
    return None
# page bodies: re-read ocr_out and slice
seq = []
SRC_ORDER = sorted(f for f in os.listdir('.ocr_out') if f.endswith('.txt'))
HDR_A = re.compile(r'^\s*(\d{1,4})\s+([A-Za-z][A-Za-z\-]{2,30})\s*$')
HDR_B = re.compile(r'^\s*([A-Za-z][A-Za-z\-]{2,30})\s+(\d{1,4})\s*$')
for oi, fn in enumerate(SRC_ORDER):
    lines = open(f'.ocr_out/{fn}', encoding='utf-8', errors='replace').read().splitlines()
    hdrs = []
    for i, l in enumerate(lines):
        m = HDR_A.match(l) or HDR_B.match(l)
        if not m: continue
        g1, g2 = m.groups()
        pg, tok = (int(g1), g2.lower()) if (g1 and g1.isdigit()) else (int(g2), g1.lower())
        if len(tok) >= 3: hdrs.append((i, pg, tok))
    # orphan-block attribution: single deep header => lines before it are the
    # left page's body (its header was missed); attach to previous seq page
    if len(hdrs) == 1 and hdrs[0][0] > 15:
        block = '\n'.join(lines[:hdrs[0][0]])
        bl = block[:400].lower()
        if not any(m in bl for m in ('classification', 'indications', 'action')) and seq:
            seq[-1]['body'] += '\n' + block
    prev_ok = None
    for k, (ln, pg, tok) in enumerate(hdrs):
        end = hdrs[k+1][0] if k+1 < len(hdrs) else len(lines)
        body = '\n'.join(lines[ln+1:end])
        if seq and prev_ok is not None:
            exp = prev_ok + 1 + 2*k   # book order: this half's expected page
            if pg == exp: pass
            elif len(str(pg)) == len(str(exp)) and sum(a!=b for a,b in zip(str(pg),str(exp))) == 1:
                pg = exp              # one-digit misread: calibrate
            elif pg * 2 < prev_ok or pg > prev_ok * 2 + 4:
                seq[-1]['body'] += '\n' + body   # phantom header: keep text
                continue
        seq.append({'oi': oi, 'stem': fn.rsplit('.',1)[0], 'half': k, 'page': pg, 'tok': tok, 'body': body})
        prev_ok = pg
def dedupe(rs):
    best = {}
    order = []
    for r in rs:
        key = (r['page'], r['tok'])
        if key not in best: best[key] = r; order.append(key)
        elif len(r['body']) > len(best[key]['body']): best[key] = r
    return [best[k] for k in order]
def contig(p1, p2):
    if p1 is None or p2 is None: return None
    if p2 == p1+1: return True
    s1, s2 = str(p1+1), str(p2)
    return len(s1)==len(s2) and sum(a!=b for a,b in zip(s1,s2))==1
seq = dedupe(seq)
for i, p in enumerate(seq): p['pos'] = i
seqruns, cur = [], None
for p in seq:
    if cur is None: cur = {'tok': p['tok'], 'pages': [p]}; continue
    same = difflib.SequenceMatcher(None, p['tok'], cur['tok']).ratio() >= 0.8
    if same: cur['pages'].append(p)
    else: seqruns.append(cur); cur = {'tok': p['tok'], 'pages': [p]}
if cur: seqruns.append(cur)

def heads(text):
    h = set()
    for pat in ('classification','indications','action','pharmacokinetics','contraindications',
                'nursing implications','evaluation','routes/dosage','route/dose','availability','lab test'):
        if pat in text.lower(): h.add(pat)
    return h
plan, rejected = [], []
for r in seqruns:
    fol = resolve(r['tok'])
    if not fol: rejected.append((r['tok'], 'no folder', len(r['pages']))); continue
    nxt = None
    idx = r['pages'][-1]['pos']
    if idx+1 < len(seq):
        nt = seq[idx+1]['tok']
        if difflib.SequenceMatcher(None, nt, r['tok']).ratio() >= 0.8:
            rejected.append((fol, 'end-guard same-drug next page', len(r['pages']))); continue
    body = '\n'.join(p['body'] for p in r['pages'])
    headlow = r['pages'][0]['body'][:300].lower()
    if not any(m in headlow for m in ('classification','indications','action','therapeutic:')):
        rejected.append((fol, 'start-guard', len(r['pages']))); continue
    cp = f'DrugInfo/{fol}/drug-information.txt'
    old = open(cp, encoding='utf-8', errors='replace').read()
    if 'Davis' not in old[:400]:
        rejected.append((fol, 'merck-sourced', len(r['pages']))); continue
    oldbody = old.split('\n',3)[-1] if old.startswith('===') else old
    missing = heads(oldbody) - heads(body)
    if missing and len(missing) > 1:
        rejected.append((fol, f'would drop sections {sorted(missing)}', len(r['pages']))); continue
    plan.append({'folder': fol, 'tok': r['tok'], 'pages': [(p['page'], p['stem'], p['half']) for p in r['pages']],
                 'body': body, 'old_bytes': len(old.encode()), 'new_bytes': len(body.encode())})
print(f"PLAN: {len(plan)} replacements | rejected: {len(rejected)}")
import collections
print("reject reasons:", dict(collections.Counter(why.split()[0] for _,why,_ in rejected)))
for f, why, n in rejected[:25]: print(f"   rej {f[:40]:40} {why}")
for p in plan[:10]: print(f"   plan {p['folder'][:40]:40} pages {p['pages'][:4]} {p['old_bytes']} -> {p['new_bytes']}")
json.dump(plan, open('.hybrid_plan.json','w'), indent=1)
json.dump(rejected, open('.hybrid_rejected.json','w'), indent=1)
