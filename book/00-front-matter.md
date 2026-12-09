# Disclaimer {.unnumbered}

This book describes operations that **modify platform firmware**. Writing an
incorrect, incomplete, or incompatible firmware image to a mainboard's SPI flash
can render the hardware unbootable ("bricked") and, in rare cases involving
power-rail or flash-descriptor mistakes, cause permanent damage. Every flashing
procedure in this book assumes you have:

- Correctly and unambiguously identified the mainboard, its PCB revision, and the
  exact SPI flash part.
- Made a verified, byte-for-byte backup of the original firmware.
- Prepared an external recovery path (SPI programmer + clip) **before** writing.

Commands that read, erase, or write flash are shown for instructional purposes.
They are **not** universal: the correct invocation depends on your platform, your
programmer, and your flash layout. Never copy a flashing command between
platforms. The authors and contributors accept no liability for hardware damage,
data loss, or downtime. When in doubt, practice on a disposable development board
or in QEMU first.

This is an **independent technical reference**. It is not published by, endorsed
by, or affiliated with the coreboot project, Google, Intel, AMD, or any hardware
vendor. coreboot is free software distributed under the GNU General Public
License, version 2 (`GPL-2.0-only`). Trademarks belong to their respective
owners.

# Foreword {.unnumbered}

Firmware is the software that runs before your operating system exists. For three
decades the PC's firmware was a closed, vendor-controlled black box — the BIOS,
later UEFI — that you were expected to trust and never inspect. **coreboot**, born
in 1999 as *LinuxBIOS*, is the open-source answer to that model: a small, fast,
auditable firmware that performs only the hardware initialization strictly
required to hand control to a *payload* of your choosing.

This book is written for engineers who already know their way around a GNU/Linux
system and a C toolchain, but who have never had to think about what happens in
the few hundred milliseconds between pressing the power button and the bootloader
appearing. It is simultaneously a **reference manual**, a **university-level
course**, and an **industrial implementation guide**. You can read it front to
back, or jump to the chapter that matches the problem in front of you.

Every version-sensitive claim in this edition was checked against the upstream
coreboot source tree at a known revision (see *Provenance*, below). Where a fact
could not be verified against current upstream, it is marked explicitly.

# Executive summary {.unnumbered}

coreboot is a free-software firmware framework that initializes hardware and then
loads a *payload*. Its architecture separates **silicon initialization** (CPU,
chipset, DRAM) from **boot policy** (which OS, from where), so the same firmware
core can boot Linux directly, present a legacy BIOS interface through SeaBIOS,
expose UEFI through edk2, or chain-load through GRUB. The design goals are a
**minimal trusted computing base**, **fast boot**, **reproducible builds**, and
**supply-chain transparency**.

coreboot runs in stages — *bootblock → (verstage) → romstage → postcar →
ramstage → payload* — each compiled separately and stored in a simple flat
filesystem, **CBFS**, inside the flash chip. It supports x86, ARM, ARM64, RISC-V,
and POWER; its heaviest real-world deployment is the hundreds of millions of
Chromebooks that ship with coreboot plus the *depthcharge* payload.

coreboot is not a universal BIOS replacement: it must be *ported* to each
mainboard, and on modern x86 it depends on vendor silicon-init blobs (Intel FSP,
AMD AGESA/openSIL) and management-engine firmware that are outside the project's
control. Understanding exactly where the open-source boundary lies — and what it
costs you in trust and effort — is a central theme of this book.

# How to use this book {.unnumbered}

The book is organized in twelve parts:

- **Part I (History & Fundamentals)** and **Part II (Architecture)** are
  conceptual. Read them first; everything else assumes them.
- **Part III (Features & Ecosystem)** is reference material on CBFS, payloads,
  and security — dip in as needed.
- **Parts IV–V** cover **choosing hardware** and **setting up a build
  environment**. Do these before you buy anything or write any code.
- **Parts VI–VII** are the hands-on core: **configure, build, patch, and port**.
- **Part VIII** is **flashing and recovery** — the dangerous part. Read all of it
  before touching a flash chip.
- **Parts IX–X** cover **advanced engineering** and **industrial use cases**.
- **Part XI** is a **laboratory program**; **Part XII** is **reference material**
  (command reference, Kconfig reference, troubleshooting, glossary, bibliography,
  index).

Conventions: shell commands are shown in monospace; `$` is an unprivileged
prompt, `#` is root. Callout boxes flag **Tips**, **Notes**, **Cautions**, and
**Dangers**. A figure like *Figure 3* is referenced by its auto-assigned number.

