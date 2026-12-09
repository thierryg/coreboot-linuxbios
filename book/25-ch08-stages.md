# Firmware Stages and Execution Flow

Chapter 4 introduced the stages; this chapter is the engineering detail of *how a
stage is built and entered* — compilation, linker scripts, entry points, stack and
globals, console, and logging — so that when you read or debug stage code you know
what environment it runs in.

## Why stages are separate programs

Each stage runs in a different environment, so each is a **separately linked binary**
with its own entry point, linker script, and constraints:

- **bootblock** — ROM-resident/XIP or CAR; tiny; first after reset.
- **verstage** — CAR; present only with `CONFIG_VBOOT`; may be merged into bootblock.
- **romstage** — CAR; runs DRAM init.
- **postcar** — early DRAM; tears down CAR (`CONFIG_POSTCAR_STAGE`).
- **ramstage** — full DRAM; the "big" stage.

A stage cannot simply call into the next because the next lives elsewhere in flash,
may be compressed, and runs in a different environment. Instead, each stage **loads the
next from CBFS** (by name, e.g. `fallback/romstage`, `fallback/ramstage`), optionally
decompresses it (LZMA/LZ4), relocates it, and jumps to its entry point. Verified boot,
when present, verifies each stage's hash/signature *before* the jump.

![Stage pipeline with the load-and-verify relationship: every stage locates the next in CBFS, (optionally) verifies and decompresses it, then transfers control — the environment (ROM/CAR vs DRAM) dictating the mechanism.](figures/stage-pipeline.svg)

## Stage compilation and stage-specific code

coreboot compiles the *same* source tree multiple times, once per stage, with
different flags and a different subset of files. Source files opt into stages through
the build system (the `Makefile.mk` `*-y` lists: `bootblock-y`, `romstage-y`,
`ramstage-y`, `verstage-y`, `postcar-y`). A function compiled into two stages exists
as two separate copies, one per stage binary. Headers use predefined macros
(`ENV_BOOTBLOCK`, `ENV_ROMSTAGE`, `ENV_RAMSTAGE`, `ENV_POSTCAR`, and helpers like
`ENV_CACHE_AS_RAM`) so code can adapt to its environment at compile time:

```c
if (ENV_ROMSTAGE)
    /* running in CAR, before DRAM — be frugal */;
if (ENV_RAMSTAGE)
    /* full DRAM, heap available */;
```

## Linker scripts, entry points, and relocation

Each stage has a linker script (derived from `arch/<arch>/` templates) that places its
code, read-only data, and BSS at addresses appropriate to its environment — execute-
in-place from flash, or a load address in CAR or DRAM. Stages that are loaded and run
from RAM are often built **relocatable** (`rmodule`s) so coreboot can place them at a
runtime-chosen address (e.g. just below CBMEM). The entry point of each stage is a
well-known symbol the previous stage jumps to after loading.

## Stack initialization and global data

- **Stack.** In CAR stages the stack lives in the cache-backed CAR region; postcar
  switches the stack to real DRAM. Stack size is small in early stages — overflow is a
  classic early-boot crash.
- **Globals.** Early stages traditionally could not use ordinary writable globals
  freely (they lived in CAR and had to be migrated). Modern coreboot
  (`C_ENVIRONMENT_BOOTBLOCK`, `NO_CAR_GLOBAL_MIGRATION`) largely removes that
  restriction, but cross-stage state is still passed explicitly, chiefly through
  **CBMEM** (e.g. the handoff structure `cbmem` entries created in romstage and read in
  ramstage).

## Console initialization, logging, and debugging

coreboot's console is one of the first things each stage sets up and the primary
debugging tool:

- **Early serial** (`CONSOLE_SERIAL`, a UART) is the classic output; the very first
  log lines come from the bootblock once the UART is configured.
- **CBMEM console** (`CONSOLE_CBMEM`) buffers all log output in the CBMEM region so it
  can be read *after boot* from Linux with `cbmem -c` (`util/cbmem`) — invaluable when
  there is no serial port.
- **Log levels** (`BIOS_EMERG` … `BIOS_SPEW`) and `printk(BIOS_DEBUG, ...)` control
  verbosity (`CONFIG_DEFAULT_CONSOLE_LOGLEVEL`).
- **POST codes** (port `0x80` on x86) emit progress bytes readable on a POST card —
  useful when even the console is not up yet.
- **Timestamps** recorded through boot (`timestamp_add`) are dumped by `cbmem -t`, the
  basis of boot-time profiling (Chapter 37).

A healthy boot log reads like a tour of this chapter: bootblock banner → romstage →
memory init → postcar → ramstage → device enumeration → payload.

## A complete execution-flow summary

```text
reset vector (0xFFFFFFF0, 16-bit)
   │
   ▼
bootblock      set up CAR, console; load next from CBFS
   │ (verify, if VBOOT) ──► verstage: verify later stages
   ▼
romstage       DRAM init/training (FSP-M / AGESA / native); create CBMEM
   │
   ▼
postcar        tear down CAR; switch stack to DRAM
   │
   ▼
ramstage       enumerate devices → allocate resources → init devices →
   │           build ACPI/SMBIOS/coreboot tables → set up SMM → load payload
   ▼
payload        SeaBIOS / edk2 / GRUB / LinuxBoot / depthcharge → OS
```

## Takeaways

- Stages are **separate binaries** compiled from one tree with per-stage file lists and
  `ENV_*` macros; each **loads, verifies, decompresses, and jumps to** the next from
  CBFS.
- **Linker scripts and relocation** place each stage correctly for ROM/CAR/DRAM; early
  stages are stack- and global-constrained, with cross-stage state passed via **CBMEM**.
- The **console (serial + CBMEM), POST codes, log levels, and timestamps** are the
  instruments you will live by when bringing up or debugging a board (Chapter 34).
