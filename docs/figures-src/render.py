"""Render the report figures (HTML/SVG sources in this folder) to PNG with headless Chrome.

Usage: python docs/figures-src/render.py   (set CHROME to override the browser path)
"""
import html
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "docs" / "screenshots"
CHROME = os.environ.get("CHROME", r"C:\Program Files\Google\Chrome\Application\chrome.exe")

# key, source file, first line, last line, highlighter
SNIPPETS = [
    ("ddl-flight", "db/init.sql", 153, 195, "sql"),
    ("view", "db/init.sql", 269, 294, "sql"),
    ("proc", "db/init.sql", 300, 321, "sql"),
    ("trigger", "db/init.sql", 327, 342, "sql"),
    ("compose", "docker-compose.yml", 1, 44, "yaml"),
    ("dockerfile", "Dockerfile", 1, 14, "docker"),
    ("db-py", "app/db.py", 22, 52, "python"),
    ("flights-py", "app/routes/flights.py", 40, 65, "python"),
    ("app-js", "app/static/js/app.js", 1, 29, "js"),
]

DIAGRAMS = ["erd", "arch", "usecase", "flow-assign-gate", "state-flight", "seq-status", "modules"]

PAGE = """<!doctype html><html lang="uk"><head><meta charset="utf-8">
<link rel="stylesheet" href="code.css"></head><body>
<div class="win"><div class="bar"><i class="d r"></i><i class="d y"></i><i class="d g"></i>
<span class="fname">{fname}</span><span class="lines">рядки {first}-{last}</span></div>
<pre class="code" data-lang="{lang}" data-start="{first}">{code}</pre></div>
<script src="code.js"></script></body></html>
"""


def write_code_page(key, rel, first, last, lang):
    lines = (ROOT / rel).read_text(encoding="utf-8").splitlines()[first - 1:last]
    page = HERE / f"code-{key}.html"
    page.write_text(PAGE.format(fname=rel, first=first, last=last, lang=lang,
                                code=html.escape("\n".join(lines))), encoding="utf-8")
    return page


def crop(png, pad=24):
    im = Image.open(png).convert("RGB")
    bbox = ImageChops.difference(im, Image.new("RGB", im.size, "white")).getbbox()
    if bbox:
        l, t, r, b = bbox
        im = im.crop((max(l - pad, 0), max(t - pad, 0), min(r + pad, im.width), min(b + pad, im.height)))
    im.save(png, optimize=True)
    return im.size


def render(page, png, profile):
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--force-device-scale-factor=2", "--window-size=1300,2400",
                    f"--user-data-dir={profile}", f"--screenshot={png}", page.as_uri()],
                   check=True, capture_output=True, timeout=90)
    return crop(png)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(write_code_page(*s), OUT / f"code-{s[0]}.png") for s in SNIPPETS]
    jobs += [(HERE / f"{d}.html", OUT / f"fig-{d}.png") for d in DIAGRAMS]
    only = set(sys.argv[1:])
    with tempfile.TemporaryDirectory() as profile:
        for page, png in jobs:
            if only and png.stem not in only:
                continue
            w, h = render(page, png, profile)
            print(f"{png.name:28s} {w}x{h}")


if __name__ == "__main__":
    main()
