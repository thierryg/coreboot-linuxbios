# Flashing coreboot

With the pre-flash checklist (Chapter 30) complete, this chapter covers the actual write, in
four scenarios. Every command is a **shape** to adapt to your verified hardware — never a
universal recipe.

::: danger
Do not run any `-w` in this chapter until you have a **verified backup** and a **tested
external recovery path**. If you skipped Chapter 30, go back.
:::

## A. Internal flashing (software, no disassembly)

Uses the running system's SPI controller (`-p internal`). Convenient but **not
self-recoverable** if it fails.

```sh
# 1. Detect and confirm the chip
sudo flashrom -p internal

# 2. Back up (yes, again, on this exact path) and compare
sudo flashrom -p internal -r pre.rom

# 3. Region-only on Intel (safe): write just the BIOS region
ifdtool -f layout.txt pre.rom
sudo flashrom -p internal -l layout.txt -i bios -w coreboot.rom

#    …or full-chip, only if intended and the image is correct for this board:
sudo flashrom -p internal -w coreboot.rom
```

If flashrom refuses because the **descriptor/chipset is locked**, internal flashing of that
region is blocked by design — use an external programmer (B) instead of forcing it.

## B. External SPI programming (recoverable)

The reliable method: clip onto the chip and drive it directly. Works even if the board does
not POST.

```sh
# board unplugged (or per your board's power plan); clip seated; 3.3 V verified
sudo flashrom -p ch341a_spi                      # detect (or linux_spi/dediprog/ft2232_spi)
sudo flashrom -p ch341a_spi -r pre.rom           # backup
sudo flashrom -p ch341a_spi -w coreboot.rom      # write (full-chip, external)
sudo flashrom -p ch341a_spi -v coreboot.rom      # verify
```

External writes are typically **full-chip**, so the image must be a correct full-chip image
for this board (including ME/descriptor) — or write region-only with `-l/-i` as in A.

## C. Programmer-based recovery

Identical mechanics to B, used to **restore the backup** after a bad flash:

```sh
sudo flashrom -p ch341a_spi -w pre.rom           # write the known-good backup back
sudo flashrom -p ch341a_spi -v pre.rom
```

This is why Chapter 30 insists on a verified backup and a tested clip: recovery is just
"write the backup with the external programmer." Chapter 32 expands on failure handling.

## D. Platform-specific procedures

Real boards add steps. Examples of the *kinds* of variation (consult the board's
`Documentation/mainboard/...` for specifics):

- **Chromebooks:** disable hardware WP (screw/strap/battery disconnect/`cr50`/Ti50 state),
  often flash with `flashrom` from a developer-mode shell or externally; `futility` manages
  vboot/keys.
- **Boards with a locked descriptor:** must be flashed **externally** the first time, after
  which internal RW updates may be allowed by the FMAP/WP design.
- **AMD boards:** the PSP directory/region must remain valid; use full-chip images built for
  the board.
- **ME handling (Intel):** if using an **ME-cleaned** image (`me_cleaner`), it is produced and
  written full-chip, deliberately.

## Verifying the write and first boot

```sh
sudo flashrom -p <programmer> -v coreboot.rom    # confirm chip matches the image
```

Then power on **with a serial console attached** (Chapter 8/34). Success looks like: coreboot
banner → stages → payload → OS. If there is no output, go straight to Chapter 32 — do not
repeat the write blindly.

::: warning
Never flash an image **built for a different board** or a **BIOS-only image full-chip on
Intel**. Never interrupt a write. Never flash with WP asserted. These are the top causes of
bricks.
:::

## Takeaways

- **Internal** flashing is convenient but **not self-recoverable**; **external** flashing is
  the method that always lets you recover.
- Prefer **region-only (BIOS)** writes on Intel unless a full-chip image is intended;
  **verify** every write with `-v`.
- Real boards have **platform-specific WP/ME/PSP steps** — follow the board's upstream docs,
  and on any failure go to Chapter 32 rather than re-writing blindly.
