# coreboot / LinuxBIOS — Complete Technical Reference & Training Course

A book-length technical reference, engineering handbook, and training course on
**coreboot** (formerly **LinuxBIOS**): open-source platform firmware that performs minimal
silicon initialization and then hands off to a *payload*.

The source is **Markdown**; the build pipeline renders diagrams and produces a professional
**PDF**. Everything here was compiled against **upstream coreboot 26.09 / HEAD `a0a65a8`**
(tree dated 2026-12-09) and **flashrom**, cloned and inspected directly; version-sensitive
facts are tagged, and anything not verifiable against current upstream is marked as such.

- **Read the book:** [`output/coreboot-complete-technical-reference.pdf`](output/coreboot-complete-technical-reference.pdf) (161 pages)
- **Hands-on material:** [`labs/`](labs/README.md), [`examples/`](examples/README.md)
- **Source pointers:** [`references/sources.md`](references/sources.md)

## What's inside

```
coreboot-linuxbios/
├── book/                      # the book source, one Markdown file per chapter/part
│   ├── 00-front-matter.md     #   cover text, foreword, provenance, prerequisites, …
│   ├── 10-part1.md … C5-index.md
│   ├── metadata.yaml          #   pandoc title/author/date metadata (the cover)
│   └── theme.css              #   the book theme (CSS Paged Media: cover, TOC, headers)
├── diagrams/
│   ├── mermaid/*.mmd          #   flowcharts and SEQUENCE diagrams (Mermaid)
│   ├── dot/*.dot              #   block / memory-map / layout diagrams (Graphviz)
│   ├── mermaid.config.json    #   Mermaid theme
│   └── rendered/*.svg         #   committed rendered output (build works without mmdc/dot)
├── scripts/
│   └── build-book.sh          #   Markdown + diagrams -> HTML (pandoc) -> PDF (weasyprint)
├── labs/                      #   lab assets (QEMU defconfig, run helper)
├── examples/                  #   worked code (the Chapter 26 Kconfig-feature example)
├── references/                #   source pointers
├── output/
│   └── coreboot-complete-technical-reference.pdf   # the built book (161 pages)
├── Makefile
└── README.md
```

## The book at a glance

Twelve parts, 44 chapters, a glossary, bibliography, and index:

- **I History & Fundamentals** · **II Architecture** (stages, CAR, devicetree) ·
  **III Features & Ecosystem** (CBFS, payloads, security) ·
- **IV Hardware selection** · **V Dev environment** (incl. integrity/provenance) ·
  **VI Configuration & building** · **VII Patching & porting** ·
- **VIII Flashing & recovery** (safety-critical) · **IX Advanced engineering** ·
  **X Industrial use cases & project comparison** · **XI Laboratories** · **XII Reference**.

Diagrams include **sequence diagrams** (boot flow, Cache-as-RAM, verified boot, measured
boot, the Gerrit workflow), flowcharts (stage pipeline, build data-flow, porting roadmap,
recovery), and Graphviz layouts (memory map, CBFS/FMAP, SPI-flash regions, programmer
wiring, the source tree).

## Table of contents

Most chapters end with a *Takeaways* section, not repeated here.

### Front matter

- **Disclaimer**
- **Foreword**
- **Executive summary**
- **How to use this book**
- **Provenance & verification**
- **Prerequisites & recommended laboratory equipment**
- **Learning objectives**
- **List of figures**
- **List of tables**
- **Abbreviations**

### Part I — History and Fundamentals

- **1. The History of PC Firmware**
  - 1.1 Early PC firmware and the IBM PC BIOS
  - 1.2 Legacy BIOS architecture and its limits
  - 1.3 EFI and UEFI
  - 1.4 LinuxBIOS: origins
  - 1.5 From LinuxBIOS to coreboot
  - 1.6 The current coreboot ecosystem
  - 1.7 Why this history matters to an engineer
- **2. Understanding Firmware Architecture**
  - 2.1 What firmware is — and what it is not
  - 2.2 The power-on and reset sequence
  - 2.3 From reset vector to operating system
  - 2.4 The x86 reset vector in detail
  - 2.5 ACPI and SMBIOS: the firmware/OS contract
- **3. Why coreboot?**
  - 3.1 The open-source firmware philosophy
  - 3.2 Minimal firmware and a small trusted computing base
  - 3.3 Fast boot
  - 3.4 Platform control and customization
  - 3.5 Reproducible builds and supply-chain transparency
  - 3.6 Security and maintainability
  - 3.7 Limitations and trade-offs
  - 3.8 Practical industrial use cases

### Part II — coreboot Architecture

