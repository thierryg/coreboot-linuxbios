# Understanding the coreboot Development Workflow

coreboot development runs on **Gerrit**, not GitHub pull requests. This chapter covers the
upstream process so your patches land cleanly and your local work matches project
conventions.

## Gerrit, Change-Ids, and the review model

coreboot reviews changes at `https://review.coreboot.org`. The model differs from GitHub:

- You push a commit to a special ref (`refs/for/main`); Gerrit turns **each commit** into a
  reviewable **Change**.
- Each commit carries a **`Change-Id`** trailer (added by a commit-msg hook). Amending the
  commit and re-pushing updates the *same* Change with a new **patchset** — this is how you
  address review feedback.
- Reviewers vote **Code-Review** (−2…+2) and **Verified** (CI). A change merges when it has
  the required approvals and passes CI.

```sh
# one-time: install the commit-msg hook so Change-Ids are added
curl -Lo .git/hooks/commit-msg https://review.coreboot.org/tools/hooks/commit-msg
chmod +x .git/hooks/commit-msg
# push a change for review
git push origin HEAD:refs/for/main
```

`util/gitconfig` sets up the recommended hooks and remotes; running it after cloning is the
easy path.

## Coding style, commit messages, and testing

- **Coding style.** coreboot follows a Linux-kernel-derived style; `make lint` and the
  `util/lint` checks enforce much of it. Match surrounding code.
- **Commit messages.** Imperative subject prefixed by area (e.g. `soc/intel/meteorlake: Fix
  …`), a body explaining *why*, and trailers (`Signed-off-by`, `Change-Id`). The
  `Signed-off-by` asserts the Developer Certificate of Origin.
- **One logical change per commit.** Small, reviewable commits; a series of dependent
  commits forms a relation chain in Gerrit.
- **Test before pushing.** Build the affected board(s), run `make lint`, and run the unit
  tests (`tests/`, cmocka) where relevant.

![The Gerrit contribution loop: commit with a Change-Id, push to refs/for/main, address review by amending and re-pushing new patchsets, pass CI, then a maintainer merges.](figures/gerrit-workflow.svg)

## Continuous integration and maintainer review

On push, CI builds across boards/architectures and votes Verified. Maintainers (listed per
area) review for correctness, style, and architectural fit. Expect iteration — amend and
re-push rather than opening a new change. Once approved and verified, a maintainer submits
it.

## Takeaways

- coreboot uses **Gerrit**: each commit is a **Change** keyed by **`Change-Id`**; you refine
  it by **amending and re-pushing** patchsets, not by new commits.
- Follow the **kernel-style coding conventions and commit-message format**, keep commits
  **small and testable**, and run **`make lint` + unit tests** first.
- Changes merge after **Code-Review approval + CI Verified**; `util/gitconfig` wires up the
  hooks for you.
