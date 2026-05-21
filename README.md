# Samsung Galaxy J7 2016 Mainlining

Mainline bring-up workspace for Samsung Galaxy J7 2016 SM-J710FN, Android codename `j7xelte`.

The active kernel tree is `linux/` on branch `samsung-j7xelte`. U-Boot work is in `u-boot/` on branch `samsung-j7xelte`.

`RESEARCH.md` indexes source breadcrumbs in `research/*.md`; implementation details live in `STATUS.md`; this file is the quick human status page.

## Current Goal

Use U-Boot fastboot as the quick iteration path for kernel and bootloader bring-up, while keeping Samsung S-Boot as the primary loader.

## Current Test Path

Build a S-Boot-loadable U-Boot image using the Linux-tree J7xelte DTB:

```sh
./build-uboot-bootimg.sh
```

Flash the raw BOOT image with Heimdall:

```sh
heimdall flash --BOOT out/j7xelte/j7xelte-u-boot.img
```

For Odin, use `out/j7xelte/j7xelte-u-boot-odin.tar.md5` as the AP payload.

When multiple fastboot devices are connected, scope host commands to this device:

```sh
fastboot -s 520390c4ee8a746 getvar product
```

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
| Boot chain | Samsung S-Boot -> U-Boot in BOOT image | Working | S-Boot chain-loads the generated BOOT image. Development artifacts currently autoboot into U-Boot fastboot. Do not replace S-Boot. |
| UART | USB connector via MUIC serial path | Working | S-Boot and U-Boot UART logs are captured at 115200. |
| USB device / fastboot | Exynos USB device controller plus S2MU005 MUIC | Working | U-Boot switches the MUIC D+/D- path from UART to USB before fastboot; host `fastboot getvar all` succeeds. |
| Downstream oracle | Samsung GPL / close derivatives | Initial | See `research/downstream-sources.md`. |

## Useful Files

| File | Purpose |
| --- | --- |
| `AGENTS.md` | Workspace-specific bring-up notes and safety constraints. |
| `RESEARCH.md` | Lightweight index for detailed `research/*.md` breadcrumbs. |
| `STATUS.md` | Detailed implementation state and next-work notes. |
| `research/downstream-sources.md` | Candidate downstream source oracles. |
| `research/boot-uboot.md` | Bootloader, UART, USB gadget, and fastboot notes. |
| `build-uboot-bootimg.sh` | Builds the first U-Boot BOOT/Odin artifacts from `u-boot/` plus the Linux-tree J7xelte DTB. |
| `linux/` | Mainline Linux checkout. |
| `u-boot/` | U-Boot checkout. |
