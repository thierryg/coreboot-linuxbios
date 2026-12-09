# Payloads

The **payload** is the program coreboot runs after it finishes initializing hardware.
It is where **boot policy** lives — which OS, from where, with what interface. This
separation of silicon init (coreboot) from boot policy (payload) is coreboot's defining
architectural choice, and the payload is where you exercise it. This chapter surveys the
payloads coreboot supports (verified against `payloads/external/` upstream) and how to
choose among them.

## The payload model

A payload is an ordinary program compiled to coreboot's **payload format** (ELF segments
with load addresses plus an entry point), stored as a `payload`-type file in CBFS, and
loaded/decompressed/entered by ramstage. coreboot passes it the **coreboot tables**
(memory map, framebuffer, serial console, CBMEM location). Many payloads link against
**libpayload** (`payloads/libpayload`), a small coreboot-provided C library that parses
those tables and offers drivers (USB, console, framebuffer) so payloads need not
reimplement them.

coreboot can carry more than one boot path: a primary payload plus, e.g., a secondary
payload or a setup/menu, and payloads can **chain-load** one another (SeaBIOS can load
GRUB; edk2 can load anything UEFI).

## The supported payloads

Verified against the upstream `payloads/external/` directory, coreboot integrates:

| Payload | What it is | Best for |
|---|---|---|
| **SeaBIOS** | A legacy 16-bit BIOS implementation | Booting OSes/bootloaders that expect a classic BIOS (CSM-style), VGA option ROMs |
| **edk2 (TianoCore)** | A full UEFI implementation as a payload | UEFI Secure Boot, UEFI OSes/installers, GOP graphics |
| **GRUB2** | The GRUB bootloader as a payload | Flexible multiboot, booting straight to a kernel/menu from firmware |
| **LinuxBoot** | A Linux kernel + initramfs (often u-root) as the boot environment | Servers/hyperscale: boot policy in Linux userspace |
| **depthcharge** | Google's Chrome OS payload | Chromebooks; tightly coupled to vboot |
| **U-Boot** | The U-Boot bootloader/monitor | Embedded/ARM-style workflows |
| **iPXE** | Network-boot firmware | PXE/HTTP network boot, netbooting appliances |
| **Memtest86+** | Memory tester | Diagnostics as a selectable payload |
| **FILO** | Small coreboot-native bootloader | Minimal direct kernel/disk boot |
| **coreDOOM / tint / coreinfo** | Demos / info tools | Testing the framebuffer/payload path, bring-up |
| **BOOTBOOT, CrabEFI, leanefi, skiboot** | Specialized/alternative loaders & firmware | Niche and platform-specific boot environments |

(`payloads/external/` at the verified revision also includes `Memtest86Plus`, `linux`,
and others; this table covers the ones you will most often choose.)

## Choosing a payload

The decision follows the boot interface you need:

- **"I want it to behave like a normal BIOS PC."** → **SeaBIOS**. Boots Linux, BSD,
  Windows (via its bootloader), and legacy option ROMs. Small and fast.
- **"I need UEFI"** (Secure Boot, a UEFI-only OS/installer, GOP). → **edk2**. You are
  re-adding a UEFI environment on purpose, with its size and surface.
- **"Boot straight to my kernel / a menu."** → **GRUB2** (full-featured) or **FILO**
  (minimal).
- **"Servers; put boot logic in Linux userspace."** → **LinuxBoot** (with u-root). Boot
  policy becomes shell/Go instead of firmware C; strong for fleets.
- **"Chromebook."** → **depthcharge** + vboot (not really a free choice; it is the
  platform's model).
- **"Embedded / network appliance."** → **U-Boot** or **iPXE**.

::: note
A payload can host another. A common pattern is SeaBIOS → a disk bootloader, or edk2 →
a UEFI boot manager. "Choosing a payload" often means choosing the *first* link in the
boot chain, not the whole chain.
:::

## Building and integrating a payload

Payloads are fetched and built from `payloads/external/` as part of the coreboot build,
driven by Kconfig. In `make menuconfig`, under **Payload**, you select the payload type
(`CONFIG_PAYLOAD_SEABIOS`, `CONFIG_PAYLOAD_EDK2`, `CONFIG_PAYLOAD_GRUB2`,
`CONFIG_PAYLOAD_LINUXBOOT`, `CONFIG_PAYLOAD_NONE`, …). The build then clones/builds the
chosen payload at a pinned revision and runs `cbfstool add-payload` to place it as
`fallback/payload`. You can also build a payload separately and add it by hand:

```sh
$ cbfstool build/coreboot.rom add-payload -f seabios.elf -n fallback/payload -c lzma
```

`CONFIG_PAYLOAD_NONE` builds a coreboot with no payload — useful during bring-up when
you only want to see the console reach "jumping to payload."

## coreboot vs. LinuxBoot vs. UEFI — a clarification

These are frequently muddled; keep the scopes straight:

- **coreboot** is *firmware* (silicon init). It is not a bootloader and not a UEFI
  implementation.
- **UEFI/edk2** is an *interface + environment*. As a coreboot payload it provides UEFI
  services on top of coreboot's init. Standalone vendor UEFI does both jobs in one blob.
- **LinuxBoot** is a *payload*: it uses a Linux kernel as the boot environment, so your
  boot logic is ordinary Linux userspace (u-root). It replaces the UEFI/BIOS boot
  *environment*, not coreboot's silicon init.

So "coreboot vs. UEFI" is a category error: the honest comparison is **coreboot +
payload** vs. a **monolithic UEFI firmware** (Chapter 41).

## Takeaways

- The **payload** is where boot policy lives; coreboot loads it from CBFS and passes it
  the coreboot tables (often consumed via **libpayload**).
- coreboot supports a **wide payload set** — SeaBIOS (legacy BIOS), edk2 (UEFI), GRUB2,
  LinuxBoot (servers), depthcharge (Chromebooks), U-Boot/iPXE (embedded/network), plus
  diagnostics and niche loaders — selected via **Kconfig** and chainable.
- Keep the scopes straight: coreboot is firmware, **UEFI/LinuxBoot are payload-level**
  choices layered on top of it.
