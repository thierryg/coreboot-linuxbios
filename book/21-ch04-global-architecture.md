# Global Architecture

This chapter is the map of coreboot. It names every major component, explains the
order in which the pieces execute, and shows how the source tree is organized to
match. Later chapters zoom into the parts; here we build the overview that keeps
them coherent.

## The staged execution model

coreboot executes as a short series of **stages**, each a separately compiled
program stored as its own file in the flash image. Splitting boot into stages is
not bureaucratic: each stage runs in a *different execution environment*, so they
cannot share one binary.

| Stage | Runs in | Main responsibility |
|---|---|---|
| **bootblock** | ROM, Cache-as-RAM (x86) | First code after reset; minimal CPU/chipset setup; find & load the next stage from CBFS; bring up early console |
| **verstage** *(optional)* | CAR | Verified-boot root of trust: verify the integrity/signature of later stages before running them |
| **romstage** | Cache-as-RAM (x86) | Early silicon init; **DRAM initialization and training**; set up memory so later stages can run from RAM |
| **postcar** | Early DRAM | Tear down Cache-as-RAM and transition execution to real system memory |
| **ramstage** | System DRAM | Device enumeration, resource allocation, device init, **ACPI/SMBIOS table generation**, SMM setup; load the payload |
| **payload** | System DRAM | Boot policy: select and launch the OS (SeaBIOS, edk2, GRUB, LinuxBoot, depthcharge, …) |

The flow is **bootblock → (verstage) → romstage → postcar → ramstage → payload**.
On non-x86 architectures there is no Cache-as-RAM gymnastics (SRAM or an on-chip
boot RAM is available), so the romstage/postcar split is lighter, but the same
logical phases apply.

![The coreboot stage pipeline. Each box is a separately linked program loaded from CBFS; the environment it runs in (ROM/CAR vs. DRAM) is what forces the split.](figures/stage-pipeline.svg)

::: note
Whether a given stage exists and how it is laid out depends on Kconfig. Verified
boot (`CONFIG_VBOOT`) adds verstage; some platforms fold verstage into the
bootblock; `CONFIG_POSTCAR_STAGE` controls the explicit postcar stage; romstage can
be separate (`CONFIG_SEPARATE_ROMSTAGE`) or combined. The *concept* is stable even
as the exact stage set varies per board.
:::

## CBFS: the container that ties it together

All of those stage binaries, plus the payload, microcode, ACPI tables, option ROMs,
configuration, and arbitrary files, live inside the flash in the **coreboot
Filesystem (CBFS)** — a simple, flat, append-style archive. Early stages locate the
next stage by looking it up *by name* in CBFS. CBFS is important enough to get its
own chapter (Chapter 10); for now, treat it as "the filesystem inside the ROM."

## Hardware abstraction: SoC, CPU, chipset, mainboard

coreboot organizes hardware support into layers that compose. The newer, dominant
style is **SoC-centric**; the older style splits the chipset into northbridge and
southbridge. Both exist in the tree today because both classes of hardware are
supported.

- **`src/soc/<vendor>/<soc>`** — modern System-on-Chip support (e.g.
  `soc/intel/meteorlake`, `soc/amd/phoenix`). On an SoC, the memory controller,
  PCIe root, and most I/O are integrated, so one directory covers what used to be
  several chips.
- **`src/cpu/`** — CPU-family code for older, non-SoC parts (microcode handling,
  per-core init).
- **`src/northbridge/` and `src/southbridge/`** — the classic split for pre-SoC
  platforms (e.g. `northbridge/intel/sandybridge`): the northbridge held the memory
  controller and graphics link; the southbridge held the slow I/O.
- **`src/superio/`** — **Super I/O** chips: the legacy LPC-attached components that
  still provide serial ports, PS/2, hardware monitoring, and GPIOs on many boards.
- **`src/ec/`** — **embedded controllers** (notably on laptops and Chromebooks):
  separate microcontrollers handling power, battery, keyboard, and thermals.
