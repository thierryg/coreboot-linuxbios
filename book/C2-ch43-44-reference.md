# Configuration Reference

A categorized reference of frequently-used Kconfig symbols. **Do not treat this as
exhaustive or invent symbols** — the authoritative list is the `Kconfig` files in the tree and
`make menuconfig`'s help (`?`). Availability and exact names vary by board/SoC.

## Board, architecture, and payload

| Symbol (prefix `CONFIG_`) | Meaning |
|---|---|
| `BOARD_<VENDOR>_<MODEL>` | Select the mainboard (sets most defaults) |
| `VENDOR_<VENDOR>` | Select the mainboard vendor |
| `ARCH_X86` / `ARCH_ARM64` / `ARCH_RISCV` | Target architecture (usually implied by board) |
| `PAYLOAD_SEABIOS` / `_EDK2` / `_GRUB2` / `_LINUXBOOT` / `_NONE` | Payload selection |
| `PAYLOAD_FILE` / `PAYLOAD_...` options | Payload source/options |

## Console, logging, and debug

| Symbol | Meaning |
|---|---|
| `CONSOLE_SERIAL` | Enable serial console |
| `CONSOLE_CBMEM` | Keep the log in CBMEM (`cbmem -c`) |
| `DEFAULT_CONSOLE_LOGLEVEL` | Verbosity (`BIOS_EMERG`…`BIOS_SPEW`) |
| `CONSOLE_SERIAL_<BAUD>` / UART base options | Serial parameters |
| `DEBUG_*` | Various per-subsystem debug toggles |

## Memory, flash, and CBFS

| Symbol | Meaning |
|---|---|
| `COREBOOT_ROMSIZE_KB_<n>` | Flash image size |
| `CBFS_PREFIX` | CBFS path prefix for stages (`fallback`) |
| `POSTCAR_STAGE` | Explicit postcar stage (CAR→DRAM) |
| `C_ENVIRONMENT_BOOTBLOCK` / `NO_CAR_GLOBAL_MIGRATION` | Modern CAR handling |
| `MRC_CACHE` / `CACHE_MRC_SETTINGS` | Cache trained memory params (fast boot) |

## Security

| Symbol | Meaning |
|---|---|
| `VBOOT` | Verified boot |
| `VBOOT_SLOTS_RW_AB` / layout options | A/B RW slots |
| `TPM1` / `TPM2` | TPM stack |
| `TPM_MEASURED_BOOT` | Measured boot into PCRs |
| `BOOTMEDIA_LOCKDOWN_*` / `INTEL_*` lockdown | SPI/descriptor lockdown, Boot Guard |

## CPU/SoC/blobs

| Symbol | Meaning |
|---|---|
| `USE_BLOBS` | Allow pulling `3rdparty/blobs` |
| `FSP_*` (Intel) | FSP integration/paths/UPD options |
| AMD AGESA / openSIL options | AMD silicon-init integration |
| `CPU_MICROCODE_*` | Microcode inclusion |

## Build system

| Symbol | Meaning |
|---|---|
| `COMPILER_GCC` / `COMPILER_LLVM_CLANG` | Firmware compiler choice |
| `CCACHE` | Use ccache |
| `IWYU` / analysis options | Static analysis integration |

::: warning
Names here are representative and current at the reference revision; some are board/SoC-gated
and some evolve. Confirm against the actual `Kconfig` before relying on a symbol.
:::

# Troubleshooting Handbook

A symptom-indexed diagnostic reference. For each symptom: likely causes → what to check → the
chapter with the fix.

## Build-time

| Symptom | Likely cause → check | See |
|---|---|---|
| **Does not compile (toolchain)** | Pinned toolchain not built → `make crossgcc-<arch>` | Ch 16, 23 |
| **Missing headers/submodules** | Submodules not initialized → `git submodule update --init` | Ch 17, 23 |
| **Missing blob (FSP/AGESA/microcode)** | `USE_BLOBS` off / blob submodule absent | Ch 17, 23 |
| **Kconfig symbol won't set** | Hidden by `depends on` / forced by `select` | Ch 20 |
| **"region overflowed" / "doesn't fit"** | Stage too big, or image > ROM → `cbfstool print/layout` | Ch 23 |
| **`-Werror` stops build** | Wrong toolchain, or a real issue | Ch 22, 23 |

## Boot-time (on hardware/QEMU)

| Symptom | Likely cause → check | See |
|---|---|---|
| **No POST, black screen** | Wrong/corrupt image; wrong board → recover | Ch 31, 32 |
| **No serial output at all** | UART config/base wrong; very early hang → POST codes | Ch 8, 34 |
| **Serial stops in romstage** | DRAM training / CAR stack → memory params, logs | Ch 5, 27, 34 |
| **Stops entering ramstage** | postcar/CAR→DRAM handoff | Ch 5, 8 |
| **Payload won't start** | Wrong/missing payload in CBFS → `cbfstool print` | Ch 10, 11 |
| **Boots payload, no OS** | Boot policy/payload config, not firmware | Ch 11 |

## OS-level (after boot)

| Symptom | Likely cause → check | See |
|---|---|---|
| **Linux won't boot / hangs** | Bad ACPI/memory map → `dmesg`, `cbmem -c` | Ch 2, 35 |
| **ACPI errors / no suspend-resume** | DSDT/SSDT/FADT bug → `acpidump`, `iasl -d` | Ch 35 |
| **Device missing (USB/NIC)** | Devicetree/enumeration/ACPI → check node + resources | Ch 7, 35 |
| **No resume from S3** | FADT/`_Sx`/power-path issue | Ch 35 |

## Flash-level

| Symptom | Likely cause → check | See |
|---|---|---|
| **SPI inaccessible / flashrom locked** | Descriptor/chipset locked → use external programmer | Ch 29, 31 |
| **Verify fails after write** | WP asserted / bad clip / wrong chip def → re-seat, `-c` | Ch 30, 31 |
| **System unbootable after flash** | Wrong/interrupted image → external recovery | Ch 32 |

## Using this handbook

Find the symptom in the row that matches *where* it happens (build / boot / OS / flash), read
the likely cause, run the check, and go to the referenced chapter for the fix. When a boot
symptom gives **any serial or POST signal**, follow it to the last line — that localizes the
stage and subsystem faster than any table.

## Takeaways

- Index problems by **where they occur** (build/boot/OS/flash); each row names the **likely
  cause, the check, and the chapter**.
- **Signal first:** POST codes and the serial/CBMEM log localize boot failures; `cbmem -c`/`-t`
  and `dmesg`/`acpidump` localize OS-level ones.
- Flash-level symptoms route to **external-programmer** procedures (Chapters 29–32) — never
  brute-force a locked internal write.
