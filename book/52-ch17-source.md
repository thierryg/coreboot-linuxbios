# Retrieving the Source Code

This short chapter covers getting the coreboot source correctly — the official remotes,
branches and release tags, and the all-important submodules — so that the integrity work in
Chapter 18 has something trustworthy to operate on.

## The official repository

coreboot develops on a **Gerrit** server; the canonical clone URL is:

```sh
git clone https://review.coreboot.org/coreboot
cd coreboot
```

`https://github.com/coreboot/coreboot` is an official **mirror** (convenient, read-only for
most workflows). For contributing you will push to Gerrit (Chapter 24), but for building,
either source works. Prefer `https://` from `review.coreboot.org` as the primary.

## Branches, tags, and releases

- **`main`** is the active development branch — current, fast-moving, occasionally rough.
- **Release tags** are dated **`YY.MM`** (quarterly): e.g. `24.02`, `25.09`, **`26.09`**
  (latest at the verified revision), with `26.12` planned for mid-December 2026. Some
  releases also have point tags (e.g. `24.02.01`).
- **Release branches** (`<ver>_branch`, e.g. `24.02_branch`) carry stabilization fixes.

Choose deliberately:

```sh
git tag | grep -E '^2[0-9]\.[0-9]{2}$' | sort -V | tail      # list recent releases
git checkout 26.09                                           # build a known release
# or stay on main for the newest hardware/features:
git checkout main
```

::: note
For **learning and new hardware**, `main` is usually right (newest SoCs land there first).
For a **reproducible deployment**, pin to a **release tag** and record the exact tag/commit
you built from.
:::

## Submodules and external dependencies

A plain clone is **not** the whole build. coreboot pulls a lot through **git submodules**
under `3rdparty/` — verified to include: `blobs`, `fsp`, `amd_blobs`, `intel-microcode`,
`vboot`, `arm-trusted-firmware`, `opensbi`, `libgfxinit`, `libhwbase`, `cmocka`, `qc_blobs`,
`stm`, and more. The build initializes the ones it needs automatically, but you can do it
explicitly:

```sh
git submodule update --init --checkout         # fetch submodules
# the build also runs this for required submodules as needed
```

Two caveats:

- **Blob submodules** (`blobs`, `fsp`, `amd_blobs`, `qc_blobs`) contain the vendor binaries
  your modern-x86 board needs; without them such boards will not build. Some have their own
  licenses you must accept.
- **Payloads** (`payloads/external/*`) are fetched separately at build time when you select
  them (Chapter 11), each at its own pinned revision.

## What you now have

After cloning and initializing submodules you hold: the full `src/` tree, the `util/` host
tools, `payloads/`, `Documentation/`, and the pinned `3rdparty/` dependencies. That is the
complete, buildable source — but "I cloned it successfully" says nothing about whether it is
*authentic*. That is Chapter 18's job.

## Takeaways

- Clone from **`https://review.coreboot.org/coreboot`** (GitHub is an official mirror);
  pick **`main`** for newest support or a **`YY.MM` release tag** for reproducibility.
- The build needs **submodules** under `3rdparty/` — including the **blob** submodules for
  modern x86 — and fetches **payloads** on demand.
- A successful clone gives you the code, **not** proof of its authenticity — proceed to
  Chapter 18.
