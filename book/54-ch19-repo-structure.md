# Understanding the Repository Structure

To modify coreboot effectively you need a reliable mental index of the tree: what lives
where, and where to look to change a given behavior. This chapter is that index, verified
against the top of the tree at the reference revision.

## Top level

```text
coreboot/
├── src/           # the firmware source (all stages, all hardware support)
├── util/          # host-side tools (cbfstool, ifdtool, sconfig, crossgcc, …)
├── payloads/      # payload integration (external/*) and libpayload
├── 3rdparty/      # submodules: blobs, fsp, amd_blobs, vboot, microcode, …
├── Documentation/ # the docs (Sphinx) published at doc.coreboot.org
├── configs/       # saved defconfigs (e.g. CI/board configurations)
├── spd/           # serial-presence-detect data for soldered memory
├── tests/         # host-side unit tests (cmocka)
├── LICENSES/      # license texts (project is GPL-2.0-only)
└── Makefile       # top-level build entry
```

## Inside `src/` — where firmware behavior lives

Verified subdirectories and what each is *for* when you want to change behavior:

```text
src/
├── arch/         # per-ISA early/entry code: x86, arm, arm64, riscv, ppc64
├── cpu/          # non-SoC CPU-family code (microcode, per-core init)
├── soc/          # modern System-on-Chip support (intel/*, amd/*, mediatek/*, qualcomm/*, …)
├── northbridge/  # legacy memory-controller side (pre-SoC platforms)
├── southbridge/  # legacy I/O side (pre-SoC platforms)
├── superio/      # Super I/O chips (legacy serial/PS2/HWMON/GPIO)
├── ec/           # embedded controllers (laptops, Chrome EC)
├── mainboard/    # per-board glue — 66 vendor directories
├── drivers/      # cross-cutting device drivers (spi, i2c, usb, tpm, pcie, …)
├── device/       # the device model: PCI/PCIe enumeration & resource allocation
├── acpi/         # ACPI table-generation helpers
├── security/     # vboot, tpm, tcg, memory clearing, lockdown, intel security
├── console/      # firmware console (serial, CBMEM, log levels)
├── lib/          # stage loading, CBFS, memory layout, common runtime
├── commonlib/    # code/headers shared across stages and host tools
├── include/      # public headers
├── sbom/         # software bill-of-materials support
└── vendorcode/   # vendor-provided code: amd, intel, google, siemens, eltan, …
```

## "I want to change X — where do I look?"

A lookup table from intent to location:

| To change… | Look in |
|---|---|
| A specific board's config/topology/GPIO | `src/mainboard/<vendor>/<board>/` |
| SoC behavior (clocks, PCIe, FSP glue) | `src/soc/<vendor>/<soc>/` |
| Legacy chipset behavior | `src/northbridge/…`, `src/southbridge/…` |
| A device driver (SPI/I²C/TPM/USB/PCIe) | `src/drivers/<class>/…` |
| PCI enumeration / resource allocation | `src/device/` |
| Verified/measured boot, TPM, lockdown | `src/security/` |
| Console / logging / CBMEM console | `src/console/` |
| CBFS, stage loading, memory layout | `src/lib/` |
| ACPI generation | `src/acpi/` + board `.asl` |
| A host tool (cbfstool/ifdtool/sconfig) | `util/<tool>/` |
| A payload integration | `payloads/external/<payload>/` |
| Build/toolchain | top `Makefile`, `Makefile.inc`, `util/crossgcc/` |

## Inside `util/` — the host tools you will use

Verified tools of daily relevance (full reference in Chapter 42): `cbfstool`, `ifdtool`,
`nvramtool`, `superiotool`, `inteltool`, `intelmetool`, `amdfwtool`, `me_cleaner`,
`cbmem`, `futility` (vboot signing), `sconfig` (devicetree compiler), `crossgcc`
(toolchain), `board_status`, `docker`, `lint`, `spd_tools`, `intelp2m` (GPIO conversion),
`autoport` (porting helper).

![The coreboot source tree mapped to the architecture: generic enumeration/allocation in device/, hardware specifics in soc/ (or north/southbridge), board glue in mainboard/, host tools in util/, and vendor/blob inputs in 3rdparty/.](figures/repo-tree.svg)

## Where engineers spend their time

In practice, three areas dominate real work:

- **`src/mainboard/<board>/`** — almost all *porting* and *per-board* work.
- **`src/soc/<soc>/`** — SoC bring-up, FSP/AGESA integration, GPIO/clock plumbing.
- **`util/` + `Documentation/`** — tooling and the authoritative how-tos.

Keep `Documentation/` (same tree, published at `doc.coreboot.org`) open alongside the
code: `getting_started/`, `tutorial/`, `mainboard/`, and `soc/` are the maps that match
this territory.

## Takeaways

- The tree cleanly separates **generic mechanism** (`device/`, `lib/`, `console/`,
  `acpi/`) from **hardware specifics** (`soc/`, `north/southbridge/`, `superio/`, `ec/`)
  and **per-board glue** (`mainboard/`).
- Use the **intent → location** table to navigate; most work happens in
  **`mainboard/`**, **`soc/`**, and **`util/`**.
- `Documentation/` ships in the same repo and is the authoritative companion to the code.
