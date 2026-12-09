# Choosing Hardware for a coreboot Project

This chapter turns Chapters 13–14 into a decision procedure: a checklist, a scoring
method, and concrete recommendations by goal. The aim is to let you decide *before you
buy* whether a board will be a pleasant afternoon or a six-month porting slog.

## The hardware-selection checklist

Score a candidate board against these before committing. Each is a place a project dies if
ignored.

**Support & maintenance**

- [ ] `src/mainboard/<vendor>/<board>` exists at current HEAD (Chapter 14).
- [ ] Recent **board-status** reports or release-note mentions (actively working, not bit-
      rotting).
- [ ] Not on a **removal/deprecation** path.

**Flash access (the make-or-break item)**

- [ ] The SPI flash chip is **identifiable** and **accessible** (socketed, or a clip can
      reach it).
- [ ] Flash **capacity** is enough for coreboot + payload + regions.
- [ ] You know the **hardware write-protect** mechanism (so you can disable it to flash and
      re-enable it after).
- [ ] An **external programmer** can reach the chip (for the first flash and for recovery).
- [ ] Internal (software) flashing is possible, or you accept external-only.

**Silicon & blobs**

- [ ] You know which **blobs** are required: FSP/AGESA, microcode, VBT, EC firmware.
- [ ] You know the **ME/PSP** situation (can the ME be neutralized if that matters to you?).
- [ ] **Memory init** path (native vs blob) matches your openness goals.

**Features you actually need**

- [ ] **Graphics** init path (native/option-ROM/OS) meets your need.
- [ ] **Suspend/resume (S3)**, TPM, and the **network controller** are supported if you
      need them.
- [ ] A known-good **payload** exists for your boot interface.

**Community & docs**

- [ ] Board docs exist under `Documentation/mainboard/...`.
- [ ] There is community activity (mailing list / Gerrit / chat) for this board.

## A simple compatibility scoring method

Turn the checklist into a go/no-go score. Weight the items that brick projects most:

| Factor | Weight | Score 0–3 |
|---|---|---|
| Current upstream support & maintenance | ×3 | |
| Flash accessibility & recovery path | ×3 | |
| Write-protect understood | ×2 | |
| Blob/ME situation acceptable | ×2 | |
| Required features supported (gfx/S3/TPM/NIC) | ×2 | |
| Documentation & community | ×1 | |

Multiply and sum. Interpret generously: **any zero in a ×3 row is a veto** (no current
support, or no way to recover a brick = do not proceed), regardless of total. A board that
scores well on features but has no external-programmer recovery path is a trap.

## Recommended platforms by goal

- **To learn, risk-free:** the **QEMU** emulation targets (`mainboard/emulation/qemu-q35`,
  etc.). Build, boot, and debug coreboot with zero hardware risk (Part XI). Do this first.
- **First physical board:** a well-documented, socketed-or-clip-accessible, actively-
  maintained board — historically the **PC Engines APU2** class (simple AMD appliance,
  external-programmer friendly) or a mature **ThinkPad** target. Verify current status
  first.
- **Open-firmware laptop out of the box:** **Framework**, **System76**, **Star Labs**,
  **NovaCustom**, or **Purism** — they ship/support coreboot, so you build on a maintained
  base instead of porting.
- **Production appliance/server:** a board your vendor supports upstream, with a documented
  flashing and recovery story and the blob posture your security policy allows (OCP /
  Supermicro / GIGABYTE / AMD reference for servers).
- **Blob-minimizing project:** a specific **older** platform with native raminit and
  `me_cleaner` support (the Libreboot-style targets) — accept older silicon as the price of
  openness.

## Platforms unsuitable for beginners

- Anything **not currently in upstream** (reviving removed boards).
- Boards whose flash you **cannot reach** or whose **write-protect you cannot defeat**
  without heroic disassembly.
- The **newest** silicon, where support is often "needs testing" and blobs/fuses
  (Boot Guard/PSB) may forbid custom firmware entirely.
- Boards with **fused-on vendor verified boot** that blocks unsigned firmware — you may be
  unable to run your own coreboot at all (Chapter 12).

## How to decide before buying

Put it together: pick a goal → shortlist 2–3 boards → run the Chapter 14 verification on
each → score with the checklist → confirm the **recovery path** (external programmer +
clip can read and rewrite the chip) → buy the one that passes, plus the programmer and clip
in the same order. The programmer is not optional: it is your undo button.

## Takeaways

- Decide with a **weighted checklist** where **current support** and a **flash-recovery
  path** are vetoes — features cannot compensate for a board you can neither maintain nor
  un-brick.
- **Start in QEMU**, then choose a **maintained, flash-accessible** first board; prefer
  vendors that ship coreboot if you want to build rather than port.
- Match the **blob/ME posture** to your goals up front, and buy the **programmer and clip
  with the board**.
