# Research Index

This file is intentionally small so it can stay in global agent context. Detailed source breadcrumbs live in `research/*.md`.

When adding or changing a non-obvious register address, register offset, bit value, derived clock, boot-image layout value, GPIO number, regulator fact, power rail, source-backed hardware fact, or similar magic value, update the most relevant `research/*.md` file in the same change.

## Topic Files

| Topic | File |
| --- | --- |
| Downstream GPL/kernel/device source candidates | `research/downstream-sources.md` |
| Exynos 7870 / Exynos 7 platform facts | `research/platform.md` |
| S-Boot, U-Boot, UART, UDC, fastboot, and image layout | `research/boot-uboot.md` |
| postmarketOS wiki facts and packaging clues | `research/postmarketos.md` |
| Board peripherals, GPIOs, regulators, display, storage, wireless, sensors, and MUIC | `research/peripherals.md` |

## Status Files

| File | Purpose |
| --- | --- |
| `README.md` | Quick human status page and current milestone. |
| `STATUS.md` | Detailed implementation state and next-work notes. |
| `AGENTS.md` | Workspace rules, source lookup guidance, and safety constraints. |
