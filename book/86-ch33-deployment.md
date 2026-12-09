# Production Deployment and Maintenance

Flashing one board is a task; running coreboot across a fleet is an operations discipline.
This chapter covers deploying and maintaining coreboot at scale.

## Hardware qualification

Before a board enters production, qualify it: confirm current upstream support, pin the
coreboot commit/tag and all submodule/blob revisions, build reproducibly, and validate
thoroughly (cold/warm boot, reboot loops, suspend/resume, every device, thermal/stress,
recovery drill). Qualification output is a **known-good image + provenance record** for a
specific hardware revision — treat a new PCB revision as a new qualification.

## Firmware version management and inventory

- **Version your images** like software: source tag, submodule pins, toolchain, build
  container, and a human-readable firmware version string surfaced via SMBIOS
  (`dmidecode`/`/sys/class/dmi`).
- **Inventory** what is deployed where. `cbmem`, `dmidecode`, and (on vboot systems)
  `crossystem`/`futility` let you read the running firmware's identity from Linux for a fleet
  database.
- **Sign** production RW images (vboot) and store keys in an HSM; publish hashes of RO images.

## Update and rollback strategy

- **Prefer RW A/B updates** (vboot) so a bad update falls back automatically — the safest
  fleet-update primitive (Chapter 12).
- **Anti-rollback** via the TPM counter prevents downgrading to a vulnerable signed image.
- **Keep the RO region write-protected** in the field; updates touch RW only. RO changes
  require a controlled, usually external, re-flash.
- **Stage rollouts** (canary → ring → fleet) and keep the previous known-good image for fast
  rollback.

## Fleet deployment and automation

- **Build pipeline:** pinned sources + Docker SDK + non-interactive config + archived
  artifacts (Chapters 18, 22).
- **Distribution:** push signed RW images through your existing fleet tooling. Internal
  `flashrom` (where the layout permits RW writes) is the usual on-device mechanism; some
  fleets integrate firmware update into the OS update system.
- **Infrastructure as code:** manage configs/defconfigs and the update process with
  **Ansible** or equivalent; drive on-device flashing and verification as idempotent tasks.
  Treat firmware like any other provisioned artifact — versioned, tested, auditable.

## Monitoring, change management, and lifecycle

- **Monitor** deployed firmware versions and boot health (timestamps/`cbmem` for boot time;
  measured-boot/attestation for integrity, Chapter 12).
- **Change management:** every firmware change goes through the same review/qualification/
  staged-rollout gate as other production changes; record it.
- **Lifecycle:** track upstream — security fixes and new support land continuously, and boards
  get removed. Plan periodic re-qualification against current upstream rather than freezing
  forever on an aging tag (a frozen fleet misses security fixes; a reckless-tracking fleet
  ships regressions — pick a cadence between).

## Remote deployment constraints

For appliances in the field (Chapter 40): internal RW updates with vboot fallback make remote
updates *safe-ish*, but a corrupt RO or a failed internal write may need physical access.
Design for this: hardware watchdogs, redundant boot slots, and — where uptime is critical —
remote management that can power-cycle and, ideally, re-flash out-of-band.

## Takeaways

- Treat firmware as **versioned, signed, inventoried software**: pin everything, build
  reproducibly, and record provenance per hardware revision.
- Use **vboot RW A/B + anti-rollback + protected RO** as the fleet-update backbone, with
  **staged rollouts** and a kept **rollback** image.
- **Automate** with Ansible-style IaC, **monitor** versions and boot health, and **re-qualify**
  against upstream on a deliberate cadence — frozen and bleeding-edge are both operational
  risks.
