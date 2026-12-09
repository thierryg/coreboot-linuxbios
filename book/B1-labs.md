# Laboratory Program {.unnumbered}

These labs take you from an empty machine to building, inspecting, and (safely, in QEMU)
booting coreboot, then outline the hardware-facing exercises. **Labs 1–8 run entirely in
software with no hardware risk.** Labs touching real flash (11–18) carry the Part VIII
safety rules; where an exercise is destructive, a QEMU-based safe alternative is given.

Every lab follows the same shape: **Objective · Prerequisites · Steps · Expected result ·
Validation · Troubleshooting**.

## Lab 1 — Set up a coreboot development environment

**Objective.** A working build host with host packages and the cross-toolchain.
**Prerequisites.** A modern Linux host (Debian/Ubuntu/Fedora/Arch), ~30 GB free, network.
**Steps.**
```sh
# Debian/Ubuntu (see Chapter 16 for Fedora/Arch):
sudo apt-get install -y bison build-essential curl flex git gnat \
    libncurses-dev libssl-dev zlib1g-dev pkgconf python-is-python3
git clone https://review.coreboot.org/coreboot && cd coreboot
make crossgcc-i386 CPUS=$(nproc)      # build the x86 toolchain (long, once)
```
**Expected.** `util/crossgcc/xgcc/bin/` populated; `make help_toolchain` lists i386.
**Validation.** `ls util/crossgcc/xgcc/bin/ | head` shows `i386-elf-*` tools.
**Troubleshooting.** Missing `gnat` → install the Ada compiler; toolchain build fails → check
disk space and that host packages installed cleanly.

## Lab 2 — Clone and inspect the official repository

**Objective.** Understand the tree you will work in.
**Steps.**
```sh
ls src util payloads 3rdparty Documentation      # top level (Chapter 19)
ls src/soc/intel src/soc/amd                      # SoC families
ls src/mainboard | wc -l                          # vendor count
sed -n '1,40p' src/mainboard/emulation/qemu-i440fx/Kconfig  # a real board
```
**Expected.** You can name what lives in each top-level directory.
**Validation.** Locate where you would change (a) a board's GPIOs, (b) CBFS code, (c) a host
tool — compare against the Chapter 19 table.

## Lab 3 — Verify source integrity and provenance

**Objective.** Practice the Chapter 18 distinctions.
**Steps.**
```sh
git fsck --full                       # object integrity
git rev-parse HEAD                    # the exact commit you have
git log -1 --show-signature           # is HEAD signed?
git tag -v 26.09 2>&1 | head          # is a release tag signed? (needs the key)
git submodule status                  # record submodule pins (provenance)
```
**Expected.** You can state what each command proves — and what it does *not*.
**Validation.** Write one sentence each for integrity, authenticity, provenance,
reproducibility about your checkout.
**Troubleshooting.** `git tag -v` fails with "no signature"/"no public key" → that tag is
unsigned or you lack the key; fall back to an out-of-band commit hash (Chapter 18).

## Lab 4 — Explore supported motherboards

**Objective.** Use the status workflow (Chapter 14).
**Steps.**
```sh
find src/mainboard -maxdepth 2 -name Kconfig | head
grep -rl "SOC_INTEL_METEORLAKE" src/mainboard | head   # boards on a given SoC
```
Then open `https://coreboot.org/status/` and the latest release notes in a browser.
**Expected.** You can go from "a board" to its SoC/arch and its reported status.
**Validation.** Produce a one-row, fully-sourced compatibility entry (Chapter 14) for any one
in-tree board.

## Lab 5 — Configure coreboot for a target

**Objective.** Create a build configuration for the QEMU i440fx board.
**Steps.**
```sh
make menuconfig
#   Mainboard -> vendor: Emulation ; model: QEMU x86 i440fx/piix4
#   Payload   -> SeaBIOS
make savedefconfig && cat defconfig
```
**Expected.** A `.config` and a minimal `defconfig` selecting the emulation board + SeaBIOS.
**Validation.** `grep -E 'QEMU_X86_I440FX|PAYLOAD_SEABIOS' .config` shows both `=y`.

## Lab 6 — Compile a complete firmware image

