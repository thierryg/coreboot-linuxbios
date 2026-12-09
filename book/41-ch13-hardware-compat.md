# Hardware Compatibility

coreboot's most common beginner mistake is assuming it is a drop-in BIOS replacement
for "a PC." It is not. coreboot runs only on hardware it has been **ported** to, and the
quality of that support varies enormously. This chapter establishes the vocabulary of
support levels and the architecture-vs-board distinction that governs every hardware
decision in the book.

## Architecture support is not board support

coreboot's `src/arch` tree supports five instruction-set architectures — **x86 (and
x86-64), ARM, ARM64, RISC-V, and POWER (ppc64)** — and its `src/soc` tree supports many
SoC families from Intel, AMD, Qualcomm, MediaTek, Rockchip, Ampere, and others. **None
of that means your specific mainboard works.** Support is ultimately *per mainboard*,
because a port needs that board's devicetree, GPIO map, memory parameters, Super I/O/EC
glue, and ACPI. The tree at the verified revision contains **66 mainboard vendor
directories** (`src/mainboard/*`), and `google` alone holds dozens of Chromebook
baseboards — the breadth is real, but it is a list of *specific boards*, not of
chipsets.

::: danger
Never reason "my laptop has an Intel Meteor Lake SoC, and coreboot supports Meteor Lake,
therefore coreboot supports my laptop." SoC support is necessary but **not sufficient**.
Only a mainboard directory for *your exact board and revision* means it is supported.
:::

## The support-level taxonomy

A board's presence in the tree is only the first bit of information. What matters
operationally is its *support level*. The practical categories:

| Level | Meaning | What to expect |
|---|---|---|
| **Fully supported & maintained** | In upstream, actively maintained, reported working, in recent releases | The safe choice; features and fixes keep coming |
| **Supported** | In upstream and works, but less active | Usually fine; verify against recent release notes |
| **Partially supported** | Boots, but with known gaps (e.g. no S3, no native graphics, requires a blob) | Read the board's notes carefully |
| **Untested / needs testing** | Code exists but no recent confirmation on hardware | Treat as a project, not a product |
| **Requires proprietary blobs** | Needs FSP/AGESA/ME/microcode to function | Normal for modern x86; note what is closed |
| **Deprecated / removed** | Dropped from the tree (old, unmaintained, or broken) | Do **not** start here; you would be reviving dead code |

coreboot periodically **removes** boards and chipsets that are unmaintained or block tree-
wide changes; release notes list removals. A board that worked three years ago may be
gone today — which is why *current upstream* status is the only status that counts.

## What "supported" does and does not include

Even on a fully supported board, scope varies. Ask specifically about:

- **Memory init** — native open code, or a blob (FSP-M/AGESA)?
- **Graphics** — `libgfxinit`/GOP native init, option ROM, or OS-only?
- **Suspend/resume (S3)** — supported? (A common gap.)
- **Required blobs** — ME/PSP state, microcode, FSP, EC firmware, VBT.
- **Flashing method** — internal (software) flashable, or external programmer required?
- **Payloads** — which are known-good on this board?

These are exactly the columns of the compatibility table in Chapter 14, and the checklist
in Chapter 15.

## Classes of hardware people actually run coreboot on

Without over-claiming specific statuses (that is the status database's job, Chapter 14),
the broad landscape of coreboot-capable hardware:

- **Chromebooks** — the best-supported class by far (coreboot + depthcharge + vboot).
  Older models are popular hacking targets; newer ones often need WP defeat to reflash.
- **Older business laptops** — certain Lenovo ThinkPads (e.g. the X200/T400/X220 era) are
  classic coreboot/Libreboot targets with mature support; newer models vary.
- **Open-firmware laptops** — Purism, System76, Star Labs, NovaCustom, and the Framework
  laptops ship or support coreboot from the factory (the `framework`, `system76`,
  `starlabs`, `purism`, `novacustom` vendor directories are in-tree).
- **Network/industrial boards** — PC Engines (`pcengines/apu2`), Protectli, and similar
  small x86 appliances.
- **Desktops/workstations** — selected AMD and Intel boards, plus server boards (OCP,
  Supermicro, GIGABYTE, AMD reference) for the data-center use case.
- **Development boards** — ARM/RISC-V dev boards and the QEMU emulation targets for
  learning without hardware.

## Platforms that require proprietary binaries

On essentially all **modern x86**, a working image needs closed components: **FSP**
(Intel) or **AGESA/openSIL** (AMD) for silicon/memory init, **microcode**, often a **VBT**
for graphics, and the **ME/PSP** firmware that runs regardless. This is normal and
expected; it is not a defect. What *varies* is how much is closed — which is why the
blob-sensitive reader gravitates to the specific older platforms where memory and chipset
init are native and the ME can be largely neutralized (the Libreboot niche, Chapter 41).

## Takeaways

- coreboot support is **per-mainboard**, not per-architecture or per-chipset; the tree's
  breadth is a list of **specific boards**.
- Use the **support-level taxonomy** (fully/partially/untested/deprecated/needs-blobs) and
  always check **current** status — boards get **removed**.
- Expect **proprietary blobs on modern x86**; how blob-free you can be is a *platform-
  selection* decision, addressed next.
