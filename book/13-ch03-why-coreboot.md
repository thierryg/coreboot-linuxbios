# Why coreboot?

Having seen what firmware does and where PC firmware came from, we can now state
precisely what coreboot is *for*. This chapter is the argument of the book in
miniature: the design philosophy, the problems coreboot solves, the trade-offs it
imposes, and the situations where it is — and is not — the right tool.

## The open-source firmware philosophy

coreboot's thesis is that **firmware is too important to be a black box**. The code
that runs before your OS has total control of the machine: it establishes the root
of trust, configures memory and I/O, and can hide from the OS entirely (SMM). If you
cannot read it, you cannot audit it, fix it, reproduce it, or truly trust it. Making
firmware free software (GPL-2.0) is, in this view, a prerequisite for security and
for user control — not a nicety.

From that thesis follow coreboot's concrete design values:

- **Do the minimum.** Initialize the hardware that must be initialized, then hand
  off. Everything optional belongs in a payload or the OS.
- **Separate mechanism from policy.** Silicon init (mechanism) is coreboot's job;
  what to boot (policy) is the payload's. This is the single most important
  architectural decision in the project.
- **Reuse mature code.** Rather than reimplement a network stack or filesystem
  drivers in firmware, boot something that already has them (Linux, via LinuxBoot;
  or SeaBIOS/edk2 for legacy/UEFI interfaces).

## Minimal firmware and a small trusted computing base

A legacy BIOS or a full UEFI implementation is, functionally, a small operating
system living in your flash chip: a driver model, a shell, sometimes a TCP/IP stack
and a web-capable setup UI. Every one of those features is **code that runs with
the highest privilege on the machine** and that you must trust.

coreboot's **ramstage** does resource allocation and table generation and then
leaves. The result is a dramatically smaller **trusted computing base (TCB)**: fewer
lines of privileged code means fewer bugs, a smaller attack surface, and an image
you can actually read in an afternoon. When you *do* need a big feature set (a full
UEFI environment, say), you add it explicitly as a payload, as a deliberate choice
with a visible cost — not as an always-present default.

## Fast boot

Because coreboot does so little, it boots fast. It skips the legacy option-ROM
dance, does not build a UEFI driver stack it will not use, and on well-tuned
platforms reaches the payload in a fraction of the time a vendor firmware takes. For
fleets that reboot often (cloud, CI, kiosks) and for latency-sensitive appliances,
this is a direct operational win. Boot time is measurable and tunable with
coreboot's built-in **timestamp** facility and the **CBMEM** console (Chapter 34).

::: note
"Fast boot" is a *consequence* of minimalism, not a feature bolted on. The same
minimalism is what makes coreboot auditable. The virtues reinforce each other.
:::

## Platform control and customization

With coreboot you own the firmware policy. You decide the payload, the boot order,
whether there is a setup screen at all, which devices are enabled, how verified boot
is configured, and what goes in the flash. A network appliance can boot straight
into a signed Linux image with no interactive firmware UI to attack. A secure
laptop can measure every stage into a TPM. A kiosk can disappear the boot menu
entirely. None of this requires begging a vendor for a special BIOS build.

## Reproducible builds and supply-chain transparency

coreboot aims for **reproducible builds**: the same source and toolchain produce a
bitwise-identical image, so a third party can verify that a shipped binary
corresponds to the published source. Combined with open source, this is a strong
supply-chain property — you are not merely trusting a vendor's claim about what is
in the flash; you can rebuild and compare. coreboot pins its own cross-toolchain
(via `util/crossgcc`) precisely so the build is deterministic (Chapter 22).

## Security and maintainability

Open, minimal, reproducible firmware supports security practices that closed
firmware cannot: independent audit, **verified boot** (reject unsigned next stages)
and **measured boot** (record what ran into a TPM), coordinated CVE response in the
open, and the ability to *fix a bug yourself* instead of waiting for an end-of-life
vendor. Maintainability cuts the other way too: because coreboot is a living
upstream project, a board that is not maintained *bit-rots* — another reason the
hardware-selection chapters (Part IV) stress current upstream status.

## Limitations and trade-offs

coreboot is not magic and not always the answer. Be honest about the costs:

- **It must be ported.** coreboot does not run on arbitrary hardware. Each mainboard
  needs explicit support; porting is a serious engineering effort (Chapter 27).
- **It depends on vendor blobs on modern x86.** Memory and silicon init on current
  Intel/AMD parts come from closed binaries — **FSP**, **AGESA/openSIL** — and the
  **ME/PSP** run regardless. coreboot reduces but does not eliminate closed code.
  "Blob-free" is achievable only on specific, mostly older, platforms (this is
  precisely Libreboot's niche).
- **Flashing can brick hardware.** Deploying coreboot usually means writing the SPI
  flash, with real risk (Part VIII).
- **Features you remove are features you must replace.** No UEFI by default means no
  Secure Boot, no UEFI network boot, etc., unless you add a payload that provides
  them.
- **Hardware support is uneven and perishable.** Architectural support for a SoC
  does not mean *your* mainboard is supported, and boards can be dropped.

![Where coreboot sits in the firmware landscape and what it delegates: silicon init stays in coreboot; boot policy, legacy/UEFI interfaces, and OS loading move into a payload of your choice.](figures/firmware-landscape.svg)

## Practical industrial use cases

coreboot earns its keep where its properties matter:

- **Chromebooks (the flagship).** Every Chrome OS device uses coreboot +
  depthcharge + verified boot. This is coreboot's largest and most battle-tested
  deployment and drives much of its development.
- **Hyperscale servers.** Operators use coreboot (often with the LinuxBoot payload)
  to get fast, auditable, scriptable boot on fleets, replacing opaque vendor UEFI.
  The Open Compute Project ecosystem overlaps heavily here.
- **Network and security appliances.** Firewalls and routers (e.g. PC Engines
  boards historically) boot minimal, controllable firmware with no interactive
  attack surface.
- **Privacy/security laptops.** Vendors such as Purism, System76, Star Labs, and
  NovaCustom ship coreboot (sometimes with Heads) for auditability and
  tamper-evidence.
- **Embedded and industrial x86.** Long-lifecycle devices benefit from firmware they
  can maintain themselves rather than depending on a vendor's support window.

## Takeaways

- coreboot trades **generality for control**: you give up "runs everywhere" and gain
  a minimal, auditable, fast, reproducible, customizable firmware.
- The **mechanism/policy split** (coreboot core + payload) is the idea everything
  else hangs on.
- The honest limits — **porting effort, vendor blobs, flashing risk, perishable
  board support** — are not footnotes; they drive the hardware-selection and
  build-environment decisions in Parts IV–V.