- **4. Global Architecture**
  - 4.1 The staged execution model
  - 4.2 CBFS: the container that ties it together
  - 4.3 Hardware abstraction: SoC, CPU, chipset, mainboard
  - 4.4 The devicetree and chip operations
  - 4.5 Firmware tables and the OS handoff
  - 4.6 SMM and runtime remnants
  - 4.7 How the source tree maps to the architecture
- **5. Memory Architecture and Cache-as-RAM**
  - 5.1 The CPU reset state and the "no RAM" problem
  - 5.2 Cache-as-RAM (CAR)
  - 5.3 DRAM initialization and training
  - 5.4 Physical memory layout and the handoff to the OS
  - 5.5 MMIO, DMA, and reserved memory in brief
- **6. Hardware Initialization**
  - 6.1 CPU initialization and microcode
  - 6.2 Chipset / SoC and the silicon-init blobs
  - 6.3 Buses and storage: PCI/PCIe, SATA, NVMe, USB
  - 6.4 Networking, graphics, and audio
  - 6.5 GPIO, SPI, I²C, TPM, and the embedded controller
  - 6.6 Who initializes what — a summary
- **7. Device Tree and Mainboard Configuration**
  - 7.1 The devicetree language
  - 7.2 Chip operations and the device model
  - 7.3 Configuring a mainboard around the devicetree
  - 7.4 GPIO, IRQ routing, and resource declaration
  - 7.5 ACPI generation from the devicetree
- **8. Firmware Stages and Execution Flow**
  - 8.1 Why stages are separate programs
  - 8.2 Stage compilation and stage-specific code
  - 8.3 Linker scripts, entry points, and relocation
  - 8.4 Stack initialization and global data
  - 8.5 Console initialization, logging, and debugging
  - 8.6 A complete execution-flow summary

### Part III — Features and Ecosystem

- **9. Complete Feature Catalog**
  - 9.1 Boot and image features
  - 9.2 Silicon and platform init
  - 9.3 Firmware services and tables
  - 9.4 Security features (previewed here, detailed in Chapter 12)
  - 9.5 Development and quality features
  - 9.6 How to read the catalog against a real board
- **10. CBFS: The coreboot Filesystem**
  - 10.1 Why a filesystem in the ROM?
  - 10.2 Image layout: FMAP and CBFS
  - 10.3 File types and metadata
  - 10.4 Payload storage and compression
  - 10.5 cbfstool: inspecting and modifying an image
  - 10.6 Building CBFS during the normal build
  - 10.7 Limitations
- **11. Payloads**
  - 11.1 The payload model
  - 11.2 The supported payloads
  - 11.3 Choosing a payload
  - 11.4 Building and integrating a payload
  - 11.5 coreboot vs. LinuxBoot vs. UEFI — a clarification
- **12. Firmware Security**
  - 12.1 Root of trust: where trust begins
  - 12.2 Verified Boot (vboot)
  - 12.3 Measured Boot and the TPM
  - 12.4 Firmware signing and anti-rollback
  - 12.5 Write protection and SPI flash lockdown
  - 12.6 SMM security and DMA attacks
  - 12.7 Intel Boot Guard and AMD Platform Secure Boot
  - 12.8 Supply-chain security, persistence, and recovery
  - 12.9 The limits of open-firmware security

### Part IV — Supported Hardware and Platform Selection

- **13. Hardware Compatibility**
  - 13.1 Architecture support is not board support
  - 13.2 The support-level taxonomy
  - 13.3 What "supported" does and does not include
  - 13.4 Classes of hardware people actually run coreboot on
  - 13.5 Platforms that require proprietary binaries
- **14. Official Hardware Compatibility Database**
  - 14.1 The authoritative sources
  - 14.2 How to navigate the status database
  - 14.3 Building a verified compatibility table
  - 14.4 A worked verification (illustrative method)
- **15. Choosing Hardware for a coreboot Project**
  - 15.1 The hardware-selection checklist
  - 15.2 A simple compatibility scoring method
  - 15.3 Recommended platforms by goal
  - 15.4 Platforms unsuitable for beginners
  - 15.5 How to decide before buying

### Part V — Development Environment

- **16. Preparing a GNU/Linux Development Environment**
  - 16.1 Host packages by distribution
  - 16.2 Building the coreboot cross-toolchain
  - 16.3 Verifying the environment
  - 16.4 Disk, memory, and network
- **17. Retrieving the Source Code**
  - 17.1 The official repository
  - 17.2 Branches, tags, and releases
  - 17.3 Submodules and external dependencies
  - 17.4 What you now have
