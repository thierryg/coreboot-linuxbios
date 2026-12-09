# Configuring coreboot

coreboot uses the **Kconfig** system borrowed from the Linux kernel: a tree of
configuration symbols, dependencies, and defaults, edited through a menu interface and
stored in a `.config` file. This chapter explains how to drive it and the symbols that
matter most.

## The Kconfig model

Every build option is a **symbol** (`CONFIG_<NAME>`) defined in a `Kconfig` file somewhere
in the tree. Symbols have types (bool, string, int, hex), **defaults**, and
**dependencies** (`depends on`) that hide irrelevant options and enforce consistency.
Mainboards and SoCs `select` the symbols they need, so choosing a board pulls in a correct
baseline automatically. The result of a configuration session is a **`.config`** file at
the tree root that the build reads.

## Configuring interactively

```sh
make menuconfig     # curses menu (most common)
make nconfig        # alternative ncurses UI
make xconfig        # Qt UI, if available
```

The **first and most important choice** is the mainboard, under
*Mainboard → Mainboard vendor* and *Mainboard model*. Selecting it sets the architecture,
SoC, ROM size, and sensible defaults. From there you typically set:

- **Payload** (*Payload* menu): SeaBIOS, edk2, GRUB2, LinuxBoot, or none (Chapter 11).
- **Console** (*Console* menu): serial on/off, log level, CBMEM console.
- **Security** (*Security* menu): vboot, measured boot, lockdown.
- **Debug** options as needed.

```sh
make savedefconfig        # write a minimal defconfig (only non-default symbols)
make distclean            # remove .config and build artifacts to start over
```

Save the resulting `defconfig` in version control — it is the human-readable record of
*what you built*, far better than the full `.config`.

## Configuring non-interactively

For automation and reproducibility, drive Kconfig from files and the command line:

```sh
# Start from a board's default configuration:
make defconfig KBUILD_DEFCONFIG=configs/config.emulation_qemu_x86_i440fx

# Or write a minimal defconfig by hand and expand it:
cat > my_defconfig <<'CFG'
CONFIG_VENDOR_EMULATION=y
CONFIG_BOARD_EMULATION_QEMU_X86_I440FX=y
CONFIG_PAYLOAD_SEABIOS=y
CONFIG_CONSOLE_SERIAL=y
CFG
make defconfig KBUILD_DEFCONFIG=my_defconfig
make olddefconfig          # fill in defaults for everything unset
```

`make olddefconfig` is the key automation primitive: it takes a partial config and fills in
all remaining symbols with their defaults, non-interactively — ideal for CI.

## Important Kconfig symbols

A starter map (full reference in Chapter 43). Values differ per board; these are the knobs
you reach for most:

| Symbol | Meaning |
|---|---|
| `CONFIG_BOARD_<VENDOR>_<MODEL>` | Selects the mainboard (sets most defaults) |
| `CONFIG_ARCH_X86` / `ARCH_ARM64` / `ARCH_RISCV` | Target architecture (usually implied by board) |
| `CONFIG_PAYLOAD_SEABIOS` / `_EDK2` / `_GRUB2` / `_LINUXBOOT` / `_NONE` | Payload selection |
| `CONFIG_CONSOLE_SERIAL` | Enable the serial console |
| `CONFIG_DEFAULT_CONSOLE_LOGLEVEL` | Verbosity (`BIOS_EMERG`…`BIOS_SPEW`) |
| `CONFIG_CONSOLE_CBMEM` | Keep the log in CBMEM for `cbmem -c` |
| `CONFIG_VBOOT` | Enable verified boot |
| `CONFIG_TPM1` / `CONFIG_TPM2` | TPM stack selection |
| `CONFIG_COREBOOT_ROMSIZE_KB_*` | Flash image size |
| `CONFIG_CBFS_PREFIX` | CBFS path prefix for stages (`fallback`/`normal`) |
| `CONFIG_FSP_*` (Intel) / AGESA options (AMD) | Silicon-init blob integration |
| `CONFIG_USE_BLOBS` | Allow pulling the `3rdparty/blobs` submodule |

## Configuration dependencies and gotchas

- **Dependencies hide options.** If a symbol you expect is missing from the menu, something
  it `depends on` is off. `make menuconfig` shows dependencies in the help (`?`).
- **Board `select`s win.** A board that `select`s a symbol forces it on; you cannot simply
  turn it off in the menu.
- **`.config` is machine-specific noise; `defconfig` is the artifact.** Commit the
  `defconfig`, regenerate `.config` with `make defconfig`/`olddefconfig`.
- **Changing config invalidates the build.** After a config change, rebuild; when in doubt,
  `make clean` (keeps the toolchain) or `make distclean` (also removes `.config`).

## Takeaways

- coreboot configuration is **Kconfig**: pick the **mainboard** first (it sets the
  baseline), then payload/console/security, and save a **`defconfig`** as the record.
- Automate with **`make defconfig KBUILD_DEFCONFIG=…`** + **`make olddefconfig`** for
  reproducible, CI-friendly configuration.
- Watch for **`depends on` hiding options** and **board `select`s forcing them** — and
  commit the **defconfig**, not the full `.config`.
