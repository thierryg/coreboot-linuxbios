# Debugging coreboot

When a board does not boot, or boots wrong, you need signal. coreboot gives you several
instruments; this chapter is how to use them, from "no output at all" to post-boot analysis.

## The debugging ladder: from no signal to full logs

Work from the earliest, crudest signal to the richest:

1. **POST codes (port 0x80).** Even before the console is up, coreboot emits progress bytes
   on x86 port `0x80`, readable on a cheap **POST card** (or an LPC/eSPI analyzer). A frozen
   POST code tells you roughly how far boot got. See `Documentation/POSTCODES`.
2. **Serial console.** The primary tool. Enable `CONSOLE_SERIAL`, attach a 3.3 V USB-TTL
   adapter to the board's UART, and watch from the bootblock banner onward. First serial
   character = early init is alive.
3. **CBMEM console.** `CONSOLE_CBMEM` buffers the entire log in CBMEM; after boot, read it
   from Linux:

   ```sh
   sudo cbmem -c          # dump the coreboot console log
   sudo cbmem -1          # one-shot (clear after read), if needed
   ```

   Invaluable when the board boots to an OS but there is no serial port.
4. **Full verbosity.** Raise `CONFIG_DEFAULT_CONSOLE_LOGLEVEL` to `BIOS_SPEW` to see
   everything (resource allocation, device init, ACPI).

## Timestamp analysis (boot profiling)

coreboot records timestamps through boot; dump and analyze them from Linux:

```sh
sudo cbmem -t          # per-phase timestamps: where boot time goes
```

This is the basis of boot-time optimization (Chapter 37): it attributes milliseconds to CAR
setup, memory training, FSP phases, PCI enumeration, and payload load, so you tune the right
thing.

## Early-boot diagnostics and common early hangs

- **No serial at all:** wrong UART config/base, wrong board, or a hang before console init.
  Fall back to POST codes.
- **Hang in romstage:** usually memory training (FSP-M/AGESA/native) or a CAR stack/size
  issue — the classic early-boot wall.
- **Resets/reboots in a loop:** often a watchdog, a power-sequencing GPIO, or an SMM/vboot
  issue.
- **Stops entering ramstage:** the CAR→DRAM (postcar) handoff or DRAM map problem.

## QEMU and virtual debugging

For architecture/payload/logic work without hardware, build an emulation target and run it:

```sh
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio          # watch the console
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio -s -S    # wait for gdb on :1234
gdb build/cbfs/<...>/ramstage.debug -ex 'target remote :1234'      # source-level debug
```

QEMU gives you `gdb` source-level debugging of stages, fast iteration, and CI without boards —
but it is *not* a substitute for hardware qualification (the virtual platform is not your
silicon; Chapter 36).

## Hardware debugging instruments

When software signal runs out, go physical:

- **Logic analyzer / SPI analyzer** — watch the SPI bus to confirm the CPU is fetching
  firmware at all, and see where it stops.
- **POST card** — the port-0x80 display above.
- **JTAG** — where a board/SoC exposes it, full CPU-level debug (platform-dependent, often
  restricted on production silicon).
- **Multimeter / scope** — verify power rails and resets during bring-up (a "dead" board is
  often a power/strap problem, not firmware).

## A debugging workflow

```text
No output ──► POST card: any code?  ── no ──► check power/rails/reset, SPI activity
     │                              └─ yes ─► note where it stops -> that stage/subsystem
Some serial ──► read the log to the last line ──► identify the stage and subsystem
     │                                          └─ raise loglevel to SPEW for detail
Boots to OS ──► cbmem -c (full log), cbmem -t (timing) ──► analyze
Need source-level ──► reproduce in QEMU + gdb
```

## Takeaways

- Climb the **signal ladder**: POST codes → serial console → CBMEM console (`cbmem -c`) →
  full verbosity; most problems are localized by *reading the log to its last line*.
- **`cbmem -t`** attributes boot time per phase (profiling); **QEMU + gdb** give
  source-level debugging and CI without hardware.
- When software signal is exhausted, use **logic/SPI analyzers, a POST card, JTAG, and a
  meter** — and remember a "dead" board is often **power/straps**, not firmware.
