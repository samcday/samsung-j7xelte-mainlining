# Samsung Galaxy J7 2016 / j7xelte Bring-Up Notes

Device: Samsung Galaxy J7 2016 SM-J710FN, Android codename `j7xelte`.

## Workspace

Mainline kernel work happens in `linux/` on branch `samsung-j7xelte`.

U-Boot work happens in `u-boot/` on branch `samsung-j7xelte`.

Detailed research breadcrumbs live in `research/*.md`; `RESEARCH.md` is the lightweight index, `STATUS.md` tracks implementation state, and `README.md` is the quick human status page.

## Device Facts

The device is based on Samsung Exynos 7870, part of the Exynos 7 family. Treat SM-J710FN / `j7xelte` as a board-specific target even when using other Exynos 7870 devices as references.

Local postmarketOS wiki dumps are available outside the repo and should be used as initial source maps:

- `~/Downloads/pmos-j7xelte.html`
- `~/Downloads/pmos-exynos7.html`
- `~/Downloads/pmos-exy7870.html`

## Boot And UART

UART access is available through the USB connector via the MUIC path. The user has a USB dongle that can capture serial from this path.

The first bootloader milestone is U-Boot with enough console and USB device support to iterate quickly. A working UDC/fastboot path is preferred once basic serial logging works.

It is not yet proven that U-Boot can replace Samsung S-Boot entirely on this device. Do not overwrite bootloader partitions or attempt S-Boot replacement without explicit user approval and a clear recovery path.

## Mainline Priorities

Prioritize small, testable changes. For early bring-up, prefer the path that gets logs first: low-level UART, timers, memory map, interrupt controller, and a minimal boot image path before enabling broader peripherals.

For U-Boot, start from existing Exynos 7870 / Exynos 7 mainline support where possible and translate board-specific facts from downstream sources instead of copying downstream code structure.

## Research Map

Use `RESEARCH.md` as the index. Before reasoning about a subsystem, consult the relevant topic file instead of loading all notes into context:

| When Reasoning About | Consult |
| --- | --- |
| Downstream GPL/kernel/device sources | `research/downstream-sources.md` |
| Exynos 7870 / Exynos 7 platform facts | `research/platform.md` |
| S-Boot, U-Boot, boot images, serial, fastboot, or UDC | `research/boot-uboot.md` |
| postmarketOS wiki facts and package status | `research/postmarketos.md` |
| Board peripherals, regulators, GPIOs, MUIC, display, storage, Wi-Fi, or sensors | `research/peripherals.md` |

## Agent Guidelines

Prefer small, source-backed changes. When extracting hardware data from downstream, cite exact source files and line ranges in notes or commit messages. Avoid copying downstream implementation patterns into mainline; translate facts into existing Linux devicetree bindings and U-Boot platform data/Kconfig as appropriate.

Before making changes under `linux/` or `u-boot/`, read any coding-agent or maintainer guidance present inside those checkouts. Re-check after rebases or upstream updates.

Keep `STATUS.md` and `research/*.md` up to date while working on enablement or bring-up duties. Whenever adding or changing a non-obvious register address, register offset, bit value, derived clock, boot-image layout value, GPIO number, regulator fact, source-backed hardware fact, or similar magic value, add a concise breadcrumb to the relevant `research/*.md` file in the same change.

Do not run destructive flashing commands or overwrite bootloader partitions without explicit user approval and a clear recovery path.
