# Device Tree and Mainboard Configuration

coreboot's **devicetree** is how a board declares *what hardware exists and how it is
configured*, as data rather than code. A small declarative file, `devicetree.cb`, is
compiled at build time by the `sconfig` utility into C structures that ramstage walks
to enumerate, allocate, and initialize devices. This chapter explains the language and
how a mainboard is configured around it.

::: note
coreboot's `devicetree.cb` is **not** the Linux/Open Firmware `.dts` device tree. They
share an idea (describe hardware declaratively) but are different formats with
different compilers. Do not mix them up.
:::

## The devicetree language

A devicetree is a tree of **`device`** nodes grouped under **`chip`** nodes. A `chip`
names a driver directory (under `src/soc`, `src/southbridge`, `src/drivers`, …) whose
code provides the operations for its subtree. Nodes can be turned `on` or `off`, given
registers, and annotated. The core keywords:

| Construct | Meaning |
|---|---|
| `chip <path>` … `end` | Attach the driver at `src/<path>` to this subtree |
| `device <type> <addr> on\|off` … `end` | A device at an address on a bus; `on`/`off` enables it |
| `device ref <name> on` | Reference a device by the SoC's symbolic name (modern style) |
| `register "<key>" = "<value>"` | Set a driver/chip configuration field (becomes C `config` struct data) |
| `subsystemid <vendor> <device> [inherit]` | Set PCI subsystem IDs |
| `domain 0 on` … `end` | A PCI domain (root of the device hierarchy) |

A real, current excerpt (Google *rex*, Intel Meteor Lake — verified in upstream at
`src/mainboard/google/rex/variants/baseboard/ovis/devicetree.cb`):

```text
chip soc/intel/meteorlake
    register "cnvi_wifi_core" = "true"
    register "pmc_gpe0_dw0" = "GPP_D"
    register "gen1_dec" = "LPC_IO(0x800, 0x100)"   # EC host-command window
    register "usb2_ports[0]" = "USB2_PORT_EMPTY"   # disable unused USB2 port

    device domain 0 on
        device ref igpu       on  end   # integrated graphics
        device ref pcie_rp1   on  end   # a PCIe root port
        device ref pmc        on  end   # power-management controller
        device ref south_xhci on       # USB host controller
            register "usb2_ports[0]" = "USB2_PORT_MID(OC0)"
        end
    end
end
```

Everything in quotes on the right of a `register` becomes initializer data for that
chip's `struct soc_intel_meteorlake_config` (or equivalent). The `sconfig` tool
(`util/sconfig`) parses this file and emits `static_devices.c`/config structures linked
into ramstage.

## Chip operations and the device model

Each `chip` driver provides a `struct chip_operations` and each device a
`struct device_operations`. During ramstage, coreboot's generic device code
(`src/device/`) traverses the tree and calls, in order, the operations that:

1. **`enable_dev`** — attach the right ops to each node.
2. **`read_resources`** — ask each device what MMIO/IO/bus resources it needs (BARs).
3. **allocate** — the generic allocator assigns non-overlapping windows.
4. **`set_resources`** — program the assigned resources into the device.
5. **`enable_resources`** / **`init`** — final per-device initialization.
6. **`acpi_fill_ssdt` / `acpi_name`** — contribute ACPI for the device.

This is why adding a device is usually *data* (a devicetree node) plus, at most, a
small driver: the traversal, allocation, and ACPI plumbing are generic. See
`Documentation/internals/devicetree_language.md` and `device_operations.md` upstream.

![The devicetree-to-device-model flow: sconfig compiles devicetree.cb into static structures; ramstage walks the tree calling chip/device operations to read resources, allocate, set, init, and emit ACPI.](figures/devicetree-model.svg)

## Configuring a mainboard around the devicetree

A mainboard port is more than its devicetree. A typical `src/mainboard/<vendor>/<board>`
directory contains:

- **`devicetree.cb`** (and per-variant overrides) — the device topology and SoC
  register settings above.
- **`Kconfig` / `Kconfig.name`** — declare the board, select its SoC and features,
  set ROM size, default payload, etc. (Chapter 20).
- **`board_info.txt`** — metadata used by the board-status/reporting tooling.
- **`gpio.c` / early GPIO tables** — pad configuration, often the largest hand-written
  part of a port.
- **`romstage.c` / `bootblock.c` / `mainboard.c`** — board hooks for memory parameters,
  early init, and SMBIOS/`mainboard_ops` overrides.
- **`dsdt.asl` and ACPI sources** — board-specific ACPI.
- **`data.vbt`** (Intel) — the Video BIOS Table for `libgfxinit`/GOP.
- **SPD data** — for soldered-down memory (see `spd/` and `util/spd_tools`).

Many SoC families use a **baseboard + variants** layout (very common for Chromebooks):
one baseboard devicetree plus thin per-model overlays, so a new model is a small diff.

## GPIO, IRQ routing, and resource declaration

Three board details are worth calling out because they are where ports go wrong:

- **GPIO configuration** sets each pad's function, direction, pull, and termination.
  Wrong pad config silently breaks power sequencing, straps, I²C, or the EC. coreboot
  provides per-SoC GPIO macros; `util/intelp2m` can help convert vendor GPIO tables.
- **IRQ routing** (`LPC`/PIRQ on legacy, or SoC-defined on modern) must match the
  hardware and be reflected in ACPI, or interrupts land nowhere.
- **Resource and decode windows** like the `LPC_IO(...)` decode ranges in the example
  open the I/O windows the EC and Super I/O need; forgetting them makes those devices
  invisible.

## ACPI generation from the devicetree

Because devices carry ACPI operations, coreboot generates much of the DSDT/SSDT from
the tree automatically, supplemented by board `.asl`. This keeps the firmware's view
and the OS's view consistent — the same tree that allocates resources also describes
them to Linux. Chapter 35 covers ACPI and OS integration in depth.

## Takeaways

- The **devicetree (`devicetree.cb`)** declares hardware and SoC configuration as
  data; `sconfig` compiles it, and generic ramstage code *walks* it via **chip/device
  operations**.
- A **mainboard port** = devicetree + Kconfig + GPIO/IRQ tables + board hooks + ACPI +
  (Intel) VBT + SPD; the **baseboard/variants** pattern makes families of boards cheap
  to add.
- Because enumeration, allocation, and ACPI are generic, most board work is
  **configuration data**, not new C — the key to coreboot's breadth.
