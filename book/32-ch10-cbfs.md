# CBFS: The coreboot Filesystem

Everything coreboot puts in flash — every stage, the payload, microcode, option ROMs,
the VBT, config, and arbitrary blobs — lives in **CBFS**, the coreboot Filesystem.
CBFS is deliberately simple: a flat, name-addressed archive that early firmware can
parse with almost no code. This chapter explains its layout, its file types, and the
`cbfstool` utility you will use constantly.

## Why a filesystem in the ROM?

Early stages need to find and load the next stage, the payload, and data files from
flash *before* there is a real filesystem, a driver stack, or much RAM. CBFS answers
that with the minimum viable design: a sequence of files, each with a header carrying a
**name**, **type**, **length**, and **compression**, that can be walked linearly from a
known offset. Looking up `fallback/ramstage` or `cpu_microcode_blob.bin` is a trivial
scan — small enough to run in the bootblock.

## Image layout: FMAP and CBFS

A modern coreboot flash image has two layers:

1. **FMAP (Flash Map).** A top-level partition table describing named **regions** of
   the flash chip — e.g. `WP_RO` (read-only/recovery), `RW_SECTION_A`/`RW_SECTION_B`
   (the verified-boot A/B slots), `RW_MRC_CACHE`, `SMMSTORE`, and so on. The FMAP
   defines *where* things live; it is central to verified boot and flash protection
   (Chapters 12, 28).
2. **CBFS.** Inside one or more FMAP regions sits a CBFS instance holding the actual
   files. A simple image has a single `COREBOOT` CBFS region; a verified-boot image has
   a CBFS in the RO region and one in each RW slot.

![A coreboot flash image: an FMAP partitions the chip into regions (RO/recovery, RW-A, RW-B, caches, store); each relevant region contains a CBFS holding named files — stages, payload, microcode, config.](figures/cbfs-layout.svg)

## File types and metadata

Each CBFS file has a **type** that tells coreboot how to use it. The common ones:

| Type | Contents | Added with |
|---|---|---|
| `stage` | A coreboot stage (bootblock/romstage/ramstage/verstage/postcar) | `cbfstool add-stage` |
| `payload` | A payload (SeaBIOS, edk2, …) in coreboot's payload format | `cbfstool add-payload` |
| `raw` | Arbitrary bytes (config, SPD, data files) | `cbfstool add` |
| `flat binary` | A position-fixed binary blob | `cbfstool add-flat-binary` |
| `optionrom` / `fsp` / `microcode` | Option ROMs, FSP, microcode blobs | `cbfstool add` (typed) |

Files carry metadata: name, type, uncompressed/compressed length, and **compression**
(none, **LZMA**, or **LZ4**). coreboot decompresses stages/payloads on load; compression
trades a little boot-time CPU for flash space.

## Payload storage and compression

The payload is just a CBFS file of type `payload`, conventionally named
`fallback/payload` (or a named entry). coreboot's build converts a payload ELF into the
coreboot payload format (segments with load addresses and an entry point) via
`cbfstool`'s payload handling, compresses it, and stores it. At boot, ramstage finds it
by name, decompresses, and jumps to it — exactly the same mechanism as loading a stage.

## cbfstool: inspecting and modifying an image

`cbfstool` (`util/cbfstool`, built during the normal build) is the Swiss-army knife for
CBFS/FMAP images. Its verified subcommands include: `print`, `extract`, `add`,
`add-stage`, `add-payload`, `add-flat-binary`, `remove`, `create`, `layout`, `read`,
`write`, `expand`, `truncate`, and `compact`.

**List the contents of an image:**

```sh
$ cbfstool build/coreboot.rom print
Name                     Offset     Type        Size   Comp
cbfs master header       0x0        cbfs header    32   none
fallback/romstage        0x80       stage       65536   LZMA
fallback/ramstage        0x10100    stage      131072   LZMA
fallback/dsdt.aml        0x30200    raw          8192   none
cpu_microcode_blob.bin   0x32300    microcode   98304   none
fallback/payload         0x4a400    payload    196608   LZMA
(empty)                  0x7a600    null       ...
```

**Show the FMAP/region layout:**

```sh
$ cbfstool build/coreboot.rom layout
$ cbfstool build/coreboot.rom print -r FW_MAIN_A   # a specific region
```

**Extract and re-add a file (e.g. swap the payload):**

```sh
$ cbfstool build/coreboot.rom extract -n fallback/payload -f payload.bin
$ cbfstool build/coreboot.rom remove  -n fallback/payload
$ cbfstool build/coreboot.rom add-payload -f new-payload.elf -n fallback/payload -c lzma
```

**Add a raw data file (e.g. a config blob):**

```sh
$ cbfstool build/coreboot.rom add -f myconfig.bin -n myconfig -t raw
```

::: tip
`cbfstool` operates on a built `coreboot.rom`. For experiments, work on a *copy* and
re-check with `print`. For a flashed image you read back with `flashrom`, you can run
`cbfstool` on the dump to inspect what is actually on the chip.
:::

## Building CBFS during the normal build

You rarely build CBFS by hand: `make` compiles each stage, converts the payload, and
assembles the CBFS/FMAP image (`build/coreboot.rom`) automatically from your Kconfig and
the files declared by the board and `Makefile.mk` lists. Manual `cbfstool` use is for
*inspection*, *post-build tweaks* (adding a data file, swapping a payload), and
*analysis* of images read from hardware.

## Limitations

- CBFS is **not a general writable filesystem.** It is optimized for firmware's
  append/lookup pattern; it is not meant for runtime read/write by the OS.
- **Alignment and region sizes matter.** Files must fit the FMAP region; `cbfstool
  expand`/`truncate` manage the usable area. An image that does not fit the flash is a
  common build error (Chapter 23).
- **Order and offsets** can matter for XIP stages and for microcode that must be at a
  known place; the build handles this, but manual edits can break it.

## Takeaways

- CBFS is a **flat, name-addressed archive** inside flash; **FMAP** partitions the chip
  into regions and CBFS lives inside them.
- Every firmware component is a **typed CBFS file** (stage/payload/raw/microcode/…),
  optionally **LZMA/LZ4-compressed**, located by name by early stages.
- **`cbfstool`** (`print`, `extract`, `add*`, `remove`, `layout`, `read`/`write`) is how
  you inspect and modify images; the normal `make` builds CBFS for you.
