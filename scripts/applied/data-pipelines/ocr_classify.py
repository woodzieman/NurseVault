import json, os, re, difflib
inv = json.load(open('.ocr_inventory.json'))
drugs = {}
for img, hits in inv.items():
    for h in hits: drugs.setdefault(h['drug'], []).append((h['page'], img, h['brand']))
existing = {}
for d in os.listdir('DrugInfo'):
    g = d.split(' and ')[0] if ' and ' in d else d
    existing.setdefault(g.lower(), []).append(d)
CLASS = re.compile(r'^(anti|hyper|hypо)?[a-z]+$')
class_words = set("""aminoglycosides antianginals antiarrhythmics antiasthmatics anticholinergics anticoagulants
anticonvulsants antidepressants antidiabetics antidiarrheals antiemetics antifungals antihistamines
antihypertensives antineoplastics antipsychotics antiretrovirals antirheumatics antituberculars antivirals
immunosuppressants diuretics hormones analgesics antibiotics antidepressants anesthetics anticoagulant
beta-blockers calcium-channel-blockers cephalosporins cholinergics corticosteroids decongestants
diuretic-thiazide ganglionic-blockers gi-antiinfectives hematinics hematins laxatives lipids
mast-cells-stabilizers mineralocorticoids muscarinic-antagonists narcotics nsaid-opioids narcotics-ophthalmics
ophthalmics oxytocics parasympathomimetics peripheral-vasodilators phenothiazines platelet-inhibitors
prostaglandin-inhibitors protease-inhibitors sympathomimetics sympatholytics systemic-antiinfectives
thyroid-antithyroid topicals-antiinfectives tricyclics vasodilators vitamins anticoags""".split())
junk = set("""ability absent action administer after ane ate ation capsules days dden duration eae ewi fore
hydrochloride fumarate calcium corticosteroid and the of to in""".split())
exact, misread, newc, noise = {}, {}, {}, {}
for tok, occ in drugs.items():
    if tok in existing: exact[tok] = occ; continue
    if tok in class_words or tok in junk or len(tok) < 4: noise[tok] = occ; continue
    m = difflib.get_close_matches(tok, existing.keys(), n=1, cutoff=0.75)
    if m: misread[tok] = (m[0], occ); continue
    # drug-like suffix?
    if re.search(r'(mab|nib|olol|il|ine|tin|ex|zole|cillin|mycin|oxacin|pril|sartan|statin|pine|dipine|azole|vir|tegravir|ide|one|ate|ol)$', tok) and not tok.endswith('s'):
        newc[tok] = occ
    else:
        noise[tok] = occ
print(f"exact existing: {len(exact)} | misread->existing: {len(misread)} | candidate NEW: {len(newc)} | noise/class: {len(noise)}")
print("\n--- misreads (token -> existing):")
for t,(m,_) in sorted(misread.items()): print(f"   {t} -> {m}")
print("\n--- candidate NEW drugs:")
for t,occ in sorted(newc.items()):
    pages = sorted(p for p,_,_ in occ)
    brands = sorted({b for _,_,b in occ if b})
    print(f"   {t} | pages {pages} | brands {brands}")
json.dump({'exact':{k:v for k,v in exact.items()}, 'misread':{k:[v[0],v[1]] for k,v in misread.items()}, 'new':newc, 'noise':noise}, open('.ocr_classified.json','w'), indent=1)
