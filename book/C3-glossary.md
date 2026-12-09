# Glossary {.unnumbered}

Terms are defined for their meaning **in coreboot**. Cross-references point to the chapter
with the full treatment.

**ACPI (Advanced Configuration and Power Interface).** Tables plus a bytecode language (AML)
through which firmware describes the platform to the OS: interrupts, PCIe config base, power
states, and device methods. coreboot generates ACPI largely from the devicetree (Ch 2, 7, 35).

**AGESA (AMD Generic Encapsulated Software Architecture).** AMD's silicon-init library (binary
blobs historically); provides memory and chipset init that coreboot calls on AMD. See
*openSIL* (Ch 6, 27).

**AML (ACPI Machine Language).** The bytecode compiled from ASL (`.asl` via IASL) that forms
the DSDT/SSDT.

**Bootblock.** coreboot's first stage after the x86 reset vector: minimal CPU/chipset setup,
early console, and loading the next stage from CBFS (Ch 4, 8).

**Boot Guard (Intel).** A chipset mechanism that verifies coreboot's Initial Boot Block against
an OEM key hash fused at manufacture; can be configured to forbid unsigned firmware (Ch 12).

**CAR (Cache-as-RAM).** Using the CPU cache as temporary scratch RAM on x86 before DRAM is
initialized, so early C code has a stack (Ch 5).

**CBFS (coreboot Filesystem).** The flat, name-addressed archive inside flash that holds every
firmware component (stages, payload, microcode, data). Managed with `cbfstool` (Ch 10).

**CBMEM.** A region at the top of usable DRAM where coreboot stores data that must survive to
the payload/OS: the console log, timestamps, coreboot tables, ACPI. Read with `cbmem` (Ch 5, 34).

**coreboot.** The open-source firmware framework (formerly LinuxBIOS) that does minimal silicon
init and hands off to a payload. GPL-2.0 (Ch 1, 3).

**CPU microcode.** Encrypted, vendor-signed updates to the processor's instruction decoding and
errata; carried by firmware, applied early, opaque to it (Ch 2, 6).

**depthcharge.** Google's Chrome OS payload, tightly coupled to verified boot; the payload on
Chromebooks (Ch 11).

**DSDT (Differentiated System Description Table).** The main ACPI table of AML device
descriptions/methods (Ch 35).

**DRAM.** Main system memory; its initialization/training is the most platform-specific boot
step (Ch 5).

**EC (Embedded Controller).** A separate microcontroller (common on laptops/Chromebooks)
handling power, battery, keyboard, and thermals; coreboot talks to it over a host interface
(Ch 6).

**edk2 / TianoCore.** The open reference implementation of UEFI; usable as a coreboot payload to
provide a UEFI environment (Ch 11, 41).

**FADT (Fixed ACPI Description Table).** ACPI table describing fixed hardware and power-
management/sleep states (Ch 35).

**FMAP (Flash Map).** The top-level partition table of the flash image defining named regions
(WP_RO, RW_SECTION_A/B, caches). CBFS lives inside regions (Ch 10, 28).

**FSP (Firmware Support Package, Intel).** Intel's closed silicon-init blobs — FSP-T (temp RAM),
FSP-M (memory), FSP-S (silicon) — configured via UPDs and called by coreboot (Ch 6, 27).

**futility.** The vboot firmware utility: sign and inspect verified-boot images/keys (Ch 12, 42).

**Gerrit.** The code-review system coreboot develops on (`review.coreboot.org`); each commit is a
Change keyed by a Change-Id (Ch 24).

**GPIO (General-Purpose I/O).** Configurable pins; board GPIO configuration gates power, straps,
and buses and is a large part of a port (Ch 6, 7, 27).

**IASL.** The ACPI compiler (ASL→AML); part of coreboot's toolchain.

**IFD (Intel Flash Descriptor).** The structure at the start of Intel flash that partitions it
into regions (Descriptor/ME/GbE/BIOS) with access permissions; parsed by `ifdtool` (Ch 28).

**libgfxinit.** coreboot's open graphics-init library (Intel), an alternative to a closed
option ROM/GOP; needs the board VBT (Ch 6, 27).

