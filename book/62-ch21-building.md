# Building coreboot

This chapter is the end-to-end build: from a clean tree to a bootable `coreboot.rom`,
using QEMU as the safe first target. Every command here is verified against upstream's
tutorial.

## The build in one page

```sh
# 0. Prerequisites installed, toolchain built (Chapter 16)
git clone https://review.coreboot.org/coreboot && cd coreboot
make crossgcc-i386 CPUS=$(nproc)      # once, if not already done

# 1. Configure for the QEMU i440fx emulation target
make menuconfig
#    Mainboard -> Mainboard vendor: Emulation
#    Mainboard -> Mainboard model : QEMU x86 i440fx/piix4
#    Payload -> SeaBIOS   (so there is something to boot)

# 2. Build
make -j"$(nproc)"

# 3. Result
ls -l build/coreboot.rom               # the flash image
cbfstool build/coreboot.rom print      # inspect its CBFS

# 4. Boot it (no hardware needed)
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio
```

If the serial console scrolls coreboot's banner and the payload starts, you have built and
booted coreboot. That is the milestone to reach before touching real hardware.

![The coreboot build data-flow: Kconfig drives per-stage compilation with the pinned cross-toolchain; sconfig compiles the devicetree; payload and blobs are fetched; cbfstool assembles stages, payload, microcode, and tables into build/coreboot.rom.](figures/build-flow.svg)

## What the build actually does

A single `make` orchestrates a lot:

1. **Reads Kconfig** (`.config`) to know the board, stages, payload, and options.
2. **Compiles each stage** (bootblock, romstage, ramstage, …) separately with the cross-
   toolchain, each with its own file list and linker script (Chapter 8).
3. **Compiles the devicetree** via `sconfig` into static C structures.
4. **Fetches and builds the payload** (`payloads/external/<payload>`) and the required
   `3rdparty` blobs/submodules.
5. **Assembles the image** with `cbfstool`: creates the CBFS/FMAP, adds each stage, the
   payload, microcode, FSP (if used), and data files, applying compression.
6. **Emits `build/coreboot.rom`** plus intermediate artifacts and logs under `build/`.

## Build output and artifacts

Everything lands under `build/`:

- **`build/coreboot.rom`** — the final flashable image (size = your configured ROM size).
- **`build/coreboot.pre`** — the image before the payload/final stages are added (internal).
- **per-stage ELFs and maps** — `build/cbfs/...`, useful for debugging sizes and symbols.
- **`build/config.h`, `.config`** — the realized configuration.

Inspect the image's contents and layout:

```sh
cbfstool build/coreboot.rom print          # files, types, sizes, compression
cbfstool build/coreboot.rom layout         # FMAP regions
```

## Build verification

Before trusting an image:

- **It fits.** The build fails if content exceeds the ROM size (Chapter 23); a clean build
  that fits is the first check.
- **CBFS looks right.** `cbfstool print` shows the expected stages and a `fallback/payload`.
- **It boots in QEMU** (for emulation targets) or on hardware (for real boards).
- **Reproducibility (optional but recommended).** Rebuild in a clean container
  (`util/docker`) and compare `coreboot.rom` byte-for-byte (Chapter 18).

## Useful build targets

```sh
make -j"$(nproc)"          # build the image
make clean                 # remove build artifacts (keep toolchain & .config)
make distclean             # also remove .config
make savedefconfig         # record the minimal config
make help                  # list targets
make help_toolchain        # toolchain targets
make what-jenkins-does     # build as upstream CI does (reproducible)
make lint                  # style/lint checks (util/lint)
make -C payloads/coreinfo  # build a payload standalone
```

## Building for a real board

The flow is identical; only the configuration changes: select your actual board instead of
the emulation target, ensure the required blobs (FSP/AGESA/microcode/VBT) and submodules are
present (`CONFIG_USE_BLOBS`, `git submodule update --init`), build, and inspect. The *output*
is a `coreboot.rom` sized for that board's flash — which you then flash per Part VIII, **not**
by booting QEMU.

::: warning
A `coreboot.rom` built for one board must **never** be flashed to a different board. The
image encodes board-specific init, layout, and blobs; cross-flashing is a classic way to
brick hardware (Part VIII).
:::

## Takeaways

- The canonical path is **clone → build toolchain → `make menuconfig` → `make -j` → inspect
  with `cbfstool` → boot in QEMU**.
- One `make` **compiles every stage separately**, compiles the devicetree, fetches the
  payload/blobs, and **assembles CBFS** into `build/coreboot.rom`.
- **Verify** that it fits, that CBFS is correct, and that it boots; use **Docker +
  byte-compare** for reproducibility — and never cross-flash an image between boards.
