# Adding a New Feature

Beyond tweaks, you sometimes add genuinely new behavior — a driver, a config-gated option, a
new table. This chapter is a methodology plus a minimal worked example.

## A feature-development methodology

1. **Requirements.** State exactly what the feature must do and on which boards/SoCs.
2. **Architectural fit.** Which stage does it run in? Does it belong in `drivers/`, a `soc/`,
   `security/`, or a `mainboard/`? Is it generic or board-specific?
3. **Hardware dependencies.** What buses/registers/blobs does it touch?
4. **Kconfig integration.** Add a symbol so the feature is opt-in and discoverable.
5. **Devicetree integration.** If it configures a device, expose it via `register` fields.
6. **Implementation.** Write the C, respecting the stage's environment (Chapter 8).
7. **Build integration.** Add files to the right `Makefile.mk` stage lists.
8. **Testing.** Build, boot, and (where possible) add a unit test under `tests/`.
9. **Documentation + upstream.** Document it and push to Gerrit (Chapter 24).

## A minimal worked example: a Kconfig-gated option

Add an option that prints a marker in ramstage (illustrative — real features touch real
hardware, but the *integration* pattern is the same).

**Kconfig** (in the relevant `Kconfig`):

```text
config MYFEATURE_HELLO
    bool "Print a hello marker in ramstage"
    default n
    help
      When enabled, log a marker during ramstage for demonstration.
```

**Code** (a ramstage source file):

```c
#include <console/console.h>

void myfeature_hello(void)
{
    if (CONFIG(MYFEATURE_HELLO))
        printk(BIOS_INFO, "MYFEATURE: hello from ramstage\n");
}
```

**Build integration** (`Makefile.mk`), compiling the file only into ramstage:

```make
ramstage-$(CONFIG_MYFEATURE_HELLO) += myfeature.c
```

Note the idioms: **`CONFIG(SYMBOL)`** to test a bool at compile/run time, **`printk` with a
log level**, and the **`ramstage-$(CONFIG_…)` += file** pattern that scopes code to a stage
*and* to the option. This same shape — Kconfig symbol, stage-scoped file, `CONFIG()`-gated
code, devicetree `register` for configuration — is how real drivers are added.

## Making it configurable via the devicetree

If the feature needs per-board parameters, add fields to the chip's config `struct` and set
them from `devicetree.cb`:

```text
# in devicetree.cb
chip soc/<vendor>/<soc>
    register "myfeature_level" = "2"
end
```

Ramstage reads `config->myfeature_level` while walking the tree (Chapter 7).

## Testing and upstreaming

- **Build** the boards that `select`/enable it; confirm size and a clean boot.
- **Unit-test** pure logic under `tests/` with cmocka where feasible.
- **Document** the symbol and behavior.
- **Upstream** via Gerrit so the feature is maintained with the tree rather than carried as a
  private patch forever.

## Takeaways

- Add features with the standard integration quartet: a **Kconfig symbol**, **stage-scoped
  files** (`ramstage-$(CONFIG_…) +=`), **`CONFIG()`-gated code**, and **devicetree
  `register`** parameters.
- Respect the **stage environment** and keep the feature **opt-in**.
- **Build, boot, unit-test, document, upstream** — carrying features out-of-tree is a
  maintenance tax you pay forever.
