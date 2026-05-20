# Bring-Up Status Details

Detailed implementation state for Samsung Galaxy J7 2016 SM-J710FN / `j7xelte` mainline bring-up. `README.md` keeps the short status matrix; `RESEARCH.md` indexes source breadcrumbs in `research/*.md`.

| Area | Hardware / IP | Status | Current Tree State | Next Work |
| --- | --- | --- | --- | --- |
| Workspace | Mainlining repo with Linux and U-Boot checkouts | Initial | `linux/` and `u-boot/` are tracked as submodules. Research and status scaffolding is present. | Fill research notes with source-backed facts as downstream oracles are selected. |
| SoC identity | Samsung Exynos 7870 / Exynos 7 | Initial | Broad platform identity is known. Board-specific compatible strings, memory map, clocks, and boot details still need source-backed confirmation. | Compare Samsung GPL sources, pmOS notes, and existing mainline Exynos 7870 support. |
| Boot chain | Samsung S-Boot and possible U-Boot path | Unknown | Replacement feasibility is not proven. | Research image format, load addresses, BL handoff state, and whether chain-loading or full replacement is safer. |
| UART | MUIC-routed serial over USB connector | Known | Hardware capture path exists. | Identify UART instance, pin routing, baud rate, and U-Boot console setup from downstream and mainline references. |
| USB device / fastboot | Exynos UDC | Unknown | Desired first iteration path after serial. | Audit existing U-Boot Exynos 7870 USB gadget support and board-specific PHY/VBUS/MUIC requirements. |
| Downstream oracle | Samsung GPL and close derivatives | Initial | Candidate source research is starting in `research/downstream-sources.md`. | Prefer sources closest to original Samsung GPL dumps for SM-J710FN / J710F. |
