import os, re, subprocess
from PIL import Image
SRC = "/Users/josephwoods/CZURImagePlusDoc/2026_11_05_16_22_37"
OUT = ".ocr_out2"
os.makedirs(OUT, exist_ok=True)
imgs = sorted(f for f in os.listdir(SRC) if f.lower().endswith(('.jpg','.jpeg','.png')))
todo = [f for f in imgs if not os.path.exists(os.path.join(OUT, f.rsplit('.',1)[0]+'.txt'))]
print(f"{len(todo)} images", flush=True)
for i, f in enumerate(todo):
    src = os.path.join(SRC, f)
    stem = f.rsplit('.',1)[0]
    try:
        im = Image.open(src)
        W, H = im.size
        halves = []
        if re.search(r'_(1|2)\.jpe?g$', f, re.I):
            halves = [(src, None)]                      # already single page
        else:
            # spread photo: crop left/right halves with margin for the gutter
            for x0, x1 in ((0, W//2), (W//2, W)):
                tmp = os.path.join(OUT, f"{stem}_x{x0}.jpg")
                im.crop((x0, 0, x1, H)).save(tmp, quality=92)
                halves.append((tmp, None))
        for hp, _ in halves:
            outp = os.path.join(OUT, f"{stem}_{'L' if hp.endswith(f'x0.jpg') else 'R'}")
            subprocess.run(["tesseract", hp, outp, "--psm","3","-l","eng"],
                           capture_output=True, timeout=180)
            for suf in ("_x0.jpg", "_x2"):
                pass
        # normalize names: mark L/R from width position
        for p in os.listdir(OUT):
            pass
    except Exception as e:
        print("ERR", f, e, flush=True)
    if i % 25 == 0: print(f"[{i}/{len(todo)}] {f}", flush=True)
print("DONE", flush=True)
