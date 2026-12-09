# Understanding Firmware Architecture

Before diving into coreboot specifically, this chapter establishes the vocabulary
and the mental model that the rest of the book assumes: what firmware *is*, how it
differs from the neighboring layers it is constantly confused with, and the
canonical sequence of events between power-on and the operating system.

## What firmware is — and what it is not

**Firmware** is software stored in non-volatile memory on a device and executed by
that device's processor to make the hardware usable. On a PC, the platform firmware
lives in a **SPI NOR flash** chip on the mainboard and is executed by the main CPU
starting at the reset vector. Its defining responsibility is **bring-up**: taking
silicon that powers on in a minimal, barely-functional state and turning it into a
platform that can load and run general-purpose software.

It is worth being precise about four distinctions that cause endless confusion.

- **Firmware vs. operating system.** The OS manages resources *for applications*
  over the machine's whole runtime; firmware exists mainly to *reach* the OS and
  then largely steps aside (a small amount of firmware — ACPI methods, SMM
  handlers, UEFI runtime services — survives into OS runtime). Firmware runs with
  no scheduler, no virtual memory at first, and often no RAM at all for its first
  instructions.
- **Firmware vs. bootloader.** A bootloader (GRUB, systemd-boot, U-Boot used as a
  loader) selects and loads an OS kernel. In coreboot's model this is the
  *payload's* job, not the firmware core's. The firmware's job ends when it hands a
  initialized platform to the payload. The boundary is architectural, and coreboot
  draws it sharply.
- **Firmware vs. microcode.** **CPU microcode** is an even lower layer: encrypted,
  vendor-signed updates to the processor's own instruction-decoding and errata
  fixes, loaded *by* firmware early in boot but opaque to it. Firmware carries and
  applies microcode; it does not implement it.
- **BIOS vs. UEFI.** Both are *kinds* of firmware (plus interface). "BIOS" loosely
  means the legacy 16-bit model; "UEFI" means the modern specification-driven
  model. coreboot is neither — it is a firmware *framework* that can present a BIOS
  interface (via SeaBIOS) or a UEFI interface (via edk2) as a payload.

## The power-on and reset sequence

When power becomes stable, a platform does not simply "start the CPU." A modern
x86 SoC runs an elaborate, partly-hidden sequence before the main core fetches its
first instruction:

1. **Power sequencing.** Voltage regulators bring up rails in a defined order. On
   many platforms an **embedded controller (EC)** or the chipset's power-management
   logic supervises this and asserts/deasserts reset.
2. **Hidden security cores run first.** On Intel, the **Management Engine (ME)**
   inside the Platform Controller Hub initializes and validates part of the flash
   *before* the x86 core is released from reset. On AMD, the **Platform Security
   Processor (PSP)**, an ARM core, plays the analogous role and actually loads the
   earliest x86 boot code. This means that on current x86, *the first firmware code
   to run is not coreboot and not even x86* — a fact with deep security
   implications (Part III, Chapter 12).
3. **The x86 core is released** and begins fetching at the **reset vector**,
   physical address `0xFFFFFFF0`, in 16-bit real mode, with caches disabled and no
   DRAM initialized.
4. **The reset vector jumps** into the start of the firmware's first stage. In
   coreboot this is the **bootblock**.

::: note
The implication of steps 2–3 is that "coreboot controls the boot" is only true
*from the x86 reset vector onward*. Everything the ME/PSP does first is vendor
firmware. Chapter 6 and Chapter 12 return to exactly where this boundary sits.
:::

## From reset vector to operating system

With the x86 core running, firmware performs a recognizable progression. The
details differ between coreboot and UEFI, but the *phases* are universal:

- **Minimal CPU setup.** Get the core into a usable state: load microcode, set up a
  temporary stack, switch toward 32-/64-bit operation. On x86 there is no RAM yet,
  so this stage runs with **Cache-as-RAM** (Chapter 5).