- **`src/mainboard/<vendor>/<board>`** — the glue for a *specific* board: which SoC
  it uses, its **devicetree**, GPIO configuration, memory parameters, and board-
  specific quirks. This is what a *port* mostly consists of (Chapter 27).

## The devicetree and chip operations

coreboot represents the board's device topology in a declarative **devicetree**
(`devicetree.cb`), compiled at build time by the `sconfig` utility into C
structures. Each node is a `device` attached under a `chip` whose driver provides a
set of **chip operations** (`.enable_dev`, resource read/write, `.init`, ACPI fill).
Ramstage walks this tree to enumerate, allocate, and initialize. A real excerpt from
a current board (Google *rex*, an Intel Meteor Lake design) shows the style:

```text
chip soc/intel/meteorlake
    register "cnvi_wifi_core" = "true"
    register "gen1_dec" = "LPC_IO(0x800, 0x100)"
    register "usb2_ports[0]" = "USB2_PORT_EMPTY"
    device domain 0 on
        device ref igpu   on end
        device ref pcie_rp1 on end
        ...
    end
end
```

Chapter 7 is devoted to this language; the point here is that **board configuration
is data**, walked by generic code, not a pile of per-board C.

## Firmware tables and the OS handoff

In ramstage, after devices are initialized, coreboot builds the tables the OS and
payload consume — **ACPI** (DSDT/SSDT/MADT/MCFG/FADT…), **SMBIOS**, and the
**coreboot table** (`coreboot_table`) that records memory ranges, the framebuffer,
the CBMEM console location, and timestamps. It also reserves **CBMEM**, a region at
the top of usable DRAM where coreboot stashes data (the console log, timestamps,
ACPI, the romstage-to-ramstage handoff) that must persist to the payload and OS.
Then it loads and jumps to the payload.

## SMM and runtime remnants

On x86, ramstage also installs **System Management Mode (SMM)** handlers if
configured. SMM is a special, highest-privilege CPU mode entered via a System
Management Interrupt; its handlers live in a protected region (SMRAM) and are one of
the few pieces of coreboot that keep running *after* the OS boots. Because SMM is
invisible to the OS and extremely privileged, it is a security-sensitive subsystem
(Chapter 12).

## How the source tree maps to the architecture

Tying it together, the top of `src/` mirrors the architecture directly (verified
against upstream):

```text
src/
├── arch/        # per-ISA early code: x86, arm, arm64, riscv, ppc64
├── cpu/         # non-SoC CPU families
├── soc/         # modern System-on-Chip support (intel, amd, mediatek, qualcomm, …)
├── northbridge/ # legacy memory-controller side
├── southbridge/ # legacy I/O side
├── superio/     # Super I/O chips
├── ec/          # embedded controllers
├── mainboard/   # per-board glue (66 vendor directories)
├── drivers/     # cross-cutting device drivers (SPI, I2C, USB, TPM, PCIe, …)
├── device/      # the device model: PCI/PCIe enumeration, resource allocation
├── acpi/        # ACPI table generation helpers
├── security/    # vboot, TPM, memory clearing, lockdown, Intel security
├── console/     # the firmware console
├── lib/         # stage loading, CBFS, memory layout, common runtime
├── commonlib/   # headers/code shared across stages and host tools
├── include/     # public headers
└── vendorcode/  # vendor-provided code (amd, intel, google, siemens, …)
```

The separation of `device/` (generic enumeration/allocation) from `soc/` and
`mainboard/` (hardware specifics) is what lets one tree support everything from a
2008 ThinkPad to a 2026 AMD Turin server.

## Takeaways

- coreboot runs as **separately-compiled stages** because each runs in a different
  environment (ROM/CAR vs. DRAM); CBFS is the container that holds them.
- Hardware support **composes**: generic `device/` code walks a per-board
  **devicetree** that pulls in **SoC** (or northbridge/southbridge), **Super I/O**,
  and **EC** drivers.
- Ramstage is where the platform becomes real — **enumerate, allocate, init,
  generate tables (ACPI/SMBIOS), set up SMM, load the payload** — and the source
  tree's top level mirrors this architecture one-to-one.
