# coreboot Compared with Other Firmware Projects

The firmware ecosystem is full of projects that are *related* but not *equivalent*. This
chapter places coreboot among them, scope by scope, so you can choose correctly and avoid
category errors (the most common being "coreboot vs. UEFI," which compares a firmware core
with a monolithic firmware + interface).

## The projects and their scopes

| Project | What it is (scope) | Development model |
|---|---|---|
| **coreboot** | Open **firmware core**: silicon init, then hand off to a payload | GPL-2.0, Gerrit, community+vendors |
| **UEFI** | A **specification** (interface + environment) | UEFI Forum (standard) |
| **TianoCore / edk2** | The reference **UEFI implementation** (open) | Open, Intel-led |
| **LinuxBoot** | A **payload**: Linux kernel + userspace as the boot environment | Open, hyperscale-driven |
| **Heads** | A measured-boot **runtime/payload** for tamper-evident laptops | Open, security-focused |
| **Libreboot** | A **distribution of coreboot** with only blob-free configs | Open, FSF-aligned |
| **oreboot** | A **coreboot-like core rewritten in Rust**, blob-free focus | Open, Rust |
| **OpenSIL** | AMD's open **silicon-init library** (replaces/augments AGESA) | AMD, open direction |
| **U-Boot** | A **bootloader/monitor** (also usable as a coreboot payload) | Open, embedded-centric |

## How they relate (not compete)

- **coreboot + payload vs. monolithic UEFI.** The honest comparison. A vendor UEFI firmware
  does silicon init *and* provides the UEFI environment in one closed blob. coreboot does
  silicon init and loads a payload — which can be **edk2** to provide UEFI. So coreboot and
  UEFI are not alternatives at the same layer; coreboot can *host* UEFI.
- **edk2 is an implementation of UEFI**, not a separate category; as a coreboot payload it adds
  UEFI on top of coreboot's init.
- **LinuxBoot and Heads are payloads** — they replace the *boot environment*, not coreboot's
  silicon init. You run coreboot *plus* LinuxBoot or Heads.
- **Libreboot is coreboot** with a blob-free policy and friendlier packaging — same core,
  curated to specific blob-free-capable boards.
- **oreboot** reimplements the *core* idea in Rust with a hard no-blob stance; smaller hardware
  support, different safety properties.
- **OpenSIL** changes what coreboot *calls* for AMD silicon init (toward open), rather than
  competing with coreboot.
- **U-Boot** overlaps as a bootloader; on coreboot it is one payload choice; on many ARM boards
  U-Boot is itself the platform firmware (a different stack).

## Choosing among them

- Want **open, minimal firmware** and to pick your boot interface → **coreboot** (+ the right
  payload).
- Need a **UEFI environment** → coreboot + **edk2**, or vendor UEFI if coreboot is not ported.
- **Hyperscale/servers**, boot policy in Linux → coreboot + **LinuxBoot**.
- **Maximally blob-free on supported hardware** → **Libreboot** (coreboot-based) or, bleeding-
  edge/Rust, **oreboot**.
- **Tamper-evident secure laptop** → coreboot + **Heads**.
- **Embedded/ARM** → often **U-Boot** as firmware, or coreboot where ported.

## Security-model comparison in brief

- **coreboot:** small TCB, open, reproducible; vboot/measured boot; but depends on closed
  FSP/AGESA + ME/PSP on modern x86.
- **UEFI (vendor):** large TCB, mostly closed; Secure Boot; bigger attack surface.
- **Heads/Libreboot:** push toward measured/blob-free trust at the cost of hardware breadth.
- **oreboot:** memory-safety (Rust) and no-blob goals, least hardware support today.

## Takeaways

- Keep **scopes** straight: coreboot is a **firmware core**; UEFI/edk2, LinuxBoot, Heads,
  U-Boot operate at the **interface/payload** layer; Libreboot/oreboot are **core
  distributions/reimplementations**.
- The real comparison is **coreboot + payload vs. monolithic vendor UEFI** — and coreboot can
  *host* UEFI via edk2.
- Choose by **what you need at which layer** (open core, UEFI interface, server boot policy,
  blob-freeness, tamper-evidence), not by treating different-scope projects as drop-in rivals.
