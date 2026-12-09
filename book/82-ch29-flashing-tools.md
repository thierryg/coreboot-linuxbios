# Flashing Tools

The dominant tool for reading, writing, and inspecting firmware flash is **flashrom**. This
chapter covers flashrom and the hardware programmers it drives, with their trade-offs — and
safe command shapes you will reuse in Chapters 30–32.

## flashrom: the universal flasher

`flashrom` (developed alongside coreboot at `flashrom.org`) reads, writes, erases, and
verifies SPI (and some parallel/LPC) flash across a wide range of **programmers**, selected
with `-p <name>`. Verified core options:

| Option | Meaning |
|---|---|
| `-p, --programmer <name>[:params]` | Select the programmer (and its parameters) |
| `-r, --read [file]` | Read the chip into `file` (make backups) |
| `-w, --write <file>` | Write `file` to the chip |
| `-v, --verify <file>` | Verify the chip against `file` |
| `-E, --erase` | Erase the chip |
| `-c, --chip <name>` | Force a chip definition (disambiguation) |
| `-l, --layout <file>` + `-i, --image <region>` | Operate on specific regions only |
| `--flash-contents <file>` | Supply current contents to optimize/verify writes |
| `-V` (`-VV`, `-VVV`) | Increase verbosity (essential for diagnosis) |

Run with **no operation** to just detect the chip:

```sh
flashrom -p <programmer>        # prints detected chip + size; do this first
```

## Internal (software) flashing

With `-p internal`, flashrom uses the running system's own SPI controller to flash the chip
in place — no external hardware:

```sh
sudo flashrom -p internal              # detect
sudo flashrom -p internal -r backup.rom   # back up first!
```

Advantages: no disassembly. Limitations and dangers: requires the **descriptor/chipset to be
unlocked** for the regions you touch; a failed internal write can leave you with **no way to
recover without an external programmer**; and the OS/chipset may restrict access. Treat
internal flashing as convenient but **not self-recoverable** — always have the external path
ready.

## External SPI programmers

An external programmer clips onto (or sockets) the flash chip and drives it directly,
independent of the host CPU. This is the **only reliably recoverable** method and the one
porting work depends on. flashrom's verified programmer names include:

| Programmer | `-p` name | Notes |
|---|---|---|
| **CH341A** (cheap USB dongle) | `ch341a_spi` | Ubiquitous, inexpensive; **3.3 V caveat** below |
| **Raspberry Pi** (SPI pins) | `linux_spi:dev=/dev/spidev0.0` | Uses the Pi's SPI; flexible, 3.3 V-native |
| **Dediprog SF-series** | `dediprog` | Professional, fast, reliable |
| **FT2232-based** (e.g. some clips/boards) | `ft2232_spi` | Common FTDI-based option |
| **serprog** devices (e.g. some Arduinos/boards) | `serprog:dev=...` | Firmware-defined serial programmer |

```sh
# Read with a CH341A:
sudo flashrom -p ch341a_spi -r backup.rom
# Read with a Raspberry Pi's SPI:
sudo flashrom -p linux_spi:dev=/dev/spidev0.0,spispeed=4096 -r backup.rom
```

## Clips, voltage, and attachment

- **SOIC-8 / SOIC-16 test clip** ("Pomona-style") attaches to the chip **without
  desoldering** — the usual method. Match the clip to the package.
- **Voltage matters.** Most firmware flash is **3.3 V**. Some cheap CH341A dongles present
  **5 V** on the data lines, which can damage a 3.3 V chip or the board — many people modify
  them or use a 3.3 V-safe variant. **Verify 3.3 V with a multimeter before connecting.**
- **Power considerations.** Powering the chip through the clip can back-power the whole board;
  know whether the board must be unplugged, and whether other components load the SPI lines
  (sometimes you must power the board, or isolate the chip).
- **Desoldering / socketing.** For awkward packages or repeated work, desolder the chip and
  fit a socket, or program it out-of-circuit.

![External-programmer wiring: a SOIC-8 clip on the flash chip breaks out VCC(3.3V), GND, CS#, CLK, DI(MOSI), DO(MISO), and WP#/HOLD# to a CH341A or Raspberry Pi running flashrom — the recoverable path that does not depend on the host CPU.](figures/programmer-wiring.svg)

## Supporting tools

- **`ifdtool`** (`util/ifdtool`) — parse/modify the Intel descriptor and regions; produce
  layout files for region-scoped flashrom writes.
- **`cbfstool`** — inspect a dumped image's CBFS (Chapter 10).
- **`me_cleaner`** (`util/me_cleaner`) — neutralize/trim the ME region on supported platforms.
- **`flashrom --layout/--image`** — write only the BIOS region and leave ME/descriptor
  untouched (the safe default on Intel; Chapter 31).

::: danger
Every command in this chapter is a *shape*, not a recipe for your board. The correct
programmer, voltage, chip definition, and whether to write full-chip or region-only depend on
your specific hardware. Read Chapters 30–31 before issuing a `-w`.
:::

## Takeaways

- **flashrom** reads/writes/verifies flash across many **programmers** (`-p`); always
  **detect first** and **`-r` a backup** before any write.
- **Internal (`-p internal`)** flashing is convenient but **not self-recoverable**; an
  **external programmer + SOIC clip** is the reliable, recoverable path.
- Mind **3.3 V vs 5 V**, back-powering, and **region-scoped writes** (`--layout/--image`) to
  avoid touching ME/descriptor — details that separate a clean flash from a brick.
