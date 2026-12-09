# Source Code Integrity and Verification

For firmware, supply-chain trust is not a nicety — the code you are about to compile will
run with the highest privilege on the machine and establish its root of trust. This chapter
is deliberately precise about four words that are routinely confused, and about what each
verification step does and does not prove.

## Four words that are not synonyms

- **Integrity** — the bytes were not corrupted or altered since some reference point. A
  checksum or a Git object hash gives integrity *relative to a known-good reference*.
- **Authenticity** — the code genuinely comes from whom it claims (the coreboot project), not
  an impostor. This needs a **signature** verified against a **trusted key**.
- **Provenance** — the full history of where the code and its dependencies came from: which
  commits, which submodule revisions, which toolchain, which blobs.
- **Reproducibility** — an independent party can rebuild the *same source* with the *same
  toolchain* and get a **bitwise-identical binary**, proving the binary corresponds to the
  source.

These are independent. You can have integrity without authenticity (an intact copy of a
malicious fork), authenticity without reproducibility (a signed source that builds
differently every time), and so on. A serious deployment wants all four.

::: danger
**A successful `git clone` proves none of these.** It proves you received *a* repository over
*a* TLS connection. It does not prove the server was the real coreboot Gerrit, that the
history is the project's, or that no object was substituted. Never treat "the clone worked"
as verification.
:::

## What the transport does and does not give you

- **HTTPS/TLS** authenticates the *server endpoint* and protects the bytes *in transit*
  against a network attacker. It says nothing about whether the content is the real project's
  code, and it does not help if the endpoint itself is wrong or compromised.
- **Git transport** carries objects; the SSH variant authenticates the server host key. Again,
  transport security ≠ content authenticity.

## Git object integrity

Git names every object (blob, tree, commit) by a cryptographic hash of its content, and each
commit records its parents' hashes — a hash chain. This gives strong **integrity**: if you
know the correct commit hash for a reference point, you can verify the entire history up to
it is intact.

```sh
git fsck --full                 # verify the object database is internally consistent
git rev-parse HEAD              # the exact commit you have
git log -1 --format='%H %ci'    # pin it: hash + commit date
```

The catch: integrity is only as good as the **reference hash**. If you learned the "expected"
commit hash from the same place you cloned, an attacker who controlled that place controls
both. You need the reference **out-of-band** (a signed tag, a hash published through an
independent channel, a hash you recorded previously).

::: note
Git is transitioning object naming from SHA-1 to SHA-256. coreboot's history is still SHA-1-
named at the time of writing; SHA-1's collision weaknesses matter for adversarial-integrity
arguments, which is exactly why **signatures** (below), not raw commit hashes, are the real
authenticity anchor.
:::

## Authenticity: signed tags and commits, GPG

Authenticity requires a signature made with a key you independently trust:

```sh
git tag -v 26.09                # verify a signed tag's GPG signature
git log --show-signature -1     # show signature status of a commit
```

Operational reality and honesty:

- `git tag -v` only succeeds if **that tag is signed** *and* you have **imported and decided
  to trust the signer's key**. Not every tag or commit in every project is signed; verify
  the specific tag rather than assuming.
- The trust ultimately rests on obtaining the **maintainers' public keys through an
  independent channel** and on your judgment that those keys are the project's. GPG moves the
  problem to key distribution; it does not eliminate trust.
- If a given reference is **not** signed, say so and fall back to pinning a commit hash you
  obtained out-of-band, plus reproducible-build verification of the result.

## Dependency and submodule integrity

coreboot's trust surface extends through its **submodules** (`3rdparty/*`, including blobs and
vboot) and its **toolchain**. A clean main checkout with a compromised submodule pin, or a
tampered toolchain tarball, is not trustworthy.

- Submodules are pinned by **commit hash** in the superproject tree, so verifying the
  superproject commit (ideally via a signed tag) also pins the submodule revisions — provided
  you then fetch exactly those commits and `git fsck` them.
- The **toolchain** sources downloaded by `util/crossgcc` are checked against **known
  checksums** by the build scripts; do not bypass those checks.
- **Blobs** are binaries you usually cannot audit; their integrity (matching the pinned
  revision) is verifiable, their *trustworthiness* is a separate, vendor-level question
  (Chapter 12).

## Provenance and reproducibility in practice

To make a build defensible end-to-end:

1. **Pin everything.** Record the superproject tag/commit, the submodule commits
   (`git submodule status`), and the toolchain versions. This *is* your provenance record.
2. **Verify signatures where they exist**, out-of-band keys, and fall back to recorded hashes
   where they do not.
3. **Build reproducibly.** coreboot targets reproducible builds (pinned toolchain,
   `SOURCE_DATE_EPOCH`). Rebuild on a second machine/container and compare the resulting
   `coreboot.rom` byte-for-byte; a match proves the binary corresponds to the pinned source.
4. **Archive** the source, submodule pins, toolchain, and resulting image together, so the
   build can be reproduced and audited later.

## Takeaways

- **Integrity, authenticity, provenance, reproducibility** are four different properties;
  firmware deployments should establish all four, and a `git clone` establishes none.
- **TLS/transport** secures the pipe, **Git hashes** give integrity against an *out-of-band*
  reference, **signed tags/GPG** give authenticity *if* the reference is signed and the key is
  independently trusted, and **reproducible builds** tie the binary to the source.
- Trust extends to **submodules, blobs, and the toolchain** — pin and verify them too, and be
  explicit when something cannot be verified.
