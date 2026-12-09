# coreboot / LinuxBIOS — Complete Technical Reference & Training Course

A book-length technical reference, engineering handbook, and training course on
**coreboot** (formerly **LinuxBIOS**): open-source platform firmware that performs minimal
silicon initialization and then hands off to a *payload*.

The source is **Markdown**; the build pipeline renders diagrams and produces a professional
**PDF**. Everything here was compiled against **upstream coreboot 26.09 / HEAD `a0a65a8`**
(tree dated 2026-12-09) and **flashrom**, cloned and inspected directly; version-sensitive
facts are tagged, and anything not verifiable against current upstream is marked as such.

## What's inside

```
coreboot-linuxbios/
├── book/                      # the book source, one Markdown file per chapter/part
│   ├── 00-front-matter.md     #   cover text, foreword, provenance, prerequisites, …
│   ├── 10-part1.md … C5-index.md
│   ├── metadata.yaml          #   pandoc title/author/date metadata (the cover)
│   └── theme.css              #   the book theme (CSS Paged Media: cover, TOC, headers)
├── diagrams/
│   ├── mermaid/*.mmd          #   flowcharts and SEQUENCE diagrams (Mermaid)
│   ├── dot/*.dot              #   block / memory-map / layout diagrams (Graphviz)
│   ├── illustrations/         #   hand-authored SVG/PNG, used as-is
│   └── rendered/*.svg         #   committed rendered output (build works without mmdc/dot)
├── scripts/
│   └── build-book.sh          #   Markdown + diagrams -> HTML (pandoc) -> PDF (weasyprint)
├── labs/                      #   lab assets (QEMU defconfig, run helper)
├── examples/                  #   worked code (the Chapter 26 Kconfig-feature example)
├── references/                #   source pointers
├── output/
│   └── coreboot-complete-technical-reference.pdf   # the built book (~161 pp)
├── Makefile
└── README.md
```

## The book at a glance

Twelve parts, 44 chapters, a glossary, bibliography, and index:

- **I History & Fundamentals** · **II Architecture** (stages, CAR, devicetree) ·
  **III Features & Ecosystem** (CBFS, payloads, security) ·
- **IV Hardware selection** · **V Dev environment** (incl. integrity/provenance) ·
  **VI Configuration & building** · **VII Patching & porting** ·
- **VIII Flashing & recovery** (safety-critical) · **IX Advanced engineering** ·
  **X Industrial use cases & project comparison** · **XI Laboratories** · **XII Reference**.

Diagrams include **sequence diagrams** (boot flow, Cache-as-RAM, verified boot, measured
boot, the Gerrit workflow), flowcharts (stage pipeline, build data-flow, porting roadmap,
recovery), and Graphviz layouts (memory map, CBFS/FMAP, SPI-flash regions, programmer
wiring, the source tree).

## Building the PDF

**Requirements:** `pandoc` and `weasyprint`. **Optional** (only to re-render figures from
source): `graphviz` (`dot`) and `@mermaid-js/mermaid-cli` (`mmdc`) with a Chromium/Chrome.
If `mmdc`/`dot` are absent, the build uses the committed SVGs in `diagrams/rendered/`.

```sh
make                 # -> output/coreboot-complete-technical-reference.pdf
make pdf             # same
make diagrams        # re-render diagrams only (needs mmdc/dot)
make clean           # remove build/ (keeps rendered diagrams and the PDF)
```

Environment overrides (see `scripts/build-book.sh`):

```sh
MMDC=/path/to/mmdc CHROME=/usr/bin/google-chrome make   # point at a mermaid-cli + browser
SKIP_DIAGRAMS=1 make                                     # use committed SVGs only
```

### Installing a Mermaid renderer (optional)

```sh
npm install -g @mermaid-js/mermaid-cli     # provides `mmdc`
# mmdc needs a browser; this build wires it to the system Chrome with --no-sandbox.
```

## Accuracy & provenance

See the book's front matter (*Provenance & verification*) and Chapter 18. In short: the
source tree is ground truth for structure; `coreboot.org/status` and the release notes are
ground truth for hardware; **when this book and current upstream disagree, upstream wins.**

## License & credits

The prose and diagrams in this repository describe coreboot; **coreboot itself** is
distributed by the coreboot project under **GPL-2.0-only**. This is an independent reference
and is not affiliated with or endorsed by the coreboot project or any hardware vendor.
Trademarks belong to their owners.
