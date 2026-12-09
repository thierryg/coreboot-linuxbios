# Understanding SPI Flash

coreboot lives in a **SPI NOR flash** chip on the mainboard. Before flashing anything you
must understand that chip: how it is identified, how it is partitioned, and which parts you
must preserve. This chapter builds that model; the next chapters act on it.

## SPI NOR flash basics

- **NOR, not NAND.** Firmware flash is **NOR**: byte-addressable for reads (it can be
  execute-in-place / memory-mapped), erased in **sectors** (commonly 4 KiB), programmed in
  pages, with a finite erase/write endurance. This is why early coreboot can fetch code
  directly from flash.
- **SPI interface.** The chip speaks SPI (clock, in, out, chip-select) plus `WP#` (write
  protect) and `HOLD#`/`RESET#`. Common packages: **SOIC-8** and **SOIC-16** (clip-
  attachable), and WSON/others (harder to reach).
- **Capacity.** Typical PC firmware flash is **8–32 MiB** (older boards 2–8 MiB). The image
  you build must match the chip's size exactly.

## JEDEC identification

Every SPI flash answers a **JEDEC ID** (manufacturer + device) over the `RDID` command, which
tools use to recognize the part and its geometry:

```sh
flashrom -p <programmer>              # with no operation, prints the detected chip(s)
# e.g. "Found Winbond flash chip \"W25Q128.V\" (16384 kB) ..."
```

Know your exact part: manufacturer (Winbond, Macronix, GigaDevice, ISSI…), size, and package.
`flashrom` sometimes finds multiple matching definitions and asks you to disambiguate with
`-c "<chip>"`.

## Flash regions on x86: the descriptor model

On modern **Intel** platforms the flash is not one flat BIOS image — it is partitioned by the
**Intel Flash Descriptor (IFD)** at the very start of the chip into *regions*, each with its
own access permissions:

| Region | Contents | Who owns it |
|---|---|---|
| **Descriptor** | Region map + access permissions | set at manufacture; read-only ideally |
| **BIOS** | The firmware coreboot replaces | you |
| **ME** | Intel Management Engine firmware | Intel/vendor |
| **GbE** | Integrated NIC config (if present) | vendor |
| **PDR / other** | Platform data | vendor |

**AMD** platforms have an analogous split with a **PSP** firmware region and an embedded
firmware structure. The practical point is identical on both: **the BIOS region is yours; the
ME/PSP/descriptor/GbE regions are not, and clobbering them bricks or cripples the board.**

```sh
ifdtool -d <image.rom>     # dump/parse the Intel descriptor and region layout
ifdtool -f layout.txt <image.rom>   # emit a flashrom-compatible layout file
```

## coreboot's own layout inside the BIOS region: FMAP

Inside the BIOS region, coreboot uses an **FMAP** to define its regions — `WP_RO`,
`RW_SECTION_A/B`, `RW_MRC_CACHE`, `SMMSTORE`, etc. — each holding a CBFS or data (Chapter 10).
So a flashed chip has two nested layouts: the **IFD** (chip-level, Intel) and the **FMAP**
(within the BIOS region, coreboot).

![The SPI flash image structure on an Intel platform: the IFD partitions the chip into Descriptor/ME/GbE/BIOS regions with per-region permissions; coreboot's FMAP partitions the BIOS region into RO and RW-A/B CBFS plus caches and stores.](figures/spi-flash-layout.svg)

## Write protection

- **Hardware WP.** The chip's `WP#` pin plus status-register bits make a configured address
  range read-only *in hardware*. Asserting WP (strap/jumper/GPIO; the Chromebook "WP screw")
  is how the **RO/recovery region is made immutable** (Chapter 12).
- **Descriptor/chipset locks.** The IFD permissions and the SPI controller's lock bits (set at
  end of boot) restrict what the running OS can write. These must be *unlocked* (or bypassed
  with an external programmer) to reflash internally.

## Why the layout matters so much

Three failure modes come straight from this chapter:

- **Writing a BIOS-only image over the whole chip** erases the ME/descriptor → brick.
- **Writing a full-chip image built for a different board/ME version** → brick.
- **Leaving WP asserted** → the write silently fails or only partly succeeds → inconsistent
  image.

The pre-flash checklist (Chapter 30) exists precisely to prevent these.

## Takeaways

- Firmware flash is **SPI NOR**, 8–32 MiB, identified by **JEDEC ID**; know your **exact
  part and package**.
- On x86 the chip is partitioned by the **IFD (Intel) / embedded-firmware structure (AMD)**
  into regions — **the BIOS region is yours; ME/PSP/descriptor/GbE are not** — and coreboot's
  **FMAP** further partitions the BIOS region.
- **Hardware write protection and descriptor/chipset locks** govern what can be written and
  from where; misunderstanding the layout is the main way boards get bricked.
