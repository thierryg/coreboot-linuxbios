# Cross-Compilation

coreboot almost always builds on an x86-64 Linux host for a target that may be a different
architecture, and it insists on a **pinned, self-built toolchain** so that builds are
deterministic. This chapter covers that model.

## Native vs. cross, and why coreboot pins its toolchain

Two compilers are in play. Your **system** compiler builds the *host tools* (cbfstool,
sconfig, unit tests). coreboot's **own cross-toolchain** builds the *firmware*. coreboot
pins the cross-toolchain (at the reference revision: **GCC 15.2.0, Clang 22.1.8, IASL
20251212, NASM 3.02**) for three reasons: **reproducibility** (same compiler → same bytes),
**warning hygiene** (the tree is `-Werror`-clean on exactly these versions), and
**consistency** across the many target architectures.

## Building target toolchains

```sh
make help_toolchain                      # list available toolchain targets
make crossgcc-i386    CPUS=$(nproc)      # x86 / x86-64
make crossgcc-aarch64 CPUS=$(nproc)      # ARM64
make crossgcc-arm     CPUS=$(nproc)      # ARM
make crossgcc-riscv   CPUS=$(nproc)      # RISC-V
make crossgcc-ppc64   CPUS=$(nproc)      # POWER
make crossgcc         CPUS=$(nproc)      # all of the above (long)
```

They install under `util/crossgcc/xgcc/`. Build only what you target. The build uses this
toolchain automatically; you do not point at it manually.

## Reproducible, isolated builds with containers

For CI and for reproducibility guarantees, build inside coreboot's **Docker** images
(`util/docker`), which carry the prebuilt pinned toolchain:

```sh
make -C util/docker coreboot-sdk         # pull/build the SDK image
# build the tree inside the container (see util/docker/README)
make what-jenkins-does                   # build the way upstream CI builds
```

Containerized builds give **build isolation** (no dependence on host package drift) and are
the practical route to **bitwise-reproducible** images you can compare across machines
(Chapter 18).

## CI/CD integration

coreboot itself is tested by continuous integration (the `what-jenkins-does`/`abuild`
machinery, `util/abuild`). For your own pipeline:

- Pin the coreboot commit/tag and submodule revisions.
- Build in the SDK container for a fixed toolchain.
- Drive configuration non-interactively (`make defconfig KBUILD_DEFCONFIG=…; make
  olddefconfig`).
- Archive `coreboot.rom`, the `defconfig`, and the provenance record (Chapter 18).
- Optionally re-build on a second runner and byte-compare to enforce reproducibility.

## Takeaways

- The **host compiler builds host tools**; coreboot's **pinned cross-toolchain builds the
  firmware** — build only the target architectures you need (`make crossgcc-*`).
- Use the **Docker SDK** and **`what-jenkins-does`** for isolated, reproducible builds.
- A good **CI pipeline** pins sources + toolchain, configures non-interactively, archives
  provenance, and can byte-compare to prove reproducibility.
