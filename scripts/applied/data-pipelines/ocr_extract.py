import json, os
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

MARKERS = ('classification','indications','action','pharmacokinetics','nursing implications','contraindications','evaluation/desired')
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

out, partial = {}, []
for folder, pgset in tok_pages.items():
    pgset = sorted(pgset)
    best, cur = [], [pgset[0]]
    for p in pgset[1:]:
        if p == cur[-1]+1: cur.append(p)
        else:
            if len(cur) > len(best): best = cur
            cur = [p]
    if len(cur) > len(best): best = cur
    text, ok = [], True
    for p in best:
        img, body = pages.get(p, (None, []))
        joined = '\n'.join(body)
        if sum(1 for m in MARKERS if m in joined.lower()) < 2:
            ok = False; break
        text.append(joined)
    if ok and text: out[folder] = {'pages': best, 'text': '\n'.join(text)}
    else: partial.append(folder)

print(f"folders with extractable clean monograph text: {len(out)}")
print(f"skipped (gap/structure guard): {len(partial)}")
for f in partial[:20]: print("   skip:", f, sorted(tok_pages[f])[:8])
src = {'davis':0,'merck':0,'other':0}
for f in out:
    t = open(f'DrugInfo/{f}/drug-information.txt', encoding='utf-8', errors='replace').read(400)
    src['davis' if 'Davis' in t else 'merck' if 'Merck' in t else 'other'] += 1
print("source mix of extractable targets:", src)
json.dump(out, open('.ocr_extracted.json','w'), indent=1)
