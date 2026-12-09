# Build Debugging and Troubleshooting

Most coreboot build failures fall into a dozen recognizable categories. This chapter is a
decision guide: symptom → likely cause → fix.

## A build-failure decision tree

```text
Build fails
├── "command not found" / toolchain errors
│     → toolchain not built: make crossgcc-<arch>; check util/crossgcc/xgcc/
├── missing header / submodule path not found
│     → submodules not initialized: git submodule update --init --checkout
├── blob missing (FSP/AGESA/microcode) for a real board
│     → enable CONFIG_USE_BLOBS; fetch 3rdparty/{blobs,fsp,amd_blobs}; accept licenses
├── Kconfig error / symbol not set / dependency unmet
│     → make distclean; reselect board; make olddefconfig
├── linker error / section overflow / "region overflowed"
│     → stage too big for its region, or image bigger than ROM (see "size" below)
├── "image doesn't fit" / cbfstool add fails on space
│     → ROM size too small or payload too big (see "size" below)
├── -Werror warning stops the build
│     → wrong toolchain version (use the pinned crossgcc) or a real code issue
└── payload build fails
      → network needed to fetch payload; or payload config mismatch
```

## The common failures in detail

**Toolchain not built / wrong compiler.** The tree is `-Werror`-clean only on the pinned
versions. Symptoms: unexpected warnings-as-errors, odd codegen. Fix: build and use
`make crossgcc-<arch>`; do not substitute the distro compiler for the firmware build.

**Submodules / blobs missing.** Symptoms: missing files under `3rdparty/`, "No such file"
for FSP/vboot headers. Fix: `git submodule update --init --checkout`; for modern x86, set
`CONFIG_USE_BLOBS` and ensure the blob submodules are present (and their licenses accepted).

**Kconfig inconsistency.** Symptoms: a symbol you set reverts, or options vanish. Cause:
`depends on`/`select` interactions. Fix: start clean — `make distclean`, reselect the board,
`make olddefconfig`, then re-apply your changes.

**Firmware image size problems (the classic).** Two distinct forms:

- **A stage overflows its linker region** (e.g. romstage too big for CAR/region): reduce
  stage size (drivers/features), raise the region if the board allows, or enable
  compression.
- **The whole image exceeds the ROM** (`cbfstool` cannot fit the payload): shrink the
  payload (smaller SeaBIOS/edk2 config, stronger compression `-c lzma`), drop unused CBFS
  files, or — only if the hardware actually has it — increase
  `CONFIG_COREBOOT_ROMSIZE_KB_*`.

  ```sh
  cbfstool build/coreboot.rom print    # see what is consuming space
  cbfstool build/coreboot.rom layout   # see region sizes
  ```

**Incorrect board configuration.** Symptoms: builds, but for the wrong assumptions
(wrong ROM size, wrong payload). Fix: re-verify the board selection and `defconfig`; compare
against the board's documented config or a `configs/` defconfig.

## Getting more signal

- **Verbose build:** `make V=1` shows the actual compiler/linker/cbfstool invocations.
- **Clean slate:** `make clean` (keep toolchain/config) or `make distclean` (also config).
- **Isolation:** reproduce in the Docker SDK to rule out host drift (Chapter 22).
- **Lint first:** `make lint` catches many issues before a full build.
- **Read `build/` logs** and the failing command's output literally — coreboot's errors are
  usually precise about the file and region involved.

## Takeaways

- Classify the failure first: **toolchain, submodule/blob, Kconfig, size, or payload** — each
  has a standard fix.
- **Size failures** are the most common; distinguish *stage overflows its region* from
  *image exceeds ROM*, and use `cbfstool print/layout` to see where the space went.
- Reach for **`make V=1`, `make distclean`, the Docker SDK, and `make lint`** to turn an
  opaque failure into a precise one.
