import json, os, re
inv = json.load(open('.ocr_inventory.json'))
cls = json.load(open('.ocr_classified.json'))
folders = sorted(os.listdir('DrugInfo'))
def folder_for(token):
    for d in folders:
        g = d.split(' and ')[0] if ' and ' in d else d
        if g.lower() == token: return d
    return None
tok2folder = {}
for tok in cls['exact']:
    f = folder_for(tok)
    if f: tok2folder[tok] = f
for tok in cls['misread']:
    f = folder_for(cls['misread'][tok][0])
    if f: tok2folder[tok] = f
tok2folder['dexlanso'] = 'Dexlansoprazole and Dexilant'

MARK = ('classification','indications','action','pharmacokinetics','nursing implications','contraindications','evaluation/desired','time/action','route onset')
pages = {}
for fn in sorted(os.listdir('.ocr_out')):
    if not fn.endswith('.txt'): continue
    img = fn.rsplit('.',1)[0]
    lines = open(os.path.join('.ocr_out',fn), encoding='utf-8', errors='replace').read().splitlines()
    bounds = sorted([(h['line'], h['page']) for h in inv.get(img, [])])
    for k,(ln,pg) in enumerate(bounds):
        end = bounds[k+1][0] if k+1 < len(bounds) else len(lines)
        body = lines[ln+1:end]
        if pg not in pages or len('\n'.join(body)) > len('\n'.join(pages[pg][1])):
            pages[pg] = (img, body)

tok_pages = {}
for tok, folder in tok2folder.items():
    occ = cls['exact'].get(tok) or cls['misread'].get(tok, [None, []])[1]
    for p, _, _ in occ:
        tok_pages.setdefault(folder, set()).add(p)

plan, skip = [], []
for folder, pgset in sorted(tok_pages.items()):
    cp = f'DrugInfo/{folder}/drug-information.txt'
    cur = open(cp, encoding='utf-8', errors='replace').read()
    is_davis = 'Davis' in cur[:400]
    pgset = sorted(pgset)
    best, run = [], [pgset[0]]
    for p in pgset[1:]:
        if p == run[-1]+1: run.append(p)
        else:
            if len(run) > len(best): best = run
            run = [p]
    if len(run) > len(best): best = run
    bodies = []
    for p in best:
        img, body = pages.get(p, (None, []))
        bodies.append('\n'.join(body))
    joined = '\n'.join(bodies)
    head = '\n'.join(bodies[0].splitlines()[:60]).lower() if bodies else ''
    opens = any(m in head for m in ('classification','indications','action'))
    markers = sum(1 for m in MARK if m in joined.lower())
    if not is_davis: skip.append((folder,'merck-sourced',best)); continue
    if not opens: skip.append((folder,'cluster-starts-mid-monograph',best)); continue
    if markers < 2 or len(joined) < 800: skip.append((folder,'structure-guard',best)); continue
    plan.append({'folder': folder, 'pages': best, 'text': joined, 'old_bytes': len(cur.encode())})
print(f"REPLACE plan: {len(plan)} | skipped: {len(skip)}")
for f, why, pg in skip: print(f"   skip {f[:45]:45} {why:32} pages {pg[:5]}")
for p in plan[:10]: print(f"   repl {p['folder'][:45]:45} pages {p['pages']} {p['old_bytes']} -> {len(p['text'].encode())} B")
json.dump(plan, open('.ocr_plan.json','w'), indent=1)
