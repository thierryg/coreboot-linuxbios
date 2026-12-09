# Official Hardware Compatibility Database

Chapter 13 argued that only *current upstream* support counts. This chapter shows you the
authoritative sources that tell you what is supported, how to read them, and how to build
your own verified compatibility table — with a source for every claim, as a professional
reference must.

## The authoritative sources

There is no single magic "is my board supported?" button; you triangulate across these
primary sources (all verified to exist):

| Source | URL | What it authoritatively tells you |
|---|---|---|
| **Board status** | <https://coreboot.org/status/> | Which boards have reported working, with test reports |
| **Documentation** | <https://doc.coreboot.org/> | Per-board, per-SoC docs; release notes; how-tos |
| **Release notes** | <https://doc.coreboot.org/releases/> | What each quarterly release added/removed |
| **Source tree** | <https://review.coreboot.org/> · <https://github.com/coreboot/coreboot> | Ground truth: does `src/mainboard/<vendor>/<board>` exist? |
| **flashrom** | <https://www.flashrom.org/> | Whether/how the board's flash can be read/written |

The **source tree is ground truth** for *existence*; the **status page** is ground truth
for *reported working*; the **release notes** are ground truth for *added/removed*. When
they disagree, prefer the most recent and cross-check.

## How to navigate the status database

1. **Start in the source tree.** Confirm `src/mainboard/<vendor>/<board>` exists at the
   current revision and read its `Kconfig`, `board_info.txt`, and any `README`/docs.
   This is a one-command check:

   ```sh
   $ ls src/mainboard/lenovo/        # vendor directory
   $ find src/mainboard -iname '*apu2*'   # locate a board
   ```

2. **Read the board's documentation** under `Documentation/mainboard/<vendor>/<board>.md`
   (if present) for blob requirements, flashing method, and known limitations.

3. **Check the board-status reports** at `coreboot.org/status/` for recent successful boot
   reports (the `util/board_status` tool is how those reports are generated and
   submitted).

4. **Scan recent release notes** for the board's addition and for any *removal* notices.

5. **Confirm flashability** against flashrom's supported-hardware information for the
   board's flash chip and programmer path.

## Building a verified compatibility table

A professional compatibility table carries a **source URL for every row**. The columns the
master template uses:

| Manufacturer | Model | Platform/SoC | CPU family | Chipset | Arch | Status | Payloads | Flashing | Known limits | Source |
|---|---|---|---|---|---|---|---|---|---|---|

For each candidate board, fill it by verifying — not remembering — each cell:

- **Exists?** `src/mainboard/<vendor>/<board>` present at HEAD.
- **Platform/CPU/chipset/arch** from the board's `Kconfig` (`select SOC_...`,
  `select CPU_...`) and devicetree `chip` line.
- **Status** from the status page + latest release notes.
- **Payloads** from the board docs / defaults in Kconfig.
- **Flashing** from the board docs + flashrom.
- **Blobs/limits** from the board docs and `3rdparty` requirements.
- **Source** the exact URL(s) you used.

::: warning
This book deliberately does **not** reproduce a large static board table with specific
status/CPU/chipset cells, because such a table is **stale the moment it is printed** and
would invite exactly the over-claiming Chapter 13 warns against. The authoritative,
living table is the status database itself. Use the method above to generate a verified
table for *your* shortlist at the moment you need it.
:::

## A worked verification (illustrative method)

Suppose you are evaluating the PC Engines APU2 (a board confirmed present in-tree at
`src/mainboard/pcengines/apu2`). The verification trail:

```sh
$ test -d src/mainboard/pcengines/apu2 && echo "exists in tree"
$ sed -n '1,40p' src/mainboard/pcengines/apu2/Kconfig    # SoC/CPU selects, ROM size
$ ls Documentation/mainboard/pcengines/ 2>/dev/null       # board docs, if any
# then: coreboot.org/status for boot reports; release notes for add/remove;
#       flashrom for the onboard SPI chip and internal-flash support.
```

Every claim you then make about that board ("AMD platform, internal flashing supported,
needs AGESA blob") traces to one of those outputs or pages — which is exactly the standard
the rest of this book holds itself to.

## Takeaways

- The authoritative compatibility sources are the **source tree** (existence), the
  **status page** (reported working), the **release notes** (added/removed), and
  **flashrom** (flashability) — cross-checked, most-recent-wins.
- Build a **verified, per-row-sourced** table for your shortlist at decision time; do not
  trust a printed static table (including any in this book) as current.
- The verification is a few concrete commands plus two or three official pages — cheap
  insurance against buying the wrong hardware.
