# Preparing a GNU/Linux Development Environment

coreboot builds on a modern GNU/Linux host with a C/Ada toolchain and a handful of
libraries, and then builds its *own* pinned cross-compilers for the target. This chapter
sets up that environment, verified against coreboot's own tutorial
(`Documentation/tutorial/part1.md`).

## Host packages by distribution

coreboot's host tools and unit tests build with your **system** compiler; the firmware
itself builds with coreboot's **cross-toolchain** (next section). First install the host
prerequisites. These commands are from upstream's current tutorial:

**Debian / Ubuntu:**

```sh
sudo apt-get install -y bison build-essential curl flex git gnat \
    libncurses-dev libssl-dev zlib1g-dev pkgconf python-is-python3
```

**Arch:**

```sh
sudo pacman -S base-devel curl git gcc-ada ncurses zlib
```

**Fedora / RHEL:**

```sh
sudo dnf install git make gcc-gnat flex bison xz bzip2 gcc g++ \
    ncurses-devel wget zlib-devel patch
```

Note **`gnat` / `gcc-ada`**: coreboot uses **Ada** for `libgfxinit` and some tooling, so
an Ada-capable GCC is a real requirement, not optional. `iasl` (the ACPI compiler) is
provided by coreboot's own toolchain build, so you do not strictly need the distro's.

::: note
coreboot aims to build with the compilers shipped by the **oldest supported LTS** releases
of these distros, so a current Debian/Ubuntu/Fedora/Arch host is comfortably supported.
Very old or very exotic hosts may need extra packages.
:::

## Building the coreboot cross-toolchain

For reproducible, warning-clean firmware, coreboot builds its **own** GCC/binutils (and
IASL, NASM) pinned to known versions — at the verified revision: **GCC 15.2.0, Clang
22.1.8, IASL 20251212, NASM 3.02**. This is the single most important step for a
trustworthy build.

```sh
make help_toolchain                       # list toolchain targets
make crossgcc-i386    CPUS=$(nproc)       # x86 target toolchain
make crossgcc-aarch64 CPUS=$(nproc)       # ARM64 target toolchain
make crossgcc-riscv   CPUS=$(nproc)       # RISC-V target toolchain
```

Build only the architecture(s) you target. The toolchain build is long (it compiles GCC
from source) but happens once; it lands under `util/crossgcc/xgcc/`. `make crossgcc`
builds all of them.

::: tip
Short on time or wanting a clean, reproducible environment? coreboot ships **Docker
images** (`util/docker`) with the toolchain prebuilt. `make what-jenkins-does` / the
container targets let you build exactly as upstream CI does — handy for reproducibility and
for CI pipelines (Chapter 22).
:::

## Verifying the environment

A quick sanity pass before you rely on the setup:

```sh
git --version && make --version | head -1
gnatmake --version | head -1            # Ada present
ls util/crossgcc/xgcc/bin/ 2>/dev/null  # toolchain built?
make help_toolchain                     # coreboot sees the toolchain
```

Then prove the whole chain with a QEMU build (Chapter 21 / Lab 6): if
`emulation/qemu-i440fx` builds and boots under `qemu-system-x86_64`, your environment is
good.

## Disk, memory, and network

- **Disk:** a full tree with built toolchain and several board builds wants ~20–30 GB.
- **Memory:** 8 GB is comfortable; the toolchain build parallelizes to `nproc`.
- **Network:** required for the **first** build — cloning, fetching toolchain sources, and
  initializing submodules (FSP, blobs, vboot, etc.). After that, builds can be offline if
  the submodules and toolchain are already present.

## Takeaways

- Install the **host prerequisites** (including an **Ada** compiler) with your distro's
  package manager, per upstream's tutorial.
- Build coreboot's **pinned cross-toolchain** (`make crossgcc-*`) — this is what makes
  builds reproducible and warning-clean — or use the **Docker** images.
- **Verify** with a QEMU build before investing in hardware.
