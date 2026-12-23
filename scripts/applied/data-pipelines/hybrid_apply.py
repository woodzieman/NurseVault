import json, os
plan = json.load(open('.hybrid_plan.json'))
applied, failed = [], []
for p in plan:
    body = p['body'].strip()
    low = body.lower()
    if len(body) < 800 or ('classification' not in low and 'therapeutic:' not in low):
        failed.append((p['folder'], 'post-guard')); continue
    cp = f"DrugInfo/{p['folder']}/drug-information.txt"
    old = open(cp, encoding='utf-8', errors='replace').read()
    hdr = []
    for l in old.split('\n'):
        if l.startswith('===') or l.startswith('Source:') or l.startswith('Retrieved:'): hdr.append(l)
        else: break
    new = '\n'.join(hdr) + '\n\n' + body + '\n'
    open(cp, 'w', encoding='utf-8').write(new)
    applied.append((p['folder'], p['pages'], len(old.encode()), len(new.encode())))
print(f"APPLIED {len(applied)} | failed {len(failed)}")
for f in failed: print("  fail", f)
json.dump(applied, open('.hybrid_applied.json','w'), indent=1)
print("--- first 20:")
for f, pg, o, n in applied[:20]: print(f"   {f[:44]:44} pages {[x[0] for x in pg][:4]} {o}->{n} B")
