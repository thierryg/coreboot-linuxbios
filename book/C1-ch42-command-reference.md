# Command Reference

A consolidated reference for the commands used throughout the book. Tool and option names are
verified against the upstream tree / flashrom at the reference revision. Run each tool's
`--help`/man page for the authoritative, current option set.

## Build & configuration (`make` / Kconfig)

| Command | Purpose |
|---|---|
| `make menuconfig` / `nconfig` / `xconfig` | Interactive configuration |
| `make defconfig KBUILD_DEFCONFIG=<file>` | Start from a defconfig |
| `make olddefconfig` | Fill unset symbols with defaults (non-interactive) |
| `make savedefconfig` | Write a minimal `defconfig` |
| `make -j"$(nproc)"` | Build `build/coreboot.rom` |
| `make clean` / `make distclean` | Remove artifacts / also `.config` |
| `make crossgcc-<arch> CPUS=$(nproc)` | Build a target cross-toolchain |
| `make help` / `make help_toolchain` | List targets / toolchain targets |
| `make what-jenkins-does` | Build as upstream CI does (reproducible) |
| `make lint` | Run style/lint checks (`util/lint`) |
| `make V=1 ...` | Verbose build (show real commands) |

## git (contribution essentials)

| Command | Purpose |
|---|---|
| `git clone https://review.coreboot.org/coreboot` | Clone the tree |
| `git submodule update --init --checkout` | Fetch submodules (`3rdparty/*`) |
| `git grep -n <pat>` / `git blame <file>` | Search / annotate |
| `git commit -s` | Commit with `Signed-off-by` |
| `git format-patch -1` / `git am <patch>` | Export / apply a patch (series) |
| `git apply <diff>` / `patch -p1 < diff` | Apply a bare diff |
| `git push origin HEAD:refs/for/main` | Push a change to Gerrit |
| `git tag -v <tag>` / `git log --show-signature` | Verify signatures (if present) |

## cbfstool (CBFS/FMAP)

Verified subcommands: `print`, `layout`, `extract`, `add`, `add-stage`, `add-payload`,
`add-flat-binary`, `remove`, `create`, `read`, `write`, `expand`, `truncate`, `compact`.

```sh
cbfstool <image> print                              # list files
cbfstool <image> layout                             # FMAP regions
cbfstool <image> print -r FW_MAIN_A                 # a specific region
cbfstool <image> extract -n <name> -f out.bin       # extract a file
cbfstool <image> add -f f.bin -n name -t raw        # add a raw file
cbfstool <image> add-payload -f p.elf -n fallback/payload -c lzma
cbfstool <image> remove -n <name>                   # remove a file
```

## flashrom (reading/writing flash)

Verified options: `-p/--programmer`, `-r/--read`, `-w/--write`, `-v/--verify`, `-E/--erase`,
`-c/--chip`, `-l/--layout`, `-i/--image`, `--flash-contents`, `-V` (verbose), `--progress`.
Verified programmer names: `internal`, `ch341a_spi`, `linux_spi`, `dediprog`, `ft2232_spi`,
`serprog`, `buspirate_spi`, `raiden_debug_spi`, `stlinkv3_spi`, `dirtyjtag_spi`, `pickit2_spi`.

```sh
flashrom -p internal                                # detect chip (no op)
flashrom -p ch341a_spi -r backup.rom                # read/backup
flashrom -p ch341a_spi -w coreboot.rom -v           # write + verify
flashrom -p internal -l layout.txt -i bios -w coreboot.rom   # region-only write
flashrom -p linux_spi:dev=/dev/spidev0.0 -r backup.rom       # Raspberry Pi
```

::: danger
`-w`/`-E` modify hardware. Always `-r` a verified backup first and have an external recovery
path (Chapters 30–32). Commands are shapes, not board recipes.
:::

## ifdtool (Intel flash descriptor)

```sh
ifdtool -d <image>              # dump descriptor + region layout
ifdtool -f layout.txt <image>   # emit a flashrom-compatible layout file
ifdtool -u ...                  # unlock descriptor regions (advanced; see --help)
```

## cbmem (post-boot analysis, from Linux)

```sh
sudo cbmem -c       # dump the coreboot console log
sudo cbmem -t       # boot timestamps (profiling)
sudo cbmem -l       # list CBMEM entries
```

## Other utilities (in `util/`)

| Tool | Purpose |
|---|---|
| `nvramtool` | Read/write coreboot NVRAM/option settings |
| `superiotool` | Detect/dump Super I/O chips |
| `inteltool` | Dump Intel chipset registers |
| `intelmetool` | Inspect Intel ME state |
| `me_cleaner` | Neutralize/trim the ME region (supported platforms) |
| `amdfwtool` | Build/inspect the AMD firmware (PSP) directory |
| `futility` | vboot signing/inspection (keys, vblocks) |
| `sconfig` | Compile `devicetree.cb` (build-time) |
| `spd_tools` / `intelp2m` / `autoport` | SPD generation / GPIO conversion / port scaffolding |
| `board_status` | Generate/submit a board boot report |

## QEMU (emulation)

```sh
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio          # boot + console
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio -s -S    # wait for gdb :1234
```

## Takeaways

- The daily commands cluster into **build/config (`make`)**, **image (`cbfstool`)**,
  **flash (`flashrom`/`ifdtool`)**, **analysis (`cbmem`)**, and **contribution (`git`/Gerrit)**.
- Verified names and options are listed here; always confirm with each tool's own `--help`,
  since upstream evolves.
- Flashing commands are **shapes** — adapt them to your board and never skip the backup.
