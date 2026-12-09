# Build the coreboot/LinuxBIOS technical reference.
# Requires: pandoc, weasyprint. Optional (to re-render figures): mmdc, dot.

PDF := output/coreboot-complete-technical-reference.pdf

.PHONY: all pdf diagrams clean distclean

all: pdf

pdf:
	bash scripts/build-book.sh

# Re-render diagrams only (needs mmdc and/or dot on PATH, or set MMDC=...).
diagrams:
	@command -v dot >/dev/null 2>&1 && for f in diagrams/dot/*.dot; do \
	  dot -Tsvg "$$f" -o "diagrams/rendered/$$(basename $${f%.dot}).svg"; done || true
	@echo "For mermaid: install @mermaid-js/mermaid-cli and run 'make pdf' (it renders .mmd)."

clean:
	rm -rf build

distclean: clean
	rm -f $(PDF)