**libpayload.** A small C library coreboot provides for payloads: parses the coreboot tables and
offers drivers (Ch 11).

**LinuxBIOS.** coreboot's original name (1999–2008), reflecting its roots booting a Linux kernel
from flash (Ch 1).

**LinuxBoot.** A payload that uses a Linux kernel + userspace (u-root) as the boot environment;
popular for servers (Ch 11, 41).

**LPC (Low Pin Count).** A legacy bus for Super I/O, EC, and TPM on older platforms (Ch 6).

**MADT (Multiple APIC Description Table).** ACPI table enumerating the interrupt controllers/
APICs (Ch 35).

**MCFG.** ACPI table giving the base address of PCIe configuration space (ECAM) (Ch 35).

**ME (Management Engine, Intel).** A co-processor in the chipset running its own firmware from
the flash, active before and during x86 boot; cannot be fully removed on current hardware;
`me_cleaner` can trim it on some generations (Ch 2, 6, 12).

**Measured Boot.** Recording a hash of each component into TPM PCRs before running it, enabling
attestation and sealing (Ch 12).

**MMIO (Memory-Mapped I/O).** Device registers exposed as physical addresses; assigned during
resource allocation (Ch 5).

**MRC cache.** Stored trained-memory parameters (an FMAP region) reused to speed subsequent
boots (Ch 5).

**NOR flash.** Byte-addressable (execute-in-place-capable) flash used for firmware; erased in
sectors (Ch 28).

**NVRAM.** Non-volatile storage for firmware options; read/written with `nvramtool` (Ch 42).

**openSIL.** AMD's open silicon-init library, an open direction replacing/augmenting AGESA
(Ch 6, 27, 41).

**Payload.** The program coreboot runs after init; implements boot policy (SeaBIOS, edk2, GRUB,
LinuxBoot, depthcharge, …) (Ch 11).

**PCI / PCIe.** The device bus coreboot enumerates and allocates resources for (open code in
`src/device/`) (Ch 4, 6).

**POST (Power-On Self-Test).** Early hardware checks; on x86, progress is emitted as POST codes
on port 0x80 (Ch 2, 34).

**postcar.** The stage that tears down CAR and switches execution to real DRAM (Ch 5, 8).

**PSP (Platform Security Processor, AMD).** An ARM core that runs first on AMD, loads early x86
code, and anchors Platform Secure Boot (Ch 2, 12).

**Ramstage.** The main DRAM-resident stage: device enumeration, resource allocation, device init,
ACPI/SMBIOS generation, SMM setup, payload load (Ch 4, 8).

**Romstage.** The CAR-resident stage that initializes/trains DRAM (Ch 4, 5, 8).

**SeaBIOS.** A legacy-BIOS payload for booting OSes/bootloaders that expect a classic BIOS
(Ch 11).

**SMBIOS (DMI).** Flat tables describing system inventory (board, BIOS version, memory), surfaced
via `dmidecode` (Ch 2, 4).

**SMM (System Management Mode).** The highest-privilege x86 mode, invisible to the OS, running
handlers in locked SMRAM; set up by ramstage; security-sensitive (Ch 4, 12).

**SoC (System-on-Chip).** Modern integrated silicon; coreboot supports it under `src/soc/`
(Ch 4).

**SPI (Serial Peripheral Interface).** The bus to the firmware flash chip; also to TPMs and
sensors (Ch 28, 29).

**sconfig.** The build-time compiler for `devicetree.cb` → static C structures (Ch 7).

**TPM (Trusted Platform Module).** A security chip providing PCRs, sealing, and a rollback
counter; the anchor for measured boot and anti-rollback (Ch 12).

**UEFI (Unified Extensible Firmware Interface).** A firmware specification/environment; coreboot
can provide it via the edk2 payload (Ch 1, 11, 41).

**Verified Boot (vboot).** Each stage refuses to run the next unless it verifies it against keys
in the write-protected RO region; uses A/B RW slots and recovery (Ch 12).

**VBT (Video BIOS Table).** Intel board graphics configuration data consumed by libgfxinit/GOP
(Ch 6, 27).

**WP (Write Protect).** Hardware mechanism (SPI `WP#` + status bits) making a flash range
read-only, used to protect the RO/recovery region (Ch 12, 28).
