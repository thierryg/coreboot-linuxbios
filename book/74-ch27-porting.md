# Porting coreboot to New Hardware

Porting is coreboot's hardest and most rewarding task: taking a mainboard with no support
and making coreboot boot it. This chapter is a realistic roadmap. It is a map of a large
territory, not a per-SoC manual — those live in `Documentation/mainboard/` and
`Documentation/soc/` upstream — but it tells you the phases, the tools, and where projects
get stuck.

::: warning
A port is a *project*, often weeks to months even for an experienced engineer, and much
longer if the SoC itself is not yet supported. Scope it honestly: **porting a new *board* to
an *already-supported SoC*** (the common case, especially for Chromebook-style variants) is
far cheaper than **bringing up a new *SoC***. Confirm which you are facing before you start.
:::

## Phase 0 — Identification and feasibility

Before any code:

- **Identify the silicon.** Exact CPU/SoC, chipset/PCH, Super I/O, EC, TPM, and the **SPI
  flash part** (and whether you can reach it with a programmer — your lifeline, Part VIII).
- **Is the SoC supported?** Check `src/soc/<vendor>/<soc>`. If yes, you are adding a board; if
  no, you are also bringing up an SoC — a different order of magnitude.
- **Gather references.** Datasheets, board schematics, the vendor firmware (to study), and a
  similar *already-supported* board to use as a template.
- **Confirm the blob story.** FSP/AGESA availability and version, microcode, VBT, EC firmware.

## Phase 1 — Scaffold the board

Start from the closest existing board and the helper tooling:

- Copy a similar `src/mainboard/<vendor>/<similar-board>` as a starting skeleton, or use
  `util/autoport` (Intel) to generate a first-cut board directory from a running vendor
  firmware.
- Create `Kconfig`/`Kconfig.name` selecting the right SoC and ROM size, `board_info.txt`, and
  a first `devicetree.cb`.
- Aim first for a build that *completes*, even if it will not boot.

## Phase 2 — Bring up the console (first light)

Nothing else is debuggable until you can see output.

- Configure the **UART** and get `CONSOLE_SERIAL` producing the bootblock banner.
- If no UART is exposed, rely on **POST codes** (port 0x80) and later the **CBMEM console**.
- Getting the first serial character is the true start of the port.

## Phase 3 — GPIOs and early init

- Produce the board's **GPIO configuration** — usually the largest hand-written part.
  `util/intelp2m` can convert Intel vendor GPIO tables; otherwise transcribe from schematics.
- Wrong pad config silently breaks power, straps, I²C, and the EC, so validate against the
  schematic carefully.

## Phase 4 — Memory initialization (the crux)

- Provide **SPD** data: read it over SMBus for socketed DIMMs, or ship SPD files for
  soldered memory (see `spd/`, `util/spd_tools`).
- Feed the **FSP-M UPDs** / AGESA parameters (or, on native-raminit platforms, the native
  parameters) with the board's memory topology.
- Expect iteration: DRAM training is where ports most often stall. Use the console and
  memory-training logs; compare against the template board.

## Phase 5 — Devices, ACPI, and resources

- Flesh out the **devicetree**: enable the PCIe root ports, USB, SATA/NVMe, audio, the EC
  interface, TPM, and set `register` fields and `subsystemid`s.
- Fix **IRQ routing** and resource decode windows (e.g. the LPC/EC I/O ranges).
- Generate correct **ACPI** (much comes from the devicetree; add board `.asl` as needed) so
  Linux enumerates devices, suspends, and resumes.

## Phase 6 — Graphics, payload, and a booting OS

- Choose a graphics path: `libgfxinit` (needs the board **VBT**, Intel), a GOP/VGA option
  ROM, or OS-only.
- Add a **payload** (SeaBIOS/edk2/depthcharge) and get an OS to boot.
- Iterate on power management (S3), thermals, and the EC until the platform is solid.

## Phase 7 — Validation, upstreaming, maintenance

- Validate broadly: cold/warm boot, reboot, suspend/resume, all ports and devices, stress.
- Generate a **board-status** report (`util/board_status`) and submit it.
- **Upstream** the port (Chapter 24) so it is maintained with the tree — an out-of-tree port
  bit-rots fast.

![A realistic coreboot porting roadmap: identify silicon and feasibility, scaffold from a similar board, reach serial console, configure GPIOs, bring up DRAM (the crux), fill in devices/ACPI, add graphics and a payload to boot an OS, then validate and upstream.](figures/porting-roadmap.svg)

## The role of vendor silicon code

Where open native init does not exist, ports lean on vendor components, and part of porting
is *integrating* them:

- **Intel FSP** — you configure UPDs and call FSP-M/FSP-S from the SoC code; the board
  supplies parameters and VBT.
- **AMD AGESA / openSIL** — AGESA binaries historically; **openSIL** is AMD's open direction,
  changing how AMD ports are done going forward.
- **AGESA/FSP versions must match** what the SoC code expects; mismatches cause subtle
  failures.
- **ME/PSP** firmware must be present and in a sane state in the flash image regardless.

## Where ports get stuck (and how to de-risk)

- **No flash recovery path** → you brick the board and cannot recover. *De-risk:* have the
  external programmer + clip working **before** the first flash (Part VIII).
- **DRAM training won't converge** → wrong SPD/UPDs or GPIO/clock issues. *De-risk:* copy a
  known-good template board's memory setup and change one thing at a time.
- **New SoC, not just new board** → budget accordingly; consider whether the project is
  really viable for your timeline.

## Takeaways

- Distinguish **new board on a supported SoC** (tractable) from **new SoC bring-up** (major);
  scope before starting.
- The phase order is **identify → scaffold → console → GPIO → memory (the crux) → devices/ACPI
  → graphics/payload/OS → validate/upstream**, leaning on **FSP/AGESA** where native init does
  not exist.
- De-risk with a **working external-programmer recovery path first**, a **known-good template
  board**, and **upstreaming** to avoid bit-rot.
