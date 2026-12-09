# Patching Existing Functionality

The most common real task is a *small, surgical change* to existing code: tweak a GPIO, fix
an ACPI method, adjust a default. This chapter is the mechanics of doing that cleanly with
git, independent of whether you upstream it.

## Find the right file first

Use the intent → location map (Chapter 19) and search the tree:

```sh
git grep -n "the_symbol_or_string"        # fast content search
git log --oneline -- src/mainboard/<board>/   # recent history of an area
git blame src/soc/<soc>/<file>.c          # who/why a line is as it is
```

Understand the surrounding code and its stage/environment (Chapter 8) before editing — a
change that is fine in ramstage may be illegal in romstage (CAR constraints).

## Make, build, and test the change

Edit, then rebuild just enough to validate:

```sh
make -j"$(nproc)"                          # rebuild
cbfstool build/coreboot.rom print          # sanity-check the image
# boot in QEMU (emulation) or flash a test board (Part VIII)
```

## Creating and applying patches

```sh
git diff                                    # unstaged changes
git commit -s                               # commit with Signed-off-by
git format-patch -1                         # export the last commit as a .patch
git format-patch origin/main               # export a whole series vs upstream
```

Apply patches elsewhere:

```sh
git am < 0001-something.patch               # apply a mailbox patch, preserving author/msg
git apply some.diff                         # apply a raw diff (no commit)
patch -p1 < some.diff                        # last resort, non-git
```

When to use which: **`git am`** for patches made with `format-patch` (keeps authorship and
message — the right tool for a series); **`git apply`/`patch`** for a bare diff you will
commit yourself.

## Reverting and resolving conflicts

```sh
git revert <commit>                         # make a new commit that undoes one
git checkout -- <file>                       # discard local edits to a file
git rebase origin/main                       # re-base your work on current upstream
#   on conflict: edit markers, git add <file>, git rebase --continue
```

Rebasing (not merging) keeps your change a clean single commit on top of upstream — which is
what Gerrit expects (Chapter 24).

## Reviewing for regressions

A small change can have outsized firmware effects. Before trusting it:

- **Rebuild the affected board(s)** and confirm size still fits.
- **Boot and watch the console** for new errors (`cbmem -c` after boot on hardware).
- **Check related features** the change could touch (e.g. a GPIO edit can break the EC, I²C,
  or power sequencing).
- **Run `make lint`** and unit tests.

## Takeaways

- **Locate** with `git grep`/`log`/`blame`, understand the **stage/environment**, then make a
  **minimal** change.
- Use **`format-patch` + `git am`** for patch series and **`git apply`/`patch`** for bare
  diffs; **rebase** to keep a clean single commit.
- **Test for regressions** by rebuilding, booting, watching the console, and linting — small
  firmware edits can break power/EC/IRQ behavior far from the edit.
