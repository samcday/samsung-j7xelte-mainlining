# Bootloader, UART, And Fastboot Notes

First milestone: bring up U-Boot far enough to get reliable serial logs through the USB/MUIC UART path, then enable USB device controller support for fastboot iteration.

Open questions:

- Can U-Boot replace Samsung S-Boot directly, or should early work use a chain-load path?
- Which UART is routed through the MUIC accessory path, and what pinctrl/clock state does U-Boot need?
- Which Exynos UDC/PHY path is usable in U-Boot for fastboot on Exynos 7870?
- What boot image format, load address, and handoff state does S-Boot expect for SM-J710FN?

Do not overwrite bootloader partitions without explicit user approval and a clear recovery path.
