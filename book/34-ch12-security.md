# Firmware Security

Firmware is the base of every security property above it: it establishes the root of
trust, it is the most privileged code on the machine, and parts of it (SMM, the ME/PSP)
keep running underneath the OS. This chapter surveys coreboot's security
architecture — verified boot, measured boot, TPM, write protection, vendor anchors — and
is deliberately honest about the limits of open-firmware security.

## Root of trust: where trust begins

A **root of trust** is the first thing you must trust because nothing verified it. The
uncomfortable truth on modern x86 is that **coreboot is not the root of trust** — the
vendor security core is:

- On **Intel**, the **ME** (and, for verified boot, **Boot Guard**) runs first and can
  verify coreboot's initial block against keys fused into the chipset.
- On **AMD**, the **PSP** runs first, loads and can verify the earliest x86 code, and
  anchors **Platform Secure Boot (PSB)** against fuses.

Within coreboot itself, the root of trust is the **read-only (RO) region** of flash —
the recovery/golden firmware that, ideally, is hardware write-protected so it cannot be
altered in the field. Everything else (the RW updateable firmware) is verified *by* the
RO region.

## Verified Boot (vboot)

**Verified boot** (`CONFIG_VBOOT`, `src/security/vboot`, Google's `vboot` library in
`3rdparty/vboot`) makes each stage **refuse to run the next unless it verifies**. It is
the model Chromebooks use and is tightly tied to the FMAP layout:

- The flash is partitioned into a **RO** region (`WP_RO`) and two **RW** slots
  (`RW_SECTION_A`, `RW_SECTION_B`) — an **A/B** scheme for safe updates.
- The RO region holds the **root keys** and a minimal recovery firmware. It is meant to
  be **hardware write-protected**.
- **verstage** (Chapter 8) uses those keys to verify the signature/hash of the selected
  RW slot before executing it. If verification fails, it falls back to the other slot or
  to **recovery**.

![Verified boot as a sequence: the write-protected RO firmware verifies the signature of an RW slot (A or B) before jumping into it; on failure it tries the other slot or enters recovery, giving tamper-rejection plus safe updates.](figures/vboot-sequence.svg)

Verified boot gives two things at once: **integrity** (tampered RW firmware will not
run) and **resilience** (a bad update falls back to the known-good slot or recovery).

## Measured Boot and the TPM

Where verified boot *rejects* bad firmware, **measured boot** *records* what ran so a
later verifier can judge it. Before executing each component, firmware hashes it and
**extends** the hash into a **TPM Platform Configuration Register (PCR)** — an
append-only, order-sensitive accumulator. The final PCR values are a fingerprint of the
exact boot path.

![Measured boot as a sequence: each stage is hashed and extended into a TPM PCR before it runs; the resulting PCR values let a remote verifier attest, or seal a secret that only unseals if the measurements match.](figures/measured-boot.svg)

Measured boot (`CONFIG_TPM_MEASURED_BOOT`, `src/security/tpm`, `src/security/tcg`)
enables:

- **Sealing** — bind a secret (e.g. a disk-encryption key) to specific PCR values so it
  unseals only if the firmware is unchanged.
- **Remote attestation** — a server checks a signed quote of the PCRs before trusting the
  machine.

coreboot supports **TPM 1.2 and TPM 2.0** over LPC, SPT, or I²C. Note the division of
labor: coreboot *measures*; the *policy* (what PCR values are acceptable) lives in the OS
or a remote verifier.

## Firmware signing and anti-rollback

- **Signing.** RW firmware is signed with keys whose public halves live in the RO region
  (vboot uses RSA/ECDSA key hierarchies). `futility` (`util/futility`) signs and inspects
  vboot images.
- **Anti-rollback.** Each firmware image carries a version; the TPM stores a monotonic
  rollback counter so an attacker cannot downgrade you to an older, vulnerable but
  validly-signed firmware. This is essential — signatures alone do not stop rollback.

## Write protection and SPI flash lockdown

Integrity depends on the RO region actually being immutable:

