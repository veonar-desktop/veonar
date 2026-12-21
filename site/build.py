#!/usr/bin/env python3
"""Builds veonar.io: the front page (site/index.html), and docs/ and ROADMAP.md as pages,
made by mdBook.

  site/build.py [FOLDER]     default: build/site, replaced if this script made it before

Needs mdbook. docs/ stays as it is: the changes for the website are made in a copy. Stops if a
page isn't on the start page (docs/README.md), or if a link in the result leads nowhere.
"""
import re
import shutil
import subprocess
import sys
import tempfile
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

REPO = Path(__file__).resolve().parent.parent
SITE, DOCS = REPO / "site", REPO / "docs"
SOURCE = "https://git.flouda.net/veonar/veonar/src/branch/main/"
MADE_HERE = ".made-by-site-build"    # so that no other folder is ever replaced
LINK = re.compile(r"\]\(([^)\s]+)\)")


def summary():
    """mdBook's list of pages, from the tables in docs/README.md"""
    out, listed = ["# Summary", "", "[Documentation](README.md)"], {"README.md"}
    for line in (DOCS / "README.md").read_text().splitlines():
        if line.startswith("## "):
            out += ["", "# " + line[3:], ""]
        elif match := re.match(r"\| \[([^\]]+)\]\(([\w-]+\.md)\) \|", line):
            out.append(f"- [{match[1]}]({match[2]})")
            listed.add(match[2])
    pages = {page.name for page in DOCS.glob("*.md")}
    if gone := listed - pages:    # mdBook would make empty pages for them
        sys.exit(f"FAILED: on the start page docs/README.md, but not in docs/: {', '.join(sorted(gone))}")
    forgotten = pages - listed
    if forgotten:
        sys.exit(f"FAILED: not on the start page docs/README.md: {', '.join(sorted(forgotten))}")
    out += ["", "# The project", "", "- [Roadmap](roadmap.md)"]
    return "\n".join(out) + "\n"


def for_the_website(text):
    """Links out of docs/ lead to the source code: those files aren't on the website, except
    the roadmap"""
    def link(match):
        target = match[1]
        if target == "../ROADMAP.md":
            return "](roadmap.md)"
        return f"]({SOURCE}{target[3:]})" if target.startswith("../") else match[0]
    return LINK.sub(link, text)


def roadmap():
    """ROADMAP.md as if it were in docs/"""
    def link(match):
        target = match[1]
        if urlsplit(target).scheme or target.startswith("#"):
            return match[0]
        return f"]({target[5:]})" if target.startswith("docs/") else f"](../{target})"
    return for_the_website(LINK.sub(link, (REPO / "ROADMAP.md").read_text()))


def top_bar(out):
    """The name in mdBook's top bar leads to the front page, and its GitHub symbol, which can't
    be right here, becomes words"""
    for path in out.glob("*.html"):
        if path.name == "toc.html":    # only the list at the side
            continue
        page, names = re.subn(r'(<h1 class="menu-title">)Veonar(</h1>)',
                              r'\1<a href="/"><img src="/veonar.svg" alt="" width="24" height="24">Veonar</a>\2',
                              path.read_text())
        page, sources = re.subn(r'(<a href="[^"]+") title="Git repository"[^>]*>.*?</a>',
                                r'\1 class="source">Source code</a>', page, flags=re.S)
        if (names, sources) != (1, 1):
            sys.exit(f"FAILED: mdBook's top bar looks different now in {path.name}: change top_bar()")
        path.write_text(page)


def build_docs(work, out):
    shutil.copytree(SITE / "book", work, dirs_exist_ok=True)
    (work / "theme").mkdir(exist_ok=True)
    shutil.copy(REPO / "theme/logo/veonar.svg", work / "theme/favicon.svg")
    (work / "docs").mkdir()
    for page in DOCS.glob("*.md"):
        (work / "docs" / page.name).write_text(for_the_website(page.read_text()))
    (work / "docs/roadmap.md").write_text(roadmap())
    shutil.copytree(DOCS / "images", work / "docs/images")
    (work / "docs/SUMMARY.md").write_text(summary())
    subprocess.run(["mdbook", "build", str(work), "--dest-dir", str(out)], check=True)
    top_bar(out)


def build_front(out):
    page = (SITE / "index.html").read_text()
    picture = next((p for p in sorted(SITE.glob("screenshot.*"))), None)
    if picture:
        shutil.copy(picture, out / picture.name)
        page = page.replace("SCREENSHOT", picture.name)
    else:    # until there is one
        page = re.sub(r"<figure>.*?</figure>\n", "", page, flags=re.S)
        print("no site/screenshot.* yet: the front page has no picture")
    (out / "index.html").write_text(page)
    shutil.copy(SITE / "style.css", out)
    shutil.copy(REPO / "theme/logo/veonar.svg", out)


class Page(HTMLParser):
    """The links of a page, and the places in it that a link can lead to"""

    def __init__(self, path):
        super().__init__()
        self.links, self.ids = [], set()
        self.feed(path.read_text())

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if attrs.get("id"):
            self.ids.add(attrs["id"])
        for name in ("href", "src"):
            if attrs.get(name) and not (tag == "base"):
                self.links.append(attrs[name])


def check(out):
    # 404.html is shown at any address, so its links count from another place
    pages = {path: Page(path) for path in out.rglob("*.html") if path.name != "404.html"}
    broken = []
    for path, page in pages.items():
        for link in page.links:
            parts = urlsplit(link)
            if parts.scheme or parts.netloc:
                continue
            place = unquote(parts.path)
            target = path if not place else (out / place[1:] if place.startswith("/") else path.parent / place)
            target = target.resolve()
            if target.is_dir():
                target /= "index.html"
            if not target.is_file():
                broken.append(f"{path.relative_to(out)}: {link}")
            elif parts.fragment and target in pages and unquote(parts.fragment) not in pages[target].ids:
                broken.append(f"{path.relative_to(out)}: {link} (no such heading)")
    if broken:
        sys.exit("FAILED: links that lead nowhere:\n  " + "\n  ".join(sorted(set(broken))))
    print(f"{len(pages)} pages, all links inside the website work")


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else REPO / "build/site").resolve()
    if not shutil.which("mdbook"):
        sys.exit("mdbook is missing: sudo pacman -S mdbook")
    if out.exists() and any(out.iterdir()):
        if not (out / MADE_HERE).is_file():
            sys.exit(f"{out} has other files in it, so it isn't replaced. Choose an empty folder")
        shutil.rmtree(out)
    out.mkdir(parents=True, exist_ok=True)
    (out / MADE_HERE).touch()
    with tempfile.TemporaryDirectory() as work:
        build_docs(Path(work), out / "docs")
    build_front(out)
    check(out)
    print(f"Built: {out}")


if __name__ == "__main__":
    main()
