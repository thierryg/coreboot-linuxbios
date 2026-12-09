# Memory Architecture and Cache-as-RAM

The hardest conceptual hurdle in x86 firmware is this chicken-and-egg problem: C
code needs RAM for its stack and variables, but at reset there *is* no RAM — DRAM
has not been initialized, and initializing it is itself a substantial C program.
coreboot's answer on x86 is **Cache-as-RAM (CAR)**. This chapter explains CAR, the
DRAM bring-up it enables, and the physical-memory layout coreboot hands to the OS.

## The CPU reset state and the "no RAM" problem

At the reset vector the CPU has: no initialized DRAM, caches disabled, 16-bit real
mode, and essentially no scratch storage beyond a handful of registers. You cannot
run meaningful C in that state — there is nowhere to put a stack. Historically,
firmware wrote early code in assembler that kept everything in registers, which does
not scale to the complexity of modern memory training.

## Cache-as-RAM (CAR)

The trick: the CPU's **L1/L2 cache** is SRAM, and it exists and works long before
DRAM does. coreboot configures the cache to behave as a small, private,
general-purpose RAM — typically by setting up Memory Type Range Registers (MTRRs)
and the No-Eviction Mode / cache controls so that a chosen address range is backed
by cache lines that are never evicted to a (nonexistent) memory. The result is a few
tens to a few hundred kilobytes of usable scratch RAM. With that, the **bootblock**
and **romstage** get a real C stack and can run the complex code that trains DRAM.

```text
Reset ──► bootblock sets up CAR ──► C stack available in cache
      ──► romstage runs DRAM init/training in C (using CAR)
      ──► DRAM ready ──► postcar tears down CAR, switches stack to real DRAM
      ──► ramstage runs entirely from DRAM
```

![Cache-as-RAM lifecycle as a sequence: the early stages borrow the CPU cache as scratch RAM to run the DRAM-training code, then migrate the stack into real memory once DRAM is up.](figures/car-sequence.svg)

Two consequences matter in practice:

- **CAR is small and precious.** Early stages must be frugal with stack and globals.
  Blowing the CAR budget is a classic porting bug (random early hangs).
- **The CAR→DRAM transition is delicate.** Once DRAM is up, execution and the stack
  must migrate without losing the data computed so far. Older coreboot "migrated"
  CAR globals explicitly; modern code (`NO_CAR_GLOBAL_MIGRATION`,
  `C_ENVIRONMENT_BOOTBLOCK`) handles this more cleanly. `CONFIG_POSTCAR_STAGE` names
  the stage that performs the handover.

::: note
ARM, ARM64, and RISC-V typically have **on-chip SRAM** available at reset, so they
run early stages there directly and skip the CAR mechanism entirely. CAR is an x86
coping strategy, not a universal coreboot concept.
:::

## DRAM initialization and training

Bringing up DDR memory is the most intricate, most platform-specific, and most
failure-prone part of firmware. In outline:

1. **Read SPD.** Each DIMM (or soldered-down memory) carries a **Serial Presence
   Detect** EEPROM over I²C/SMBus describing its geometry, speed grades, and timing
   parameters. On soldered memory, coreboot ships the SPD data as a file (see the
   `spd/` tree and `util/spd_tools`).
2. **Configure the controller.** Program the memory controller with the organization
   and timings.
3. **Train the PHY.** At multi-gigatransfer speeds, signal timing must be calibrated
   per-board, per-boot: read/write leveling, DQS gating, Vref tuning. This
   **training** is iterative and is why first boot after a memory change can be
   slow.
4. **Verify and map.** Run basic memory tests, then establish the physical address
   map.

On modern Intel platforms this entire step is performed by the closed **FSP-M**
(FSP Memory) blob that coreboot calls into; on AMD it is **AGESA**/openSIL. coreboot
supplies the board's memory parameters (from the devicetree and SPD) and consumes the
result. On older, fully-open platforms (e.g. Sandy/Ivy Bridge via `native raminit`),
coreboot does the training itself in open code — which is exactly why those
platforms are the darlings of blob-free projects.

::: tip
To cut boot time, trained memory parameters can be cached in flash (an
`MRC_CACHE`/`RW_MRC_CACHE` region) and reused on subsequent boots, skipping full
retraining unless the configuration changes. This region is part of flash layout
planning (Chapter 28).
:::

## Physical memory layout and the handoff to the OS

Once DRAM is up, coreboot builds a **physical address map** and reserves regions
that the OS must not treat as free RAM. A representative x86 layout:

![A representative x86 physical-memory map after coreboot has run: usable DRAM for the OS, with reserved regions for firmware tables, framebuffer, CBMEM, SMRAM, and the memory-mapped flash and MMIO apertures below 4 GiB.](figures/memory-map.svg)

Key reserved regions and concepts:

- **MMIO hole below 4 GiB.** Device registers, the local APIC, the I/O-APIC, the PCIe
  configuration space (ECAM/MCFG), and the memory-mapped SPI flash all occupy
  physical addresses just below 4 GiB. DRAM that would overlap this hole is remapped
  above 4 GiB (**memory reclaim/remap**).
- **CBMEM.** A region at the top of usable low memory where coreboot keeps data that
  must survive to the payload/OS: the console ring buffer, timestamps, the coreboot
  tables, ACPI, and the romstage→ramstage handoff blob. `cbmem` (the host tool,
  `util/cbmem`) reads it from Linux after boot.
- **SMRAM (TSEG).** A protected region carved out for SMM handlers, locked so even
  the OS cannot see it.
- **ACPI/reserved.** Space for the generated ACPI tables and other firmware-reserved
  ranges, reported to the OS as "reserved" in the memory map (`e820` on x86).
- **Framebuffer.** If coreboot initialized graphics, the linear framebuffer is
  reserved and advertised to the payload/OS.

coreboot communicates this map to the OS through the standard mechanisms (the e820
map constructed by the payload from coreboot tables, plus ACPI), so Linux sees a
correct, consistent view of what is RAM, what is MMIO, and what is reserved.

## MMIO, DMA, and reserved memory in brief

- **MMIO** (memory-mapped I/O) is how firmware and the OS talk to devices: device
  registers appear as physical addresses. coreboot assigns these windows during
  resource allocation (Chapter 4) and records them in ACPI.
- **DMA** lets devices read/write memory directly; firmware sets up the fabric so
  DMA works and, on secure platforms, configures the IOMMU/VT-d so DMA can be
  constrained (relevant to DMA-attack mitigation, Chapter 12).
- **Reserved memory** is any physical range the OS must leave alone: firmware tables,
  framebuffer, SMRAM, and vendor-reserved areas. Getting these ranges exactly right
  is essential — an OS that stomps on a reserved region, or firmware that forgets to
  reserve one, produces subtle, nasty bugs.

## Takeaways

- **Cache-as-RAM** solves the x86 "no RAM at reset" problem by using the CPU cache as
  scratch memory so that DRAM-training C code can run; non-x86 ports use on-chip SRAM
  instead.
- **DRAM training** is the most platform-specific step and, on modern x86, is done by
  closed **FSP-M/AGESA**; open **native raminit** exists only on select older
  platforms.
- coreboot hands the OS a carefully constructed **physical-memory map** with reserved
  regions for **CBMEM, SMRAM, ACPI, framebuffer, and the sub-4 GiB MMIO hole** — the
  correctness of which underpins everything the OS does afterward.
