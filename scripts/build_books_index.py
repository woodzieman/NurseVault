#!/usr/bin/env python3
"""Build `books_index.json` for bundled PDF books (NurseVault).

The app reads this index from the `Books/` folder resource at launch
(Sources/iOS/Books/PdfBookLibrary.swift). Without it the app falls back to a
directory scan, but the index is what carries titles, authors, subjects, page
counts, and precomputed text.

Usage:
    python3 scripts/build_books_index.py <books-dir> [--with-text] [--output PATH]

<books-dir> layout (PDFs flat, or in subject subfolders — subfolder names
become each book's `subject`):

    Critical Care/
      The ACS Code Blue Handbook.pdf
      The ACS Code Blue Handbook.meta.json    <- optional per-book metadata
      The ACS Code Blue Handbook.pages.txt    <- optional precomputed text

Per-book metadata (any subset of keys; JSON object):
    {"title": "...", "author": "...", "subject": "...",
     "edition": "...", "year": "..."}
`title` defaults to the file stem; `subject` defaults to the parent folder
name (or "" for flat layouts).

--with-text  Precompute page text next to each PDF (`<stem>.pages.txt`,
             pages joined by form feed \u000C — the exact representation the
             app uses). Requires `pypdf` (pip3 install pypdf). Page counts
             also require pypdf; without it they are written as 0 and the app
             learns them from its first on-device PDFKit extraction.

Output index schema (version 1):
    {"version": 1, "entries": [
       {"id": "<sha1-12 of pdf bytes>", "title": "...", "author": "...",
        "subject": "...", "edition": "...", "year": "...",
        "relative_path": "rel/path/Book.pdf",
        "text_relative_path": "rel/path/Book.pages.txt",   # with --with-text
        "page_count": 512, "file_size": 12345678}, ...]}

`id` is the first 12 hex chars of the PDF's SHA-1 — the app uses it to key its
on-device extracted-text cache, so re-packaging a book under the same name
correctly invalidates stale caches.
"""

import argparse
import hashlib
import json
import sys
from pathlib import Path

PAGE_SEPARATOR = "\u000c"  # form feed — must match PdfBookTextStore.pageSeparator


def sha1_12(path: Path) -> str:
    digest = hashlib.sha1()
    # Plain built-in open (not Path.open): works under sandboxed Python
    # environments whose io.open hooks choke on pathlib's int-flag opener.
    with open(str(path), "rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()[:12]


def load_meta(pdf: Path) -> dict:
    # Explicit stem-based name: with_suffix() is fragile for file names
    # containing dots ("Handbook, 2nd ed.pdf" etc.).
    meta_path = pdf.with_name(pdf.stem + ".meta.json")
    if meta_path.exists():
        try:
            with open(str(meta_path), "r", encoding="utf-8") as fh:
                data = json.load(fh)
            if isinstance(data, dict):
                return {k: str(v) for k, v in data.items()}
        except (json.JSONDecodeError, OSError) as exc:
            print(f"  warning: ignoring bad metadata {meta_path.name}: {exc}", file=sys.stderr)
    return {}


def pdf_page_info(pdf: Path):
    """Returns (page_count, page_texts_or_None) using pypdf when available."""
    try:
        from pypdf import PdfReader
    except ImportError:
        return 0, None
    try:
        reader = PdfReader(str(pdf))
        pages = []
        for page in reader.pages:
            try:
                pages.append((page.extract_text() or "").strip())
            except Exception:
                pages.append("")
        return len(reader.pages), pages
    except Exception as exc:
        print(f"  warning: could not read {pdf.name} with pypdf ({exc})", file=sys.stderr)
        return 0, None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("books_dir", type=Path, help="folder containing PDF books")
    parser.add_argument("--with-text", action="store_true",
                        help="precompute <stem>.pages.txt next to each PDF (needs pypdf)")
    parser.add_argument("--output", type=Path, default=None,
                        help="index path (default: <books-dir>/books_index.json)")
    args = parser.parse_args()

    books_dir: Path = args.books_dir
    if not books_dir.is_dir():
        print(f"error: not a directory: {books_dir}", file=sys.stderr)
        return 2
    output: Path = args.output or books_dir / "books_index.json"

    pdfs = sorted(
        p for p in books_dir.rglob("*.pdf")
        if not p.name.startswith(".")
    )
    if not pdfs:
        print(f"error: no PDFs found under {books_dir}", file=sys.stderr)
        return 2

    entries = []
    for pdf in pdfs:
        rel = pdf.relative_to(books_dir).as_posix()
        meta = load_meta(pdf)
        title = meta.get("title") or pdf.stem
        # Subject: explicit metadata wins, else the parent folder name (flat
        # layout -> empty string).
        subject = meta.get("subject") or (
            "" if pdf.parent == books_dir else pdf.parent.name
        )

        page_count, page_texts = pdf_page_info(pdf)

        text_relative = None
        if args.with_text:
            if page_texts is None:
                print(f"  warning: --with-text needs pypdf; skipped text for {pdf.name}",
                      file=sys.stderr)
            else:
                text_path = pdf.with_name(pdf.stem + ".pages.txt")
                with open(str(text_path), "w", encoding="utf-8") as fh:
                    fh.write(PAGE_SEPARATOR.join(page_texts))
                text_relative = text_path.relative_to(books_dir).as_posix()
                print(f"  wrote {text_path.name} ({text_path.stat().st_size:,} bytes)")

        entries.append({
            "id": sha1_12(pdf),
            "title": title,
            "author": meta.get("author", ""),
            "subject": subject,
            "edition": meta.get("edition", ""),
            "year": meta.get("year", ""),
            "relative_path": rel,
            **({"text_relative_path": text_relative} if text_relative else {}),
            "page_count": page_count,
            "file_size": pdf.stat().st_size,
        })
        print(f"  {rel}: {title}"
              + (f" ({page_count} pages)" if page_count else " (page count unknown)"))

    # Stable, human-friendly order: subject, then title.
    entries.sort(key=lambda e: (e["subject"].lower(), e["title"].lower()))
    with open(str(output), "w", encoding="utf-8") as fh:
        fh.write(json.dumps({"version": 1, "entries": entries}, indent=2, ensure_ascii=False))
        fh.write("\n")
    print(f"\nWrote {output} — {len(entries)} book(s), "
          f"{sum(e['file_size'] for e in entries) / 1_048_576:.1f} MB total")
    return 0


if __name__ == "__main__":
    sys.exit(main())
