# Samsung Galaxy J7 2016 Mainlining

Mainline bring-up workspace for Samsung Galaxy J7 2016 SM-J710FN, Android codename `j7xelte`.

The active kernel tree is `linux/` on branch `samsung-j7xelte`. U-Boot work is in `u-boot/` on branch `samsung-j7xelte`.

`RESEARCH.md` indexes source breadcrumbs in `research/*.md`; implementation details live in `STATUS.md`; this file is the quick human status page.

## Current Goal

Bring up U-Boot far enough to get reliable serial logs through the USB/MUIC UART path, then enable USB device controller support so fastboot can become the quick iteration path.

## Status Legend

| Status | Meaning |
| --- | --- |
| Working | Implemented and tested on hardware. |
| Initial | Started, source-backed, or build-tested only. |
| Known | Researched but not implemented. |
| Unknown | Not researched enough yet. |

## Bring-Up Matrix

| Area | Hardware / IP | Status | Notes |
| --- | --- | --- | --- |
| SoC | Samsung Exynos 7870 | Initial | Mainline support exists for related Exynos 7870 / Exynos 7 code paths. Board-specific facts still need downstream confirmation. |
| Boot chain | Samsung S-Boot -> U-Boot or chain-load path | Unknown | Do not replace S-Boot until the boot chain and recovery path are understood. |
| UART | USB connector via MUIC serial path | Known | User has a compatible USB serial dongle. First milestone is useful bootloader logs. |
| USB device / fastboot | Exynos USB device controller | Unknown | Desired first major iteration accelerator after serial. |
| Downstream oracle | Samsung GPL / close derivatives | Initial | See `research/downstream-sources.md`. |

## Useful Files

| File | Purpose |
| --- | --- |
| `AGENTS.md` | Workspace-specific bring-up notes and safety constraints. |
| `RESEARCH.md` | Lightweight index for detailed `research/*.md` breadcrumbs. |
| `STATUS.md` | Detailed implementation state and next-work notes. |
| `research/downstream-sources.md` | Candidate downstream source oracles. |
| `research/boot-uboot.md` | Bootloader, UART, USB gadget, and fastboot notes. |
| `linux/` | Mainline Linux checkout. |
| `u-boot/` | U-Boot checkout. |