- **Hardware write protection.** SPI NOR chips implement a `WP#`/status-register scheme;
  asserting WP (via a strap, a GPIO, or a jumper) makes a configured range read-only to
  software. On Chromebooks this is the famous "write-protect screw/strap."
- **Intel flash descriptor + lockdown.** The **IFD** (Chapter 28) defines regions and
  their read/write permissions; `src/security/lockdown` and chipset settings lock the
  SPI controller, the descriptor, and ranges at the end of boot so the booted OS cannot
  rewrite firmware.
- **SMM protection.** SMRAM is locked (`D_LCK`) so the running OS cannot read or modify
  SMM code.

::: warning
Write protection is only as good as its weakest link. A soft-only WP that firmware can
toggle, an unlocked descriptor, or a flash range left writable turns "verified boot"
into theater. Verifying real lockdown (`intelmetool`, `ifdtool`, chipset status) is part
of any serious deployment.
:::

## SMM security and DMA attacks

Two advanced surfaces every firmware security review covers:

- **SMM (System Management Mode).** The most privileged x86 mode, invisible to the OS. A
  bug in an SMM handler is a privilege-escalation or persistence primitive. coreboot
  keeps SMM small, locks SMRAM, and must validate pointers passed from the OS into SMM
  (the classic "SMM callout"/confused-deputy class of bugs).
- **DMA attacks.** A malicious device (Thunderbolt, PCIe) can read/write memory directly.
  Mitigation is configuring the **IOMMU (Intel VT-d / AMD-Vi)** and setting the ACPI DMA
  protection flags so the OS can lock DMA down early. Firmware that leaves DMA wide open
  undermines everything above it.

## Intel Boot Guard and AMD Platform Secure Boot

These vendor technologies anchor verified boot in **fuses**, below coreboot:

- **Intel Boot Guard** — the chipset verifies coreboot's **Initial Boot Block (IBB)**
  against an OEM key hash fused at manufacturing. In *verified* mode this is strong
  security; but it can be **fused to forbid unsigned firmware**, which *prevents* owners
  from running their own coreboot — security for the OEM, a lock for the user.
- **AMD PSB** — the analogous PSP-anchored mechanism, also fuse-based and one-way.

This is the sharpest tension in open firmware: the same primitive that provides a strong
root of trust can also permanently remove the owner's control. Which side you are on
depends on who holds the keys.

## Supply-chain security, persistence, and recovery

- **Supply chain.** Open source + **reproducible builds** let you verify that a shipped
  image matches published source — a defense proprietary firmware cannot offer. Submodule
  and toolchain integrity (Chapter 18) are part of this.
- **Firmware persistence.** Because firmware survives OS reinstalls, a firmware implant is
  a top-tier threat. RO write protection + measured boot + attestation are the defenses.
- **Recovery.** The RO region's job is to always be able to recover a bad RW update
  (Chapter 32). A design without a protected recovery path has no safety net.

## The limits of open-firmware security

Being honest, as the book promised:

- coreboot **cannot remove the ME/PSP** on current hardware; `me_cleaner` reduces but does
  not eliminate the ME. The true root of trust remains vendor silicon.
- **FSP/AGESA are closed**: code you cannot audit runs with full privilege during memory
  and silicon init.
- **Open ≠ automatically secure.** Verified boot, lockdown, and DMA protection must be
  *configured correctly*; a misconfigured open firmware can be weaker than a hardened
  proprietary one.
- **Physical access** (an external SPI programmer on an unprotected chip) defeats
  software protections — which is also exactly how *you* flash and recover (Part VIII).

## Takeaways

- coreboot provides a coherent security stack — **RO root of trust, verified boot (A/B),
  measured boot into a TPM, signing, anti-rollback, write protection, SMM/DMA
  hardening** — but on modern x86 the **true root of trust is vendor silicon** (ME/PSP,
  Boot Guard/PSB).
- **Verified boot rejects**, **measured boot records**; both need the right **FMAP
  layout, keys, TPM, and hardware write protection** to be real, not decorative.
- Open firmware's security advantage is **auditability and reproducibility**, but it is
  bounded by **closed blobs and fuse-anchored vendor controls** — understand exactly where
  that boundary sits on *your* platform.
