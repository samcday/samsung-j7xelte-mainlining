# Peripheral Notes

Record source-backed board peripherals for Samsung Galaxy J7 2016 SM-J710FN / `j7xelte` here.

Topics likely to matter early:

- MUIC / USB switch and UART accessory routing.
- eMMC, external SD, and boot storage layout.
- Regulators and PMIC details.
- Display panel and backlight.
- Wi-Fi, Bluetooth, audio, cameras, sensors, keys, and battery/charger.

## S2MU005 MUIC / USB-UART Switch

User hardware testing shows S-Boot only leaves MUIC-routed UART available when booting with Volume Down held while inserting the battery and with the UART resistance across USB ID/GND present from the start. Swapping from the UART accessory to a normal USB cable while U-Boot is still using the UART route creates ghost serial input and no host-side USB enumeration, indicating the MUIC keeps the connector D+/D- pins routed away from the Exynos USB PHY until software switches it.

Downstream source breadcrumbs from `jcadduono/android_kernel_samsung_exynos7870` branch `stock-6.0`:

- `arch/arm64/boot/dts/exynos7870-j7xelte_eur_open_04.dts:27-38` places `s2mu005@3d` on `i2c@13870000`, with `reg = <0x3d>` and IRQ GPIO `gpa2-7`.
- `include/linux/mfd/samsung/s2mu005-private.h:30` names the 8-bit S2MU005 I2C address as `0x7a`, matching 7-bit address `0x3d` in DTS.
- `include/linux/mfd/samsung/s2mu005-private.h:138-143` defines MUIC `CTRL1 = 0xb2` and `SW_CTRL = 0xb5`.
- `include/linux/muic/s2mu005-muic.h:147-158` documents `SW_CTRL` D-/D+ routing bits: open `0x00`, USB `0x24`, UART `0x48`.
- `drivers/muic/s2mu005-muic.c:697-707` updates only the D-/D+ bits while preserving `SW_CTRL[1:0]`; `drivers/muic/s2mu005-muic.c:734-741` uses `MANSW_USB` for USB attach.

The Linux J7xelte DTS now enables `i2c4` at `/soc@0/i2c@13870000` so the same canonical DTB can be consumed by U-Boot with `EXT_DTB`. U-Boot runs `s2mu005_muic_usb` before fastboot on `samsung,j7xelte`. That command writes MUIC `CTRL1 = 0x13`, then changes `SW_CTRL` D-/D+ bits from UART (`0x48`) to USB (`0x24`) while preserving the low two bits.

Hardware result: this fixes host enumeration. After selecting fastboot from U-Boot with the UART jig attached, the host `fastboot getvar all` succeeds over a normal USB cable and reports product `samsung-j7xelte`, platform `exynos7870`, serial `520390c4ee8a746`, and `max-download-size: 0x07000000`.

Follow-up hardware result: a no-MUIC-switch U-Boot variant still does not enumerate in fastboot, even when booting from a fully powered-off state with the battery removed and a regular USB cable attached. The S2MU005 must be explicitly switched into USB/PHY mode for U-Boot fastboot on this board.

Live U-Boot fastboot readback after the switch shows `i2c dev 2; i2c md 0x3d 0xb2 4` returning `00b2: 13 00 00 24`, confirming `CTRL1 = 0x13` and `SW_CTRL = 0x24` while fastboot is enumerated.

## Storage And Power Snapshot

Live U-Boot fastboot diagnostics show eMMC `mmc@13540000` as MMC 5.0 HS200 at 200 MHz, 14.7 GiB, 4-bit bus, device name `AJNB3R`, with 4 MiB boot partitions and 4 MiB RPMB. `mmc@13550000` is the non-removable Wi-Fi SDIO function with `brcm,bcm43430a1-fmac`; `mmc@13560000` is the external SD slot and currently produces the expected no-card voltage-select warning.

Regulator readback through `pmic@66` shows the S2MPS15-style rails are visible in U-Boot. Most configured rails are enabled; `vdd_ldo32` is disabled, and `vdd_fixed_mmc2` is enabled at 2.8 V.
