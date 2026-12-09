#!/usr/bin/env bash
# =============================================================================
# build-book.sh — build the coreboot/LinuxBIOS technical reference PDF.
#
#   Markdown (book/*.md)  --pandoc-->  HTML5 (numbered, TOC)  --weasyprint-->  PDF
#   Diagrams: diagrams/mermaid/*.mmd (mmdc) and diagrams/dot/*.dot (dot) -> SVG
#             committed under diagrams/rendered/ ; hand-drawn SVG in
#             diagrams/illustrations/ is used as-is.
#
# Requirements : pandoc, weasyprint.  Optional (to re-render figures):
#   - @mermaid-js/mermaid-cli (mmdc)  + a Chromium/Chrome for it
#   - graphviz (dot)
# If mmdc/dot are absent the build still works from the committed SVGs in
# diagrams/rendered/.
#
# Env overrides:
#   MMDC=/path/to/mmdc          CHROME=/usr/bin/google-chrome
#   PDF_ENGINE=weasyprint       BUILD_DIR=build   OUT_DIR=output
#   SKIP_DIAGRAMS=1             (do not re-render; use committed SVGs)
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BOOK_DIR="book"
DIAG_DIR="diagrams"
RENDERED="$DIAG_DIR/rendered"
BUILD_DIR="${BUILD_DIR:-build}"
OUT_DIR="${OUT_DIR:-output}"
FIG_DIR="$BUILD_DIR/figures"
CHROME="${CHROME:-$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)}"
MMDC="${MMDC:-$(command -v mmdc || true)}"
OUT_PDF="$OUT_DIR/coreboot-complete-technical-reference.pdf"
TITLE="coreboot / LinuxBIOS — Complete Technical Reference & Training Course"

mkdir -p "$RENDERED" "$DIAG_DIR/mermaid" "$DIAG_DIR/dot" "$DIAG_DIR/illustrations" \
         "$BUILD_DIR" "$OUT_DIR" "$FIG_DIR"

log() { printf '\033[1;34m[build]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 1. Render diagrams to SVG (idempotent; results committed under rendered/)
# ---------------------------------------------------------------------------
render_diagrams() {
  [ "${SKIP_DIAGRAMS:-0}" = "1" ] && { log "SKIP_DIAGRAMS=1 — using committed SVGs"; return; }

  if [ -n "$MMDC" ]; then
    local pcfg; pcfg="$(mktemp)"
    printf '{"executablePath":"%s","args":["--no-sandbox"]}' "$CHROME" > "$pcfg"
    shopt -s nullglob
    for src in "$DIAG_DIR"/mermaid/*.mmd; do
      local out="$RENDERED/$(basename "${src%.mmd}").svg"
      if [ ! -f "$out" ] || [ "$src" -nt "$out" ]; then
        log "mermaid  $(basename "$src")"
        "$MMDC" -q -p "$pcfg" -i "$src" -o "$out" -b transparent -c "$DIAG_DIR/mermaid.config.json" 2>/dev/null \
          || "$MMDC" -q -p "$pcfg" -i "$src" -o "$out" -b transparent
      fi
    done
    shopt -u nullglob
    rm -f "$pcfg"
  else
    warn "mmdc not found — mermaid diagrams use committed SVGs"
  fi

  if command -v dot >/dev/null 2>&1; then
    shopt -s nullglob
    for src in "$DIAG_DIR"/dot/*.dot; do
      local out="$RENDERED/$(basename "${src%.dot}").svg"
      if [ ! -f "$out" ] || [ "$src" -nt "$out" ]; then
        log "graphviz $(basename "$src")"
        dot -Tsvg "$src" -o "$out"
      fi
    done
    shopt -u nullglob
  else
    warn "dot not found — graphviz diagrams use committed SVGs"
  fi
}

# ---------------------------------------------------------------------------
# 2. Stage figures where the HTML expects them (figures/<name>.svg)
# ---------------------------------------------------------------------------
stage_figures() {
  rm -rf "$FIG_DIR"; mkdir -p "$FIG_DIR"
  shopt -s nullglob
  cp -f "$RENDERED"/*.svg "$FIG_DIR"/ 2>/dev/null || true
  cp -f "$DIAG_DIR"/illustrations/*.svg "$FIG_DIR"/ 2>/dev/null || true
  cp -f "$DIAG_DIR"/illustrations/*.png "$FIG_DIR"/ 2>/dev/null || true
  shopt -u nullglob
  local n; n=$(find "$FIG_DIR" -type f | wc -l)
  log "staged $n figures"
}

# ---------------------------------------------------------------------------
# 3. Assemble the single Markdown source from book/*.md (numeric order)
# ---------------------------------------------------------------------------
assemble() {
  local md="$BUILD_DIR/book.md"
  : > "$md"
  local files=()
  while IFS= read -r f; do files+=("$f"); done < <(find "$BOOK_DIR" -maxdepth 1 -name '*.md' | sort)
  [ ${#files[@]} -gt 0 ] || { echo "no book/*.md found" >&2; exit 1; }
  for f in "${files[@]}"; do
    cat "$f" >> "$md"; printf '\n\n' >> "$md"
  done
  log "assembled ${#files[@]} markdown files -> $md"
}

# ---------------------------------------------------------------------------
# 4. pandoc : Markdown -> standalone HTML5 (numbered sections + TOC)
# ---------------------------------------------------------------------------
to_html() {
  cp -f "$BOOK_DIR/theme.css" "$BUILD_DIR/theme.css"
  pandoc "$BUILD_DIR/book.md" \
    --from=markdown+implicit_figures+pipe_tables+fenced_divs+tex_math_dollars \
    --to=html5 --standalone \
    --metadata-file="$BOOK_DIR/metadata.yaml" \
    --toc --toc-depth=2 --number-sections --section-divs \
    --highlight-style=tango \
    --css=theme.css \
    -o "$BUILD_DIR/book.html"
  log "pandoc -> $BUILD_DIR/book.html"
}

# ---------------------------------------------------------------------------
# 5. weasyprint : HTML -> PDF
# ---------------------------------------------------------------------------
to_pdf() {
  weasyprint "$BUILD_DIR/book.html" "$OUT_PDF"
  log "PDF -> $OUT_PDF"
  if command -v pdfinfo >/dev/null 2>&1; then
    pdfinfo "$OUT_PDF" | awk '/Pages|File size/{print "       "$0}'
  fi
}

render_diagrams
stage_figures
assemble
to_html
to_pdf
log "done: $TITLE"
