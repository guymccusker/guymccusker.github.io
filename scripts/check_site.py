#!/usr/bin/env python3
"""
check_site.py

Lightweight post-build verification for the generated HTML in public/.
Checks that expected pages exist, look like valid HTML5 with a single <h1>
and no empty <p></p> tags, and that all local links/assets resolve inside
the output directory.
"""

import os
import sys
from html.parser import HTMLParser
from urllib.parse import unquote, urlparse


class PageInspector(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.h1_count = 0
        self.links = []
        self.empty_paragraphs = 0
        self._in_p = False
        self._p_has_content = False

    def handle_starttag(self, tag, attrs):
        attr_map = dict(attrs)
        if tag == "h1":
            self.h1_count += 1
        if tag == "p":
            if self._in_p and not self._p_has_content:
                self.empty_paragraphs += 1
            self._in_p = True
            self._p_has_content = False
        elif self._in_p and tag not in ("br", "wbr"):
            self._p_has_content = True

        for attr in ("href", "src"):
            if attr in attr_map and attr_map[attr]:
                self.links.append((tag, attr, attr_map[attr]))

    def handle_endtag(self, tag):
        if tag == "p" and self._in_p:
            if not self._p_has_content:
                self.empty_paragraphs += 1
            self._in_p = False

    def handle_data(self, data):
        if self._in_p and data.strip():
            self._p_has_content = True


def is_local_ref(url):
    parsed = urlparse(url)
    if parsed.scheme or parsed.netloc:
        return False
    if url.startswith("#"):
        return False
    return True


def resolve_local_target(public_dir, page_path, ref):
    path_part = unquote(urlparse(ref).path)
    if not path_part:
        return page_path
    if path_part.startswith("/"):
        candidate = os.path.join(public_dir, path_part.lstrip("/"))
    else:
        candidate = os.path.normpath(os.path.join(os.path.dirname(page_path), path_part))
    if os.path.isdir(candidate):
        candidate = os.path.join(candidate, "index.html")
    return candidate


def check_site(public_dir):
    errors = []
    public_dir = os.path.abspath(public_dir)

    for required in ("index.html", "publications.html"):
        req_path = os.path.join(public_dir, required)
        if not os.path.isfile(req_path):
            errors.append(f"Missing required page: {required}")

    for root, dirs, files in os.walk(public_dir):
        # Skip pre-existing reveal.js decks under talks/; validate org-published pages.
        rel_root = os.path.relpath(root, public_dir)
        if rel_root == "talks" or rel_root.startswith("talks" + os.sep):
            continue

        for name in sorted(files):
            if not name.endswith(".html"):
                continue
            page_path = os.path.join(root, name)
            rel_page = os.path.relpath(page_path, public_dir)

            with open(page_path, "r", encoding="utf-8", errors="replace") as f:
                content = f.read()

            if "<!doctype html>" not in content[:256].lower():
                errors.append(f"{rel_page}: missing HTML5 <!DOCTYPE html>")

            inspector = PageInspector()
            inspector.feed(content)

            if inspector.h1_count != 1:
                errors.append(
                    f"{rel_page}: expected 1 <h1>, found {inspector.h1_count}"
                )
            if inspector.empty_paragraphs:
                errors.append(
                    f"{rel_page}: found {inspector.empty_paragraphs} empty <p></p>"
                )

            for _tag, _attr, ref in inspector.links:
                if not is_local_ref(ref):
                    continue
                target = resolve_local_target(public_dir, page_path, ref)
                if not target.startswith(public_dir + os.sep) and target != public_dir:
                    errors.append(f"{rel_page}: link escapes public/: {ref}")
                elif not os.path.exists(target):
                    errors.append(f"{rel_page}: broken local reference: {ref}")

    return errors


def main():
    public_dir = sys.argv[1] if len(sys.argv) > 1 else "public"
    errors = check_site(public_dir)
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        sys.exit(1)
    print(f"Site checks passed for {public_dir}")


if __name__ == "__main__":
    main()
