#!/usr/bin/env bash
# Boot a built coreboot.rom under QEMU (book Lab 6 / Lab 14).
set -euo pipefail
ROM="${1:-build/coreboot.rom}"
[ -f "$ROM" ] || { echo "usage: $0 [path/to/coreboot.rom] [-gdb]"; exit 1; }
if [ "${2:-}" = "-gdb" ]; then
  echo "Waiting for gdb on tcp::1234 (connect: target remote :1234) ..."
  exec qemu-system-x86_64 -bios "$ROM" -serial stdio -s -S
else
  exec qemu-system-x86_64 -bios "$ROM" -serial stdio
fi