- **18. Source Code Integrity and Verification**
  - 18.1 Four words that are not synonyms
  - 18.2 What the transport does and does not give you
  - 18.3 Git object integrity
  - 18.4 Authenticity: signed tags and commits, GPG
  - 18.5 Dependency and submodule integrity
  - 18.6 Provenance and reproducibility in practice
- **19. Understanding the Repository Structure**
  - 19.1 Top level
  - 19.2 Inside `src/` — where firmware behavior lives
  - 19.3 "I want to change X — where do I look?"
  - 19.4 Inside `util/` — the host tools you will use
  - 19.5 Where engineers spend their time

### Part VI — Configuration and Compilation

- **20. Configuring coreboot**
  - 20.1 The Kconfig model
  - 20.2 Configuring interactively
  - 20.3 Configuring non-interactively
  - 20.4 Important Kconfig symbols
  - 20.5 Configuration dependencies and gotchas
- **21. Building coreboot**
  - 21.1 The build in one page
  - 21.2 What the build actually does
  - 21.3 Build output and artifacts
  - 21.4 Build verification
  - 21.5 Useful build targets
  - 21.6 Building for a real board
- **22. Cross-Compilation**
  - 22.1 Native vs. cross, and why coreboot pins its toolchain
  - 22.2 Building target toolchains
  - 22.3 Reproducible, isolated builds with containers
  - 22.4 CI/CD integration
- **23. Build Debugging and Troubleshooting**
  - 23.1 A build-failure decision tree
  - 23.2 The common failures in detail
  - 23.3 Getting more signal

### Part VII — Patching and Adding Features

- **24. Understanding the coreboot Development Workflow**
  - 24.1 Gerrit, Change-Ids, and the review model
  - 24.2 Coding style, commit messages, and testing
  - 24.3 Continuous integration and maintainer review
- **25. Patching Existing Functionality**
  - 25.1 Find the right file first
  - 25.2 Make, build, and test the change
  - 25.3 Creating and applying patches
  - 25.4 Reverting and resolving conflicts
  - 25.5 Reviewing for regressions
- **26. Adding a New Feature**
  - 26.1 A feature-development methodology
  - 26.2 A minimal worked example: a Kconfig-gated option
  - 26.3 Making it configurable via the devicetree
  - 26.4 Testing and upstreaming
- **27. Porting coreboot to New Hardware**
  - 27.1 Phase 0 — Identification and feasibility
  - 27.2 Phase 1 — Scaffold the board
  - 27.3 Phase 2 — Bring up the console (first light)
  - 27.4 Phase 3 — GPIOs and early init
  - 27.5 Phase 4 — Memory initialization (the crux)
  - 27.6 Phase 5 — Devices, ACPI, and resources
  - 27.7 Phase 6 — Graphics, payload, and a booting OS
  - 27.8 Phase 7 — Validation, upstreaming, maintenance
  - 27.9 The role of vendor silicon code
  - 27.10 Where ports get stuck (and how to de-risk)

### Part VIII — Firmware Flashing and Deployment

- **28. Understanding SPI Flash**
  - 28.1 SPI NOR flash basics
  - 28.2 JEDEC identification
  - 28.3 Flash regions on x86: the descriptor model
  - 28.4 coreboot's own layout inside the BIOS region: FMAP
  - 28.5 Write protection
  - 28.6 Why the layout matters so much
- **29. Flashing Tools**
  - 29.1 flashrom: the universal flasher
  - 29.2 Internal (software) flashing
  - 29.3 External SPI programmers
  - 29.4 Clips, voltage, and attachment
  - 29.5 Supporting tools
- **30. Preparing a Firmware Flash**
  - 30.1 Why a wrong image permanently disables a board
  - 30.2 The mandatory pre-flash checklist
  - 30.3 Choosing full-chip vs. region-only (Intel)
- **31. Flashing coreboot**
  - 31.1 A. Internal flashing (software, no disassembly)
  - 31.2 B. External SPI programming (recoverable)
  - 31.3 C. Programmer-based recovery
  - 31.4 D. Platform-specific procedures
  - 31.5 Verifying the write and first boot
- **32. Firmware Recovery**
  - 32.1 Diagnose before you act
  - 32.2 The recovery procedure (external programmer)
  - 32.3 Specific failure modes
  - 32.4 Vboot's built-in recovery
  - 32.5 Recovery planning and lab safety
- **33. Production Deployment and Maintenance**
  - 33.1 Hardware qualification
  - 33.2 Firmware version management and inventory
  - 33.3 Update and rollback strategy
  - 33.4 Fleet deployment and automation
  - 33.5 Monitoring, change management, and lifecycle
  - 33.6 Remote deployment constraints

