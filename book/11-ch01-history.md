# The History of PC Firmware

Firmware is the first code a processor runs. To understand why coreboot exists —
and why it is shaped the way it is — you have to understand the forty-year
accumulation of decisions, compatibility hacks, and business models that produced
the firmware coreboot set out to replace.

## Early PC firmware and the IBM PC BIOS

When IBM shipped the Personal Computer in 1981, it included a **Basic
Input/Output System (BIOS)** in a mask-programmed ROM. The BIOS had three jobs:
run a **Power-On Self-Test (POST)** to bring the machine to a known state, provide
a library of **software-interrupt services** (`INT 10h` for video, `INT 13h` for
disk, `INT 16h` for keyboard, and so on) so that operating systems and
applications did not have to talk to hardware directly, and finally **load the
boot sector** of the first bootable disk and jump into it.

Two properties of that original design cast a very long shadow:

- The IBM PC's CPU, the Intel 8088, started executing in **16-bit real mode** at a
  fixed physical address near the top of the 1 MiB address space — the **reset
  vector** at `0xFFFF0`. Every x86 CPU since, including a 2026 server part, still
  powers on in 16-bit real mode at `0xFFFFFFF0` for backward compatibility.
- IBM published the BIOS interface but copyrighted the BIOS *code*. Compaq's
  clean-room reimplementation in 1982–83 established that the **interface**, not
  the code, was what software depended on. This created the clone market and an
  entire industry of independent BIOS vendors (IBVs) — American Megatrends (AMI),
  Award, Phoenix — who licensed firmware to motherboard makers.

## Legacy BIOS architecture and its limits

A "legacy" PC BIOS is a monolithic 16-bit program. Its service model — interrupt
vectors pointing at handlers in ROM, data in the BIOS Data Area at `0x400` — was
adequate when an OS was a single-tasking 16-bit program. It aged badly:

- **16-bit real mode** addresses only 1 MiB and has no memory protection. Modern
  CPUs spend most of boot just getting *out* of the mode they are forced to start
  in.
- The **interrupt-service model** is slow and single-threaded, and it assumes a PC/AT
  device complement (a PS/2 keyboard controller, a PIC, a PIT, a floppy
  controller) that no longer physically exists and must be *emulated* by chipset
  logic and System Management Mode.
- The **MBR boot protocol** reads a single 512-byte sector and limits bootable
  disks to 2 TiB.
- BIOS was **closed and board-specific**. Fixing a bug meant waiting for a vendor
  blob you could not inspect.

These limits motivated two very different responses: Intel's **EFI/UEFI**, which
modernized the firmware *interface* while keeping it large and vendor-controlled,
and **LinuxBIOS/coreboot**, which attacked the problem from the opposite
direction — throw the legacy environment away and do the minimum.

## EFI and UEFI

Intel began the **Extensible Firmware Interface (EFI)** in the late 1990s for the
Itanium, which had no legacy BIOS. EFI replaced real-mode interrupt services with a
32-/64-bit environment, a driver model, a boot manager, the **GUID Partition Table
(GPT)**, and boot-time/runtime **services**. In 2005 the specification moved to the
**Unified EFI Forum** and became **UEFI**. The dominant open implementation is
Intel's **TianoCore / edk2**.

UEFI solved real problems (large disks, a sane driver model, Secure Boot) but kept
the firmware *big*: a full UEFI implementation is a small operating system in the
flash chip, with a network stack, a shell, and a large attack surface. It is
typically still proprietary at the platform level. coreboot takes the opposite
stance — and, tellingly, can *host* edk2 as a mere payload when a UEFI interface is
needed (see Part III).

## LinuxBIOS: origins

In **1999**, **Ron Minnich**, then at **Los Alamos National Laboratory**, was
building large Linux compute clusters and fighting the PC BIOS at every turn:
proprietary, slow, unable to boot reliably over the network, and impossible to
debug at scale. His idea was radical in its simplicity: do only the hardware
initialization that is *physically necessary* — bring up the CPU and DRAM — and
then immediately start a **Linux kernel** from flash, letting Linux's mature
drivers do everything else. The project was called **LinuxBIOS**, and it began as
part of the lab's **Clustermatic** high-performance-computing stack.

That founding insight — *initialize the silicon, then get out of the way and hand
off to something more capable* — is still the architectural heart of coreboot. The
"something more capable" was generalized from "a Linux kernel" to "a payload," but
the philosophy is unchanged.

::: note
The name "LinuxBIOS" was always slightly misleading: the project did not require
Linux as the payload, and most of its code is ordinary C, not a kernel. That
mismatch was one of the reasons for the later rename.
:::

## From LinuxBIOS to coreboot

By the mid-2000s the project had grown well beyond its cluster-boot origins,
supported many non-Linux payloads, and wanted a name that reflected what it
actually was — a firmware **core**. In **January 2008** the project was renamed
**coreboot**. The mechanical rename landed in a commit by **Stefan Reinauer** on
18 January 2008 that replaced nearly every occurrence of "LinuxBIOS" in the tree;
a few historical references were deliberately left intact. Ron Minnich's note to
the mailing list on 12 January 2008 marked roughly a decade since the first
successful LinuxBIOS boot.

The codebase also underwent a major architectural generation change around this
period, from the v1/v2 era to the current tree (often called "v4"), with the
staged `bootblock/romstage/ramstage` model, Kconfig-based configuration borrowed
from the Linux kernel, and CBFS.

## The current coreboot ecosystem

Today coreboot is a mature project with a quarterly release cadence (versions are
dated `YY.MM`; the release current at the time of writing is **26.09**, with
**26.12** due in mid-December 2026). It is governed by a group of maintainers,
developed through a **Gerrit** code-review server at `review.coreboot.org`, and
tested by continuous integration. Its single largest deployment is **Chromebooks**:
Google has shipped coreboot on hundreds of millions of Chrome OS devices, which is
why the `google` mainboard directory is by far the largest in the tree and why the
project's verified-boot and `depthcharge` infrastructure is so well developed.

Around coreboot sits a family of related open-firmware efforts — **Libreboot** (a
downstream distribution that ships only blob-free configurations), **Heads** (a
measured-boot payload/runtime for tamper-evident laptops), **LinuxBoot** (a payload
that boots a Linux kernel + initramfs as the boot environment, popular in
hyperscale data centers), and **oreboot** (a Rust, blob-free reimplementation of
coreboot's ideas). These are compared in Part X.

## Why this history matters to an engineer

Three practical consequences follow directly from this history and recur
throughout the book:

1. **The reset vector is still 16-bit.** coreboot's earliest code on x86 runs in
   real mode and must climb out of it. This is why the bootblock exists and why
   x86 boot is more intricate than on ARM or RISC-V.
2. **"Firmware" and "boot policy" are separable.** LinuxBIOS proved you can split
   silicon init from the decision of what to boot. That split *is* the
   coreboot + payload model.
3. **Openness is a boundary, not an absolute.** coreboot is open, but it runs on
   silicon whose vendors ship closed init blobs (FSP, AGESA) and management engines
   (ME, PSP). Much of the practical art of coreboot is managing that boundary.

![The modern firmware/payload landscape: coreboot does minimal silicon init, then hands off to a payload that implements boot policy; legacy BIOS and UEFI are monolithic by comparison.](figures/firmware-landscape.svg)
