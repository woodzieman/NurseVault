import os, re, subprocess, sys, json
SRC = "/Users/josephwoods/CZURImagePlusDoc/2026_11_05_16_22_37"
OUT = ".ocr_out"
imgs = sorted(f for f in os.listdir(SRC) if f.lower().endswith(('.jpg','.jpeg','.png')))
todo = [f for f in imgs if not os.path.exists(os.path.join(OUT, f.rsplit('.',1)[0]+'.txt'))]
print(f"{len(todo)} images to OCR", flush=True)
HDR = re.compile(r'^\s*(\d{1,4})\s+([a-z][a-z\-]{2,25})\s*$|^\s*([a-z][a-z\-]{2,25})\s+(\d{1,4})\s*$')
for i, f in enumerate(todo):
    txt_path = os.path.join(OUT, f.rsplit('.',1)[0]+'.txt')
    try:
        r = subprocess.run(["tesseract", os.path.join(SRC,f), txt_path.rsplit('.',1)[0],
                            "--psm","3","-l","eng"], capture_output=True, timeout=120)
    except subprocess.TimeoutExpired:
        print(f"TIMEOUT {f}", flush=True); continue
    if i % 25 == 0: print(f"[{i}/{len(todo)}] {f}", flush=True)
print("DONE", flush=True)
