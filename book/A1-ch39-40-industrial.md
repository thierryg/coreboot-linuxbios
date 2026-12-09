# coreboot in Enterprise Infrastructure

::: note
**Chapter outline (foundation release).**
:::

**Scope.** Where and why organizations deploy coreboot at scale.

- **Data centers / cloud / hyperscale:** fast, auditable, scriptable boot; **LinuxBoot** payload
  puts boot policy in Linux userspace (u-root); Open Compute Project overlap. Benefits: boot
  time across huge fleets, supply-chain transparency, no opaque vendor UEFI.
- **Network & security appliances:** routers, firewalls, storage and security appliances with
  minimal, controllable firmware and no interactive attack surface (detailed in Chapter 40).
- **Industrial / edge / embedded:** long-lifecycle devices whose owners need to maintain
  firmware themselves beyond a vendor's support window.
- **Operational constraints:** supportability (upstream status perishes), blob posture, remote
  maintainability, and qualification cost per hardware revision (Chapter 33).

**Authoritative sources.** coreboot `mainboard/` server directories (ocp, supermicro, gigabyte,
amd, intel), LinuxBoot project, OCP firmware resources, vendor documentation.

**Key points.** The enterprise case is **fast + auditable + maintainable boot on fleets**;
LinuxBoot is the common payload; the costs are per-board qualification and tracking upstream.

# coreboot and Network Engineering

::: note
**Chapter outline (foundation release).** Written for the senior network/systems engineer.
:::

**Scope.** coreboot for network appliances and remote infrastructure.

- **Appliance firmware:** minimal firmware that boots straight into a signed network OS, no
  interactive firmware UI to attack; PC Engines (`pcengines/apu2`), Protectli, and similar.
- **NIC initialization & network boot:** coreboot enumerates the NIC; **network boot** is a
  *payload* function — **iPXE** (PXE/HTTP), **edk2** (UEFI network), or **LinuxBoot** (netboot
  from Linux userspace).
- **Secure appliance design:** verified boot + write-protected RO + measured boot/attestation;
  lockdown; DMA protection — the Chapter 12 stack applied to appliances.
- **Remote maintenance & recovery:** vboot RW A/B for safe remote updates; the hard problem of
  recovering a remote brick (physical access, out-of-band management, redundant slots,
  watchdogs) — plan for it (Chapters 32–33).

**Authoritative sources.** coreboot network-appliance `mainboard/` dirs, iPXE/LinuxBoot docs,
`src/security/`, flashrom.

**Key points.** For network engineers coreboot means a **small, controllable, signed boot
path**; network boot lives in the **payload** (iPXE/edk2/LinuxBoot); and **remote recovery**
must be designed in, because a remote RO brick needs hands on the box.
