# ACPI and Operating System Integration

::: note
**Chapter outline (foundation release).** The scope, authoritative sources, and key points
are given; the full treatment expands from these without restructuring.
:::

**Scope.** How coreboot generates the firmware tables Linux consumes, and how to debug
their effects.

- **The tables:** DSDT and SSDT (device methods, AML), **MADT** (interrupt controllers/APICs),
  **MCFG** (PCIe ECAM base), **FADT** (power management, `_Sx`), **HPET**, and TPM tables.
- **Generation path:** much of the DSDT/SSDT is emitted from the **devicetree** (Chapter 7)
  via per-device `acpi_fill_ssdt`/`acpi_name` ops, supplemented by board `.asl`.
- **OS interaction:** how Linux parses these (`/sys/firmware/acpi`, `acpidump`, `dmesg` ACPI
  errors), device enumeration, and PCI resource allocation handoff.
- **Debugging:** `acpidump`/`iasl -d` to disassemble, matching firmware intent to OS behavior;
  symptoms of bad ACPI (no S3 resume, missing devices, thermal/interrupt problems).

**Authoritative sources.** `src/acpi/`, board `dsdt.asl`, `Documentation/acpi/`, the ACPI
specification, and the Linux ACPI documentation.

**Key points.** Firmware ACPI is the *contract* with the OS; most "Linux doesn't see my
device / won't suspend" bugs are firmware-table bugs, and the same devicetree that allocates
resources also describes them to the OS.

# coreboot and Virtualization

::: note
**Chapter outline (foundation release).**
:::

**Scope.** Using virtual platforms to develop and test coreboot — and the hard line between
that and hardware qualification.

- **QEMU targets:** `mainboard/emulation/qemu-q35`, `qemu-i440fx`, and non-x86 emulation
  targets for building/booting coreboot with no hardware (Chapters 21, 34).
- **Virtual firmware development:** fast iteration, `gdb` source-level debugging, payload and
  table development.
- **OVMF vs. coreboot+edk2:** how virtualized UEFI (OVMF) relates to coreboot's edk2 payload;
  SeaBIOS as a QEMU firmware vs. as a coreboot payload.
- **Automated testing / CI:** QEMU boots in pipelines; `util/abuild` and `what-jenkins-does`.

**Authoritative sources.** `mainboard/emulation/*`, `Documentation/`, QEMU docs.

**Key points.** Virtualization is excellent for *logic, payload, and table* work and for CI,
but the virtual platform is **not your silicon** — memory training, GPIOs, blobs, and power
behavior must be validated on real hardware before production.

# Performance Engineering

::: note
**Chapter outline (foundation release).**
:::

**Scope.** Measuring and reducing boot time.

- **Profiling:** `cbmem -t` timestamps attribute milliseconds to phases (CAR, memory training,
  FSP phases, PCI enumeration, payload load).
- **The big costs:** DRAM training (cache it in `MRC_CACHE`/`RW_MRC_CACHE`), FSP/AGESA time,
  option-ROM execution, and payload size/decompression.
- **Levers:** trained-memory caching, compression choices (LZMA vs LZ4 trade size for CPU),
  disabling unneeded devices/option ROMs, a lean payload, parallelizing where the platform
  allows.
- **Limits:** blob time (FSP/AGESA) is largely outside your control; measure before and after
  every change.

**Authoritative sources.** `util/cbmem`, `Documentation/`, board timing reports.

**Key points.** Measure with `cbmem -t`, attack the largest phase first (usually memory),
cache training results, and keep the payload small; do not optimize blind.

# Firmware Security Auditing

::: note
**Chapter outline (foundation release).** Complements Chapter 12 (security architecture).
:::

**Scope.** Auditing a built or deployed coreboot image.

- **Image analysis:** `cbfstool print`/`extract` (what is in the image), `ifdtool -d` (regions
  and permissions), identifying embedded blobs (FSP, microcode, ME/PSP state).
- **Source-to-binary traceability:** reproducible builds to confirm the image matches audited
  source (Chapter 18); SBOM support (`src/sbom/`, `util/goswid`).
- **Configuration review:** is vboot on? is the RO region write-protected? is the descriptor/
  SPI locked? is DMA protection (VT-d/AMD-Vi) configured? is SMM locked?
- **Attack-surface & CVE review:** SMM handlers, payload attack surface, known coreboot/edk2/
  FSP CVEs, and the ME/PSP trust assumption.

**Authoritative sources.** `util/cbfstool`, `util/ifdtool`, `util/intelmetool`, `src/security/`,
coreboot security advisories, vendor advisories.

**Key points.** An audit checks *what is in the flash* (blobs, regions), *that it matches
source* (reproducibility/SBOM), and *that protections are actually enabled* (WP, locks, vboot,
DMA) — open firmware is only as secure as its configuration.
