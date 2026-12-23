import json, os, re, difflib, sys
inv = json.load(open('.ocr_inventory.json'))
plan = json.load(open('.ocr_plan.json'))
cls = json.load(open('.ocr_classified.json'))
# page -> set of drug tokens detected
pg2tok = {}
for img, hits in inv.items():
    for h in hits: pg2tok.setdefault(h['page'], set()).add(h['drug'])
def same_drug(t1, t2):
    if t1 == t2: return True
    return difflib.SequenceMatcher(None, t1, t2).ratio() >= 0.8
def drug_tokens_of(folder):
    g = folder.split(' and ')[0].lower()
    return {t for t in pg2tok_tokens if g == t} 
# map folder -> token set from classification
folder_toks = {}
for tok in list(cls['exact']) + list(cls['misread']):
    f = None
    for d in os.listdir('DrugInfo'):
        g = d.split(' and ')[0] if ' and ' in d else d
        if g.lower() == tok: f = d; break
    if f is None and tok in cls['misread']:
        m = cls['misread'][tok][0]
        for d in os.listdir('DrugInfo'):
            g = d.split(' and ')[0] if ' and ' in d else d
            if g.lower() == m: f = d; break
    if tok == 'dexlanso': f = 'Dexlansoprazole and Dexilant'
    if f: folder_toks.setdefault(f, set()).add(tok)

applied, skipped = [], []
for p in plan:
    folder, pages = p['folder'], p['pages']
    toks = folder_toks.get(folder, set())
    b = pages[-1]
    nxt = pg2tok.get(b+1, set())
    complete = bool(nxt) and not any(same_drug(t, x) for t in toks for x in nxt)
    if not complete:
        skipped.append((folder, f'next page {b+1} not a foreign header ({sorted(nxt)[:2]})')); continue
    cp = f'DrugInfo/{folder}/drug-information.txt'
    old = open(cp, encoding='utf-8', errors='replace').read()
    lines = old.split('\n')
    # keep house header: leading === line + Source line(s) before first blank
    hdr, i = [], 0
    while i < len(lines) and (lines[i].startswith('===') or lines[i].startswith('Source:') or lines[i].startswith('Retrieved:')):
        hdr.append(lines[i]); i += 1
    new_body = p['text'].strip()
    body = '\n'.join(hdr) + '\n\n' + new_body + '\n'
    open(cp, 'w', encoding='utf-8').write(body)
    applied.append((folder, pages, len(old.encode()), len(body.encode())))
print(f"APPLIED: {len(applied)} | skipped: {len(skipped)}")
for f, why in skipped: print(f"   skip {f[:50]:50} {why}")
print("--- applied sample:")
for f, pg, o, n in applied[:12]: print(f"   {f[:48]:48} pages {pg} {o} -> {n} B")
json.dump(applied, open('.ocr_applied.json','w'), indent=1)
