# Preparing a Firmware Flash

This short chapter is the single most important page in Part VIII: the **mandatory
pre-flash checklist**. The time to think is before the write, not after a black screen. Do
not skip a line.

## Why a wrong image permanently disables a board

Flashing the wrong image is not like installing the wrong OS — there may be **no software
left to fix it**. Specific ways it goes permanently wrong:

- **Wrong board/revision:** the init, layout, and blobs mismatch the silicon → no boot, and
  nothing to boot *from*.
- **Clobbered ME/descriptor region:** a BIOS-only image written full-chip erases Intel's ME
  and the descriptor → brick (sometimes unrecoverable without vendor tools).
- **Wrong chip size/definition:** truncated or misaligned write → corrupt image.
- **Interrupted write / unstable power:** half-written flash → unbootable.
- **WP still asserted:** partial/failed write → inconsistent image you *think* succeeded.

The external programmer is your undo button for most of these — **if** you prepared it.

## The mandatory pre-flash checklist

**Identify (twice)**

- [ ] Exact **mainboard model and PCB revision** confirmed (silkscreen, `dmidecode`, vendor
      docs).
- [ ] Board is **supported at current upstream** and you built for *this* board (Chapter 14).
- [ ] **Flash chip** identified by JEDEC ID (`flashrom -p <programmer>`), size and package
      known.

**Back up (non-negotiable)**

- [ ] **Full-chip backup** read **twice** and the two reads **compared identical**:
      ```sh
      sudo flashrom -p <programmer> -r backup1.rom
      sudo flashrom -p <programmer> -r backup2.rom
      cmp backup1.rom backup2.rom && echo "backups match — good"
      ```
- [ ] Backup copied to **safe, off-device storage** (two places).
- [ ] Backup **inspected** (`ifdtool -d backup1.rom`, `cbfstool backup1.rom print` if
      coreboot already) so you understand the current layout.

**Validate the new image**

- [ ] New image **built for this exact board** and **matches the chip size** (`ls -l`).
- [ ] If writing **full-chip on Intel**, the image contains the **correct ME/descriptor**
      regions (not a BIOS-only image), or you will write **region-only** (`--layout`/`-i`).
- [ ] Image **inspected** (`cbfstool print`, `ifdtool -d`) and sane.

**Prepare the hardware & recovery**

- [ ] **Hardware write protect** located and **disabled** for the write (and a plan to
      re-enable after).
- [ ] **Programmer tested** on the backup read (it already worked above).
- [ ] **Voltage verified 3.3 V** at the clip (multimeter), clip seated firmly, correct
      orientation (pin 1).
- [ ] **Stable power**; nothing will interrupt the write (no sleeping laptop, no loose cable).
- [ ] **Recovery plan written down**: how you will re-flash the backup if this fails.

::: danger
If you cannot check **every** box — especially a verified **backup** and a tested **external
recovery path** — **do not write.** Stop and fix the gap. A board you cannot recover is a
board you should not be flashing.
:::

## Choosing full-chip vs. region-only (Intel)

On Intel, the safest default is to write **only the BIOS region** and leave the ME,
descriptor, and GbE untouched:

```sh
ifdtool -f layout.txt backup1.rom              # derive the region layout from the backup
sudo flashrom -p <programmer> -l layout.txt -i bios -w new-bios.rom
```

Write **full-chip** only when you deliberately intend to (e.g. an ME-cleaned image built
full-chip for this exact board), and only with an image you have verified contains correct
ME/descriptor regions.

## Takeaways

- A wrong firmware image can be **permanently unrecoverable** — the pre-flash checklist is
  mandatory, not advisory.
- The two uncompromisable items are a **verified full-chip backup** (read twice, compared) and
  a **tested external recovery path**.
- On Intel, prefer **region-only (BIOS) writes** (`ifdtool` + `flashrom -l/-i`) to avoid ever
  touching the ME/descriptor unless you explicitly mean to.
