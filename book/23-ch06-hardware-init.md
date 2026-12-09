# Hardware Initialization

Chapter 4 placed hardware init inside the stage model; this chapter walks the
*subsystems* coreboot brings up and, crucially, marks the **open/closed boundary**
for each — what coreboot does itself versus what it delegates to a vendor blob or an
external controller. That boundary is the single most important thing to understand
about modern coreboot, because it determines both what you can audit and what can go
wrong.

## CPU initialization and microcode

coreboot brings each CPU core out of reset, applies **microcode updates** (carried in
CBFS, from `3rdparty/intel-microcode` or AMD equivalents, applied early), sets up
MTRRs and paging, enables caches, and starts the application processors (APs) via the
standard SIPI sequence. Microcode itself is vendor-signed and opaque: coreboot
*delivers* it, it does not create it.

## Chipset / SoC and the silicon-init blobs

On modern x86 the memory controller, PCIe root complex, and most I/O are inside the
SoC and are initialized by closed vendor code that coreboot calls:

- **Intel — FSP (Firmware Support Package).** Distributed as `FSP-T` (temp-RAM/CAR
  setup), `FSP-M` (memory init), and `FSP-S` (silicon init). coreboot populates the
  FSP's `UPD` configuration structures (largely from the devicetree) and invokes each
  phase at the right stage. Source lives in `3rdparty/fsp`.
- **AMD — AGESA / openSIL.** AMD's silicon-init library. Historically AGESA (binary
  blobs in `3rdparty/amd_blobs`); AMD's newer **openSIL** is an effort to provide this
  as open, reviewable source — a significant direction for AMD openness, still
  maturing.

On older, pre-SoC platforms (e.g. Sandy/Ivy Bridge, some AMD), coreboot performs
chipset and even memory init in **native open code**. This is the dividing line that
makes certain boards "blob-reducible."

::: warning
Independent of coreboot, the **Intel ME** and **AMD PSP** run their own firmware from
the same flash. Tools such as `me_cleaner` (`util/me_cleaner`) can strip/neutralize
much of the ME on some generations, but neither can be fully removed on current
hardware. Treat them as always-present (Chapter 12).
:::

## Buses and storage: PCI/PCIe, SATA, NVMe, USB

Generic **PCI/PCIe enumeration** is coreboot's own open code (`src/device/`): it
walks buses, reads BARs, allocates MMIO/IO/bus-number resources, and sets up bridges.
Device-class bring-up (SATA/AHCI, NVMe, the USB host controllers) is partly SoC code
and partly generic drivers in `src/drivers/`. In the minimalist philosophy, coreboot
often does only enough to enumerate and hand off; the payload or OS driver does the
rest.

## Networking, graphics, and audio

- **Network controllers** are typically left for the payload/OS; coreboot mainly
  ensures they are enumerated and, for network boot, that a payload with a NIC driver
  (iPXE, edk2, LinuxBoot) is present.
- **Graphics** can be initialized three ways: run the video BIOS/GOP **option ROM**
  (closed), use coreboot's open **`libgfxinit`** (`3rdparty/libgfxinit`, Intel), or
  defer entirely to the OS driver. A coreboot-initialized **framebuffer** lets the
  payload draw a boot screen.
- **Audio** (HD Audio codecs) is described via ACPI and verb tables; actual use is
  the OS's job.

## GPIO, SPI, I²C, TPM, and the embedded controller

- **GPIOs** are configured early (often in the bootblock/romstage) because they gate
  power, straps, and signal routing. Board GPIO config is a big part of a port.
- **SPI/I²C controllers** are brought up to reach the flash, the TPM, SPD EEPROMs, and
  onboard sensors (`src/drivers/`).
- **TPM** (1.2 or 2.0, LPC/SPI/I²C) is initialized when verified/measured boot is
  enabled; coreboot extends PCRs with measurements (`src/security/tpm`, `tcg`).
- **Embedded controllers** (`src/ec/`) — especially the Chrome EC and laptop ECs — are
  separate microcontrollers with their own firmware; coreboot talks to them over a
  host interface for power, battery, keyboard, and thermal data.

## Who initializes what — a summary

| Subsystem | Who does it | Open or closed |
|---|---|---|
| Microcode delivery | coreboot (carries vendor blob) | blob applied by open code |
| CAR / temp RAM | coreboot (x86) or FSP-T | mostly open; FSP-T closed |
| DRAM training | FSP-M / AGESA, or native raminit | closed on modern x86; open on select older |
| PCI/PCIe enumeration & allocation | coreboot `device/` | **open** |
| SoC silicon init (clocks, PCIe RC, I/O) | FSP-S / AGESA, or native | closed on modern; open on older |
| GPIO, SPI, I²C, TPM, EC glue | coreboot drivers | **open** |
| Graphics init | option ROM / libgfxinit / OS | choice: closed / open / deferred |
| ME / PSP | vendor security core | **closed, always present** |
| ACPI/SMBIOS table generation | coreboot | **open** |

## Takeaways

- coreboot's **open code** owns enumeration, resource allocation, GPIO/SPI/I²C/TPM/EC
  glue, and table generation; **closed blobs** own modern DRAM/silicon init (FSP,
  AGESA) and the ever-present ME/PSP.
- The exact boundary is **platform-dependent** — older parts can be nearly blob-free,
  current parts cannot — which is why platform choice (Part IV) determines how open
  your firmware can actually be.
