# Firmware Recovery

Sooner or later a flash will fail: a wrong image, an interrupted write, a bad build. This
chapter is how you get the board back. The core message is simple — **recovery is writing a
known-good image with an external programmer** — and almost all of it depends on preparation
you did in Chapter 30.

## Diagnose before you act

Symptoms and what they suggest:

| Symptom | Likely cause |
|---|---|
| **No power / no fans** | Possibly not firmware (check PSU, power plan); or EC/PSP state |
| **Fans spin, black screen, no POST** | Bad firmware image; wrong board; corrupt write |
| **Serial console silent from the start** | Bootblock corrupt or wrong; bad early init |
| **Serial starts then stops at a stage** | Later-stage/DRAM/devicetree problem (not a brick — debuggable) |
| **Boots to payload but no OS** | Payload/boot-policy issue, not a flash failure |
| **Internal flashrom now fails/locked** | Firmware that unlocked the SPI is gone — use external |

If the **serial console produces output and stops at a stage**, you are not bricked — that is
a *debugging* problem (Chapter 34), not a recovery one. True recovery is for *no useful
output at all*.

## The recovery procedure (external programmer)

```sh
# 1. Power the board per its plan; seat the SOIC clip; verify 3.3 V.
# 2. Confirm the programmer sees the chip:
sudo flashrom -p ch341a_spi
# 3. (Optional) read the current (bad) contents for forensics:
sudo flashrom -p ch341a_spi -r bad.rom
# 4. Write the known-good backup (or a corrected image) and verify:
sudo flashrom -p ch341a_spi -w backup1.rom
sudo flashrom -p ch341a_spi -v backup1.rom
```

That is the whole recovery for the common case. It works precisely because you made and
verified `backup1.rom` *before* flashing.

![Firmware recovery as a flow: observe symptoms; if serial output reaches a stage, debug instead; otherwise attach the external programmer, verify the chip is seen, write the known-good backup, verify, and re-test.](figures/flash-recovery.svg)

## Specific failure modes

- **Interrupted write.** The chip is half-programmed. Re-write the full known-good image
  externally and verify. Ensure stable power this time.
- **Wrong image flashed.** Write the backup back (external). If you only clobbered the BIOS
  region, a region-only restore may suffice; if you clobbered ME/descriptor, you need a full
  image containing correct ME/descriptor.
- **Bootblock corruption.** External full-chip rewrite; the bootblock is in the RO region, so
  a correct RO image restores first light.
- **Incorrect SPI layout / regions.** Re-derive from a good image (`ifdtool`), write with the
  correct `--layout/-i`, verify.
- **WP got in the way.** Writes silently failed — disable WP, rewrite, verify.

## Vboot's built-in recovery

On boards using verified boot (Chapter 12), a *bad RW update* is not a brick: the **RO
region** detects the failure and falls back to the **other RW slot** or to **recovery**. This
is firmware recovery *by design* and the reason the A/B + RO layout exists. It only covers RW
failures — a corrupt **RO** region still needs an external programmer.

## Recovery planning and lab safety

- **Plan before you flash.** Backup verified, clip tested, image for re-flash staged, steps
  written down (Chapter 30). Recovery you improvise at 2 a.m. goes badly.
- **Keep the backup in two places**, off the device.
- **Lab safety:** correct 3.3 V, ESD strap, no shorting the clip, stable bench power, and —
  for anything destructive — practice on a **disposable board or in QEMU** first.
- **Know the unrecoverable cases.** Some fused vendor states (certain ME configurations,
  Boot Guard/PSB) cannot be undone by reflashing; know your platform's limits before you rely
  on "I can always recover."

## Takeaways

- **Recovery = external programmer + known-good image**; it is routine *if* you prepared a
  verified backup and tested clip (Chapter 30).
- **Diagnose first**: serial output reaching a stage means *debug* (Chapter 34), not recover.
- **Vboot gives free RW recovery**, but a corrupt **RO** region, interrupts, or fused vendor
  states still require external reflashing — and some fused states are genuinely
  unrecoverable.
