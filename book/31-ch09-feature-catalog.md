# Complete Feature Catalog

This chapter is a reference catalog of coreboot's major features and subsystems. It is
deliberately a *map*, not a deep dive — the biggest features (CBFS, payloads, security)
get their own chapters next. For each feature the catalog notes its purpose, where it
lives in the tree, how it is configured, and its main limitation. Treat "relevant
source" paths as starting points for reading the code.

::: note
Feature availability is **per-platform** and controlled by Kconfig. A feature existing
in the tree does not mean your board enables or supports it. Always check the board's
Kconfig and the status database (Chapter 14).
:::

## Boot and image features

| Feature | Purpose | Config / source | Main limitation |
|---|---|---|---|
| **Minimal firmware** | Do only required init, hand off fast | core design; `src/lib`, `src/device` | Features you drop must be replaced by a payload |
| **Fast boot** | Low boot latency | timestamps (`cbmem -t`); `MRC_CACHE` | Depends on blob/training time you don't control |
| **Multiple payloads** | Choose boot interface (BIOS/UEFI/direct) | `payloads/`, `CONFIG_PAYLOAD_*` | One primary payload per image (can chain) |
| **CBFS** | Flat filesystem in flash for all components | `src/lib/cbfs*`, `util/cbfstool` | Not a general writable FS; append model |
| **Serial console** | Primary debug output | `CONSOLE_SERIAL`, `src/console` | Needs a UART exposed on the board |
| **CBMEM console** | Post-boot log readable from Linux | `CONSOLE_CBMEM`, `util/cbmem` | Lost on hard power cycle |
| **Reproducible builds** | Bitwise-identical rebuilds | pinned `util/crossgcc`; `SOURCE_DATE_EPOCH` | Requires matching toolchain |

## Silicon and platform init

| Feature | Purpose | Config / source | Main limitation |
|---|---|---|---|
| **Memory init** | Train and map DRAM | FSP-M / AGESA / native; `src/soc`, `src/northbridge` | Closed blob on modern x86 |
| **Microcode integration** | Apply CPU errata updates | `3rdparty/intel-microcode`, CBFS | Vendor-signed, opaque |
| **PCI/PCIe enumeration** | Discover & allocate devices | `src/device/` | — (this is open, generic) |
| **Intel platform init (FSP)** | SoC bring-up on Intel | `3rdparty/fsp`, `src/soc/intel` | Closed; UPD-configured |
| **AMD platform init (AGESA/openSIL)** | SoC bring-up on AMD | `3rdparty/amd_blobs`, `src/soc/amd` | AGESA closed; openSIL maturing |
| **ARM/RISC-V support** | Non-x86 platforms | `src/arch/{arm,arm64,riscv}`, `src/soc` | No CAR complexity; different payload set |
| **Graphics init** | Framebuffer before OS | `libgfxinit`, GOP/VGA option ROM | Option ROM closed; libgfxinit Intel-centric |
| **Hardware diagnostics** | POST codes, memory tests | port 0x80; `src/lib` | Board must expose indicators |

## Firmware services and tables

| Feature | Purpose | Config / source | Main limitation |
|---|---|---|---|
| **ACPI** | Describe platform to the OS | `src/acpi`, board `.asl` | AML bugs surface as OS/suspend failures |
| **SMBIOS** | System inventory for the OS | `src/lib/smbios.c` | Mostly descriptive |
| **SMM** | Privileged runtime handlers | `CONFIG_SMM_*`, `src/cpu/x86/smm` | x86-only; security-sensitive |
| **coreboot tables** | Pass memory/framebuffer/log to payload | `src/lib/coreboot_table.c` | Payload must understand them |

## Security features (previewed here, detailed in Chapter 12)

| Feature | Purpose | Config / source | Main limitation |
|---|---|---|---|
| **Verified Boot (vboot)** | Reject tampered next stages | `CONFIG_VBOOT`, `src/security/vboot`, `3rdparty/vboot` | Needs RW/RO flash layout, keys |
| **Measured Boot** | Record what ran into a TPM | `CONFIG_TPM_MEASURED_BOOT`, `src/security/tpm` | Needs a TPM; attestation is OS-side |
| **TPM integration** | Root of trust for storage/measure | `src/security/tpm`, `tcg` | TPM presence/bus varies |
| **Firmware write protection** | Lock the RO region | flash WP + `src/security/lockdown` | Hardware/descriptor dependent |
| **Intel Boot Guard / AMD PSB** | Vendor-anchored verified boot | `src/security/intel`, PSP | Vendor-fused; can conflict with openness |
| **Firmware recovery** | Recover a bad RW update | vboot A/B + RO recovery | Requires the layout up front |

## Development and quality features

| Feature | Purpose | Config / source |
|---|---|---|
| **Kconfig configuration** | Select board/features/payload | `make menuconfig`, `Kconfig` |
| **Cross-toolchain** | Deterministic, pinned compilers | `util/crossgcc` (GCC 15.2.0, Clang 22.1.8, IASL 20251212, NASM 3.02) |
| **Static analysis / lint** | Enforce style and catch bugs | `util/lint`, `make lint` |
| **Unit tests** | Host-side tests of coreboot code | `tests/`, cmocka (`3rdparty/cmocka`) |
| **Fuzzing** | Robustness testing | `util/fuzz-tests` |
| **QEMU targets** | Build/test without hardware | `mainboard/emulation/qemu-*` |
| **Docker images** | Reproducible build containers | `util/docker` |

## How to read the catalog against a real board

A practical workflow: pick the board directory, read its `Kconfig` to see which of
these it `select`s, run `make menuconfig` to see which are toggleable, and consult the
release notes and status page for caveats. The rest of the book expands the features
that carry the most engineering weight.

## Takeaways

- coreboot's feature set spans **image/boot mechanics, silicon init, firmware tables,
  security, and developer tooling** — but every feature is **gated by Kconfig and
  platform support**.
- The features with the deepest engineering consequences — **CBFS, payloads, and
  security** — are the subjects of the next three chapters.