- **Memory initialization.** The single most intricate step: detect DRAM modules
  (read their SPD EEPROMs), run **memory training** to calibrate the high-speed
  signaling, and map the DRAM into the physical address space. Until this
  succeeds, there is effectively no main memory.
- **Early chipset and console.** Bring up just enough of the chipset to get a debug
  console (typically a UART). coreboot's console appearing is the first sign of life
  an engineer looks for.
- **Hardware enumeration.** Walk the buses — principally **PCI/PCIe** — discovering
  devices and reading their resource requirements (Base Address Registers).
- **Resource allocation.** Assign MMIO windows, I/O ports, bus numbers, and
  interrupts so that every device has a non-overlapping place in the address space.
- **Device initialization.** Run per-device init: GPIOs, clocks, SATA/NVMe, USB,
  the graphics controller (optionally running a VGA/GOP option ROM or
  `libgfxinit`), audio, the TPM, the EC.
- **Firmware tables.** Build the data structures the OS will consume: **ACPI**
  tables (describing power management, interrupts, and devices), **SMBIOS**
  (describing the system inventory), and on x86 the legacy tables an OS may still
  expect.
- **Boot-device selection and handoff.** Transfer control to the next stage — in
  coreboot, the **payload**, which then selects and launches the OS.

![The coreboot boot sequence as a message flow: the CPU starts in ROM, climbs out through the bootblock and romstage using Cache-as-RAM, trains DRAM, runs ramstage from real memory to build tables, and finally loads a payload that boots the OS.](figures/boot-sequence.svg)

## The x86 reset vector in detail

Because the reset vector drives so much of coreboot's x86 complexity, it is worth
one more level of detail. At reset the CPU's `CS:IP` is set so that fetches begin at
`0xFFFFFFF0` — sixteen bytes below the top of the 32-bit address space — yet the
segment base makes it behave like real-mode `F000:FFF0`. The flash chip is mapped
just below `4 GiB` so that this address lands in the firmware ROM. The sixteen
bytes there are only enough room for a `jmp` to the real entry point.

From there coreboot must: switch from real mode to protected (and eventually long)
mode, enable the caches it will abuse as RAM, and establish a C execution
environment (a stack and initialized globals) — all before a single line of
ordinary C can run comfortably. ARM, ARM64, and RISC-V have no such legacy baggage:
they start in a flat 32-/64-bit mode, which is why coreboot's non-x86 ports have a
noticeably simpler early path.

## ACPI and SMBIOS: the firmware/OS contract

Two table families deserve early mention because they are where firmware most
visibly affects the OS:

- **ACPI (Advanced Configuration and Power Interface)** is a set of tables and a
  bytecode language (AML) through which firmware describes the platform to the OS:
  which interrupts exist (MADT), where PCIe config space is (MCFG), how to sleep and
  wake (FADT, `_Sx`), and arbitrary device methods (DSDT/SSDT). A bug in
  firmware-generated ACPI shows up as a Linux boot failure, a device that does not
  resume from suspend, or a thermal-management problem.
- **SMBIOS (DMI)** is a flat table describing the system inventory — board model,
  BIOS version, memory slots — surfaced to Linux via `dmidecode` and
  `/sys/class/dmi`.

coreboot generates both, largely from the devicetree (Chapter 7) plus per-SoC code.
Getting them right is a recurring theme of porting and debugging (Chapters 27, 35).

## Takeaways

- Firmware's defining job is **silicon bring-up**, ending at a handoff; it is not a
  bootloader, an OS, or microcode, though it touches all three.
- On modern x86 the **true first code is a vendor security core** (ME/PSP), not
  coreboot — the open/closed boundary starts before the reset vector.
- The **universal boot phases** — CPU setup, memory init, enumeration, resource
  allocation, device init, table generation, handoff — map directly onto coreboot's
  stages, which the next chapters develop in full.