**Objective.** Build `coreboot.rom` and boot it in QEMU.
**Steps.**
```sh
make -j"$(nproc)"
ls -l build/coreboot.rom
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio
```
**Expected.** The serial console shows coreboot's banner, stages, and SeaBIOS starting.
**Validation.** You see `coreboot-<version>` and the payload banner on serial.
**Troubleshooting.** "doesn't fit" → ROM size/payload (Chapter 23); no serial → confirm
`-serial stdio` and `CONSOLE_SERIAL`.

## Lab 7 — Inspect CBFS contents

**Objective.** Read the structure of your image (Chapter 10).
**Steps.**
```sh
cbfstool build/coreboot.rom print
cbfstool build/coreboot.rom layout
cbfstool build/coreboot.rom extract -n fallback/payload -f payload.bin
```
**Expected.** A listing with `fallback/romstage`, `fallback/ramstage`, `fallback/payload`.
**Validation.** Identify each file's type and compression; locate the payload.

## Lab 8 — Build and integrate SeaBIOS (swap the payload)

**Objective.** Change the boot interface by swapping payloads.
**Steps.**
```sh
# Already SeaBIOS from Lab 5; now try GRUB2 or coreinfo as an experiment:
make menuconfig           # Payload -> GRUB2 (or coreinfo), then rebuild
make -j"$(nproc)"
cbfstool build/coreboot.rom print | grep payload
qemu-system-x86_64 -bios build/coreboot.rom -serial stdio
```
**Expected.** The new payload appears in CBFS and runs in QEMU.
**Validation.** The payload banner changes accordingly.

## Labs 9–18 — Outlines

::: note
**Outlines (foundation release).** Labs 9–10 are software-only; **Labs 11–18 touch real
hardware** and require the Part VIII safety discipline. Safe QEMU alternatives are noted.
:::

- **Lab 9 — Modify a source file and rebuild.** Add a `printk(BIOS_INFO, …)` to a ramstage
  file, rebuild, and see it in the QEMU serial log. *(Software-only; Chapters 25–26.)*
- **Lab 10 — Create and apply a patch.** `git commit -s`, `git format-patch -1`, apply it on a
  fresh clone with `git am`. *(Software-only; Chapter 25.)*
- **Lab 11 — Inspect firmware with flashrom (read-only).** `sudo flashrom -p internal` to
  *detect* the chip only — no write. *(Low risk; Chapter 29.)*
- **Lab 12 — Read and back up an existing SPI flash.** `flashrom -r` twice, `cmp` the reads;
  store off-device. *(Prerequisite for anything destructive; Chapter 30.)*
- **Lab 13 — Flash a compatible development board.** Full Chapter 30–31 procedure on a
  disposable board with an external programmer ready. *QEMU alternative:* rebuild and boot the
  emulation target instead.
- **Lab 14 — Debug a firmware boot failure.** Deliberately misconfigure, then diagnose via
  serial/`cbmem -c`/POST codes. *QEMU alternative:* break a QEMU build and debug with `gdb`
  (Chapter 34).
- **Lab 15 — Analyze ACPI tables under Linux.** `acpidump`/`iasl -d`; compare firmware intent
  to OS view. *(Software-only on any coreboot or vendor machine; Chapter 35.)*
- **Lab 16 — Firmware security assessment.** `cbfstool`/`ifdtool -d`/`intelmetool`; check vboot,
  WP, descriptor locks, DMA protection (Chapters 12, 38).
- **Lab 17 — Automated build pipeline.** Containerized reproducible build + byte-compare
  (Chapters 18, 22).
- **Lab 18 — Prepare a firmware recovery procedure.** Write and rehearse a recovery runbook;
  verify the external-programmer path restores a backup (Chapter 32).

## Takeaways

- Labs 1–8 give you the **full software loop** — environment, source, verify, explore,
  configure, build, inspect, swap payload — with **zero hardware risk**.
- The hardware labs (11–18) are gated by the **Part VIII safety discipline**: detect and back
  up before any write, and keep a tested recovery path.
- Prefer the **QEMU alternatives** to learn destructive procedures before performing them on
  hardware.
