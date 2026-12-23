import os, re, json
OUT = ".ocr_out"
HDR_A = re.compile(r'^\s*(\d{1,4})\s+([A-Za-z][A-Za-z\-]{2,30})\s*$')          # "84 abematizol"
HDR_B = re.compile(r'^\s*([A-Za-z][A-Za-z\-]{2,30})\s+(\d{1,4})\s*$')           # "abiraterone 85"
BRAND = re.compile(r'^\s*[a-z\-]+\s*\(([^)]{4,40})\)\s*([A-Z][A-Za-z0-9\-,&/ ]{2,40}),?')
inv = {}
for fn in sorted(os.listdir(OUT)):
    if not fn.endswith('.txt'): continue
    lines = open(os.path.join(OUT, fn), encoding='utf-8', errors='replace').read().splitlines()
    hits = []
    for i, l in enumerate(lines):
        m = HDR_A.match(l) or HDR_B.match(l)
        if not m: continue
        g1, g2 = m.groups()
        page, tok = (g1, g2) if g1 and g1.isdigit() else (g2, g1)
        tok = tok.strip().lower()
        if tok in ('classifications','class','page','contents','index','notes','references','review','of','and','the'): continue
        if len(tok) < 3: continue
        brand = ''
        for j in (i+1, i+2):
            if j < len(lines):
                mb = BRAND.match(lines[j])
                if mb: brand = mb.group(2).strip(); break
        hits.append({'page': int(page), 'drug': tok, 'brand': brand, 'line': i})
    if hits: inv[fn.rsplit('.',1)[0]] = hits
json.dump(inv, open('.ocr_inventory.json','w'), indent=1)
drugs = {}
for img, hits in inv.items():
    for h in hits: drugs.setdefault(h['drug'], []).append((h['page'], img, h['brand']))
print(f"images with headers: {len(inv)}; distinct drug tokens: {len(drugs)}")
# compare with existing folders
existing = set()
for d in os.listdir('DrugInfo'):
    if ' and ' in d: existing.add(d.split(' and ')[0].lower())
    else: existing.add(d.lower())
new = {k:v for k,v in drugs.items() if k not in existing}
print(f"NEW drugs (not in DrugInfo): {len(new)}")
for k in sorted(new)[:60]: print("  ", k, "| pages:", sorted(p for p,_,_ in new[k])[:6], "| brands:", {b for _,_,b in new[k] if b})
