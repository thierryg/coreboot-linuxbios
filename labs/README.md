# Lab assets

Supporting files for the laboratory program (book Part XI). Labs 1–8 are
software-only and carry no hardware risk; Labs 11–18 touch real flash and require
the Part VIII safety discipline.

- `qemu-i440fx-seabios_defconfig` — a minimal coreboot defconfig for the QEMU
  i440fx emulation target with the SeaBIOS payload (Labs 5–8).
- `run-qemu.sh` — boot a built `coreboot.rom` under QEMU with the serial console on
  stdio (Lab 6); pass `-gdb` to wait for gdb on :1234 (Lab 14).

Use these inside a coreboot checkout (see book Chapters 16–21).
