# Example: a Kconfig-gated coreboot feature (book Chapter 26)

This mirrors the worked example in Chapter 26 — the standard integration quartet:
a Kconfig symbol, a stage-scoped source file, `CONFIG()`-gated code, and (optionally)
a devicetree `register` parameter. It is illustrative: drop these fragments into the
appropriate directory of a coreboot checkout to see the pattern build.

Files:
- `Kconfig.fragment` — the option definition (merge into a real `Kconfig`).
- `myfeature.c` — the ramstage code, gated by `CONFIG(MYFEATURE_HELLO)`.
- `Makefile.mk.fragment` — compiles the file into ramstage only when enabled.