### Part IX — Advanced Engineering

- **34. Debugging coreboot**
  - 34.1 The debugging ladder: from no signal to full logs
  - 34.2 Timestamp analysis (boot profiling)
  - 34.3 Early-boot diagnostics and common early hangs
  - 34.4 QEMU and virtual debugging
  - 34.5 Hardware debugging instruments
  - 34.6 A debugging workflow
- **35. ACPI and Operating System Integration**
- **36. coreboot and Virtualization**
- **37. Performance Engineering**
- **38. Firmware Security Auditing**

### Part X — Industrial Use Cases

- **39. coreboot in Enterprise Infrastructure**
- **40. coreboot and Network Engineering**
- **41. coreboot Compared with Other Firmware Projects**
  - 41.1 The projects and their scopes
  - 41.2 How they relate (not compete)
  - 41.3 Choosing among them
  - 41.4 Security-model comparison in brief

### Part XI — Practical Laboratories

- **Laboratory Program**
  - Lab 1 — Set up a coreboot development environment
  - Lab 2 — Clone and inspect the official repository
  - Lab 3 — Verify source integrity and provenance
  - Lab 4 — Explore supported motherboards
  - Lab 5 — Configure coreboot for a target
  - Lab 6 — Compile a complete firmware image
  - Lab 7 — Inspect CBFS contents
  - Lab 8 — Build and integrate SeaBIOS (swap the payload)
  - Labs 9–18 — Outlines

### Part XII — Reference Material

- **42. Command Reference**
  - 42.1 Build & configuration (`make` / Kconfig)
  - 42.2 git (contribution essentials)
  - 42.3 cbfstool (CBFS/FMAP)
  - 42.4 flashrom (reading/writing flash)
  - 42.5 ifdtool (Intel flash descriptor)
  - 42.6 cbmem (post-boot analysis, from Linux)
  - 42.7 Other utilities (in `util/`)
  - 42.8 QEMU (emulation)
- **43. Configuration Reference**
  - 43.1 Board, architecture, and payload
  - 43.2 Console, logging, and debug
  - 43.3 Memory, flash, and CBFS
  - 43.4 Security
  - 43.5 CPU/SoC/blobs
  - 43.6 Build system
- **44. Troubleshooting Handbook**
  - 44.1 Build-time
  - 44.2 Boot-time (on hardware/QEMU)
  - 44.3 OS-level (after boot)
  - 44.4 Flash-level
  - 44.5 Using this handbook

### Back matter

- **Glossary**
- **Bibliography and Technical References**
  - Official coreboot resources
  - Firmware and flashing tools
  - Security standards and guidance
  - Related firmware projects
  - Historical sources
  - How to use these
- **Index**

## Building the PDF

**Requirements:** `pandoc` and `weasyprint`. **Optional** (only to re-render figures from
source): `graphviz` (`dot`) and `@mermaid-js/mermaid-cli` (`mmdc`) with a Chromium/Chrome.
If `mmdc`/`dot` are absent, the build uses the committed SVGs in `diagrams/rendered/`.

```sh
make                 # -> output/coreboot-complete-technical-reference.pdf
make pdf             # same
make diagrams        # re-render the Graphviz diagrams only (needs dot)
make clean           # remove build/ (keeps rendered diagrams and the PDF)
make distclean       # clean + delete the committed PDF
```

Mermaid diagrams are re-rendered by `make` when `mmdc` is available and the `.mmd` file is newer
than its SVG. Hand-drawn SVG/PNG files placed in `diagrams/illustrations/` (none yet) are used as-is.

Environment overrides (see `scripts/build-book.sh`):

```sh
MMDC=/path/to/mmdc CHROME=/usr/bin/google-chrome make   # point at a mermaid-cli + browser
SKIP_DIAGRAMS=1 make                                     # use committed SVGs only
```

### Installing a Mermaid renderer (optional)

```sh
npm install -g @mermaid-js/mermaid-cli     # provides `mmdc`
# mmdc needs a browser; this build wires it to the system Chrome with --no-sandbox.
```

## Accuracy & provenance

See the book's front matter (*Provenance & verification*) and Chapter 18. In short: the
source tree is ground truth for structure; `coreboot.org/status` and the release notes are
ground truth for hardware; **when this book and current upstream disagree, upstream wins.**

## License & credits

The prose and diagrams in this repository describe coreboot; **coreboot itself** is
distributed by the coreboot project under **GPL-2.0-only**. This is an independent reference
and is not affiliated with or endorsed by the coreboot project or any hardware vendor.
Trademarks belong to their owners.
