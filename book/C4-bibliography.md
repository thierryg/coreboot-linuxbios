# Bibliography and Technical References {.unnumbered}

Sources are grouped by type. Official project documentation and source are primary; use them in
preference to any secondary summary (including this book) for current, version-sensitive facts.

## Official coreboot resources

- **coreboot project site** — <https://www.coreboot.org/> — project home, news, community. *Why
  it matters:* the entry point to everything below. *Chapters:* 1, 3.
- **coreboot documentation** — <https://doc.coreboot.org/> — the Sphinx-built manual
  (getting_started, tutorial, mainboard, soc, security, releases). *Why:* the authoritative
  how-to and architecture reference. *Chapters:* most.
- **Board status database** — <https://coreboot.org/status/> — reported-working boards and test
  reports. *Why:* ground truth for *reported* hardware support. *Chapters:* 13, 14.
- **Gerrit (code review)** — <https://review.coreboot.org/> — the development and review server;
  canonical clone URL. *Why:* ground truth for *source existence* and contribution. *Chapters:*
  17, 18, 24.
- **Source mirror (GitHub)** — <https://github.com/coreboot/coreboot> — official read-only
  mirror. *Why:* convenient browsing/CI. *Chapters:* 17, 19.
- **Release notes** — <https://doc.coreboot.org/releases/> — per-quarter added/removed/changed.
  *Why:* ground truth for *what changed* each release (e.g. 26.09, 26.12). *Chapters:* 1, 13, 14.
- **coreboot blog** — <https://blogs.coreboot.org/> — release announcements and project news.
  *Chapters:* 1, 13.

## Firmware and flashing tools

- **flashrom** — <https://www.flashrom.org/> and <https://github.com/flashrom/flashrom> — the
  universal flasher: programmers, chip support, CLI. *Why:* the authority for reading/writing
  flash and programmer compatibility. *Chapters:* 29–32, 42.
- **TianoCore / edk2** — <https://www.tianocore.org/> — the open UEFI implementation used as a
  coreboot payload. *Chapters:* 11, 41.
- **Intel FSP** — <https://www.intel.com/content/www/us/en/developer/articles/technical/intel-firmware-support-package.html>
  — the Intel silicon-init package coreboot calls on Intel. *Chapters:* 6, 27.

## Security standards and guidance

- **Trusted Computing Group** — <https://trustedcomputinggroup.org/> — TPM and measured-boot
  specifications. *Chapters:* 12, 35.
- **NIST** — <https://www.nist.gov/> and <https://csrc.nist.gov/> — platform-firmware security
  and resiliency guidance (e.g. SP 800-147/155/193 families). *Chapters:* 12, 33, 38.
- **CISA** — <https://www.cisa.gov/> — supply-chain and firmware-security advisories. *Chapters:*
  12, 38.

## Related firmware projects

- **LinuxBoot** — <https://github.com/linuxboot/linuxboot> — Linux-kernel-as-boot-environment
  payload. *Chapters:* 11, 39, 41.
- **Heads** — <https://github.com/linuxboot/heads> — measured-boot, tamper-evident runtime.
  *Chapters:* 12, 41.
- **Libreboot** — <https://libreboot.org/> — blob-free coreboot distribution. *Chapters:* 1, 41.
- **oreboot** — <https://github.com/oreboot/oreboot> — Rust, blob-free coreboot-like core.
  *Chapters:* 1, 41.
- **U-Boot** — <https://github.com/u-boot/u-boot> — bootloader/firmware, and a coreboot payload.
  *Chapters:* 11, 41.

## Historical sources

- **coreboot History page** — <https://coreboot.org/History> — project timeline, LinuxBIOS→coreboot.
  *Chapter:* 1.
- **coreboot mailing-list archives** — <https://mail.coreboot.org/> — primary sources for the
  1999 origin and the January 2008 rename. *Chapter:* 1.
- **"LinuxBIOS at Four" (Linux Journal)** and R. Minnich's talks/papers — context on the
  cluster-boot origins at Los Alamos. *Chapter:* 1.

## How to use these

For any version-sensitive claim, go to the **source tree** (existence), the **documentation/
release notes** (behavior/changes), the **status page** (hardware), and **flashrom** (flashing).
This book was compiled against those sources at the revision stated in the front matter; when
this book and current upstream disagree, **upstream wins**.