::: note
This edition is a **foundation release**. Parts I–III, the hardware-selection and
build chapters, the flashing chapters, and the reference appendices are written in
full; the remaining chapters are present as structured outlines that state their
scope and the upstream sources to draw on, so the book can grow chapter by chapter
without restructuring.
:::

# Provenance & verification {.unnumbered}

Unless stated otherwise, all structural claims (directory layout, tool names,
Kconfig symbols, payload list, release cadence) were verified directly against:

- **coreboot**, cloned from `https://review.coreboot.org/coreboot.git`, at commit
  `a0a65a8` (tree dated 2026-12-09). Latest tagged quarterly release at that time:
  **26.09** (September 2026); the next, **26.12**, was planned for mid-December
  2026.
- **flashrom**, cloned from `https://review.coreboot.org/flashrom.git` (same date).
- The cross-compiler versions pinned by `util/crossgcc/buildgcc` at that revision:
  **GCC 15.2.0**, **Clang 22.1.8**, **IASL 20251212**, **NASM 3.02**.

Hardware-compatibility claims cite the official status database at
<https://coreboot.org/status/> and the per-release notes at
<https://doc.coreboot.org/releases/>. Historical facts cite the coreboot history
page and the project mailing-list archives. Anything not so verified is labelled
**"Not verified against current upstream."**

# Prerequisites & recommended laboratory equipment {.unnumbered}

**Knowledge.** Comfortable on the GNU/Linux command line; able to read and write
C; familiar with `git`, `make`, and a cross-compiler toolchain; basic computer
architecture (CPU, memory, PCI, interrupts).

**Build host.** A modern x86-64 GNU/Linux machine (Debian, Ubuntu, Fedora, or Arch
are documented here), ~30 GB free disk, 8 GB+ RAM, and a working network for the
first build (to fetch toolchain sources and submodules).

**Hardware lab (optional but recommended).**

| Item | Purpose |
|---|---|
| A *supported* development board (e.g. PC Engines APU2, an older Chromebook, a Lenovo ThinkPad on the list, or QEMU-only to start) | A safe target to build and flash |
| External SPI programmer (CH341A, or a Raspberry Pi, or a Dediprog SF-series) | Read/write flash out-of-band; recover a brick |
| SOIC-8 / SOIC-16 test clip + jumper wires | Attach to the flash chip without desoldering |
| USB-TTL serial adapter (3.3 V) | Capture the firmware console (`EARLY_SERIAL`) |
| Multimeter; anti-static strap | Verify voltages; avoid ESD damage |

# Learning objectives {.unnumbered}

After working through this book you will be able to: explain why coreboot exists
and how it differs from BIOS/UEFI; describe coreboot's stages, CBFS, and payload
model; evaluate and select hardware for a coreboot project using the official
status database; set up a reproducible build environment; verify the integrity and
provenance of the source; configure and build a firmware image for a supported
board; inspect and modify CBFS; write, apply, and upstream a patch; understand the
steps involved in porting to new hardware; safely back up, flash, and recover
firmware with `flashrom` and an external programmer; debug a boot failure over
serial and the CBMEM console; and reason about firmware security (verified and
measured boot, write protection, Boot Guard/PSB).

# List of figures {.unnumbered}

Figures are auto-numbered sequentially in the order they appear. Key figures
include the firmware/payload landscape (Part I), the boot sequence and stage
pipeline (Part II), the physical-memory and SPI-flash layouts (Parts II & VIII),
the CBFS image layout (Part III), the verified-boot sequence (Part III), the build
data-flow (Part VI), and the external-programmer recovery wiring (Part VIII).

# List of tables {.unnumbered}

Tables are auto-numbered sequentially. Key tables include the BIOS/UEFI/coreboot
comparison (Part I), the stage responsibilities table (Part II), the payload
comparison matrix (Part III), the hardware-status taxonomy and compatibility table
(Part IV), the distribution build-dependency tables (Part V), and the firmware
project comparison (Part X).

# Abbreviations {.unnumbered}

**ACPI** Advanced Configuration and Power Interface ·
**AGESA** AMD Generic Encapsulated Software Architecture ·
**CAR** Cache-as-RAM ·
**CBFS** coreboot Filesystem ·
**EC** Embedded Controller ·
**FSP** (Intel) Firmware Support Package ·
**IFD** Intel Flash Descriptor ·
**ME** (Intel) Management Engine ·
**MMIO** Memory-Mapped I/O ·
**PSP** (AMD) Platform Security Processor ·
**POST** Power-On Self-Test ·
**SMM** System Management Mode ·
**SoC** System-on-Chip ·
**SPI** Serial Peripheral Interface ·
**TPM** Trusted Platform Module ·
**UEFI** Unified Extensible Firmware Interface.
A full glossary appears in Part XII.
