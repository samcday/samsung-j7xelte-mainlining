# Bootloader, UART, And Fastboot Notes

First milestone: bring up U-Boot far enough to get reliable serial logs through the USB/MUIC UART path, then enable USB device controller support for fastboot iteration.

Open questions:

- Can U-Boot replace Samsung S-Boot directly, or should early work use a chain-load path?
- Which UART is routed through the MUIC accessory path, and what pinctrl/clock state does U-Boot need?
- Which Exynos UDC/PHY path is usable in U-Boot for fastboot on Exynos 7870?
- What boot image format, load address, and handoff state does S-Boot expect for SM-J710FN?

Do not overwrite bootloader partitions without explicit user approval and a clear recovery path.

## Current U-Boot Prior Art

The local `u-boot/` checkout already has a generic Exynos mobile target and Exynos7870 support:

- `configs/exynos-mobile_defconfig` enables `CONFIG_TARGET_EXYNOS_MOBILE`, `CONFIG_CLK_EXYNOS7870`, `CONFIG_PHY_EXYNOS_USBDRD`, `CONFIG_USB_FUNCTION_FASTBOOT`, `CONFIG_FASTBOOT_FLASH`, `CONFIG_DM_USB_GADGET`, `CONFIG_USB_DWC3`, and `CONFIG_USB_DWC3_GENERIC`.
- `configs/exynos-mobile_defconfig` currently defaults to `exynos/exynos7870-a2corelte` as the default device tree.
- `board/samsung/exynos-mobile/debug-exynos7870.config` uses debug UART base `0x13820000`, clock `133250000`, and `CONFIG_DEBUG_UART_S5P`.
- `doc/board/samsung/exynos-mobile/exynos7870.rst` says Exynos7870 U-Boot images should package the DTB in QCDT format with `dtbTool-exynos`, then build an Android boot image with `mkbootimg --kernel .output/u-boot-nodtb.bin --dt stub-dt.img`; it notes S-Boot ignores mkbootimg offsets.
- `board/samsung/exynos-mobile/exynos-mobile.c` allocates `fastboot_addr_r`, sets partition aliases from the eMMC GPT, pulls `androidboot.serialno` from previous bootloader bootargs, and derives `fdtfile` from the root compatible string.
- `u-boot/dts/upstream/src/arm64/exynos/` currently has Exynos7870 DTS files for `a2corelte`, `j6lte`, and `on7xelte`, but not `j7xelte`.
- `linux/arch/arm64/boot/dts/exynos/exynos7870-j7xelte.dts` exists and uses `stdout-path = &serial2`, simple framebuffer `0x67000000` at 720x1280x4, memory banks at `0x40000000` and `0x80000000`, and the same power/home/volume key GPIO pattern as nearby Exynos7870 boards.

## Boot Image Clues

`jcadduono/android_device_samsung_j7xelte` branch `android-6.0` records Android-side boot image facts:

- `BoardConfig.mk` says Exynos does not take cmdline arguments from the boot image.
- `BOARD_KERNEL_BASE := 0x10000000`.
- `BOARD_KERNEL_PAGESIZE := 2048`.
- `BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --tags_offset 0x00000100 --board SRPOL10A000RU`.
- `bootimg.mk` appends `SEANDROIDENFORCE` to the generated recovery image for Samsung bootloader acceptance.

## Initial Direction

The shortest U-Boot path is likely to add or import a `j7xelte` DTS/U-Boot dtsi into the existing Exynos mobile target, initially matching the local mainline Linux DTS and nearby `on7xelte` / `j6lte` U-Boot overrides. Keep the first test image secondary-bootloader style in BOOT/recovery image format, not S-Boot replacement.

Because the pmOS J7 page says U-Boot fastboot is broken for internal installs, the first hardware test should prioritize serial logs and then specifically test whether eMMC is visible to U-Boot fastboot before relying on it for iteration.

## Verified Hardware Log

User UART capture from SM-J710FN device shows S-Boot serial output is available through the USB/MUIC path:

- S-Boot banner: `Samsung S-Boot 4.0 for SM-J710F (Nov  1 2019 - 20:47:43 26975645)`.
- SoC line: `EXYNOS7870 EVT 0.5 (Base on ARM CortexA53)`.
- Memory/revision/build line: `2020MB / Rev 6 / J710FXXU6CSK1 / (PKG_ID 0xe7870205) / LOT_ID N5ZV9 / SHIP /PINRST (0x10000)`.
- MUIC is S2MU005: `muic_id:0x005 -> matched(s2mu005)`, `MUIC rev = S2MU005(5), evt2`.
- Accessory ADC during UART capture: `s2mu005_muic_get_adc_value: ADC:0x1d`.
- S-Boot programs MUIC manual switch/control during init: `MANUAL_SW1: 0x48`, `CONTROL:0x13`, `TIMING3: 0x8d`.

Interpretation: basic serial logging is proven before U-Boot work. Initial U-Boot payloads should keep using S-Boot as the primary bootloader and target BOOT/recovery-style Android images, not bootloader partitions.

## Local Build Artifact Path

`build-uboot-bootimg.sh` builds the first flashable payload:

- Builds Linux `exynos/exynos7870-j7xelte.dtb` from `linux/` with `ARCH=arm64` and `defconfig` into `out/j7xelte/linux-build/`.
- Copies that DTB to `out/j7xelte/exynos7870-j7xelte-sboot.dtb` and patches only S-Boot DTBH metadata with `fdtput`: `model_info-chip = <7870>`, `model_info-platform = "android"`, `model_info-subtype = "samsung"`, `model_info-hw_rev = <6>`, and `model_info-hw_rev_end = <6>`.
- Wraps the patched DTB copy with `dtbTool-exynos`; if no system `dtbTool-exynos` exists, the helper builds it under `out/j7xelte/tools/` against the kernel tree's bundled libfdt sources.
- Builds `u-boot/` with `exynos-mobile_defconfig`, merges `board/samsung/exynos-mobile/debug-exynos7870.config` and `board/samsung/exynos-mobile/fastboot-dev.config`, passes `EXT_DTB` as the Linux-built `exynos7870-j7xelte.dtb`, and emits `out/j7xelte/u-boot-build/u-boot-nodtb.bin`.
- Writes a legacy Samsung/Android boot image with the old header-v0 `dt_size` field and DTBH section after the kernel, then appends `SEANDROIDENFORCE`.

The DTBH copy at `out/j7xelte/exynos7870-j7xelte-sboot.dtb` is only for S-Boot selection metadata (`model_info-*`). U-Boot consumes the canonical Linux-built DTB through `EXT_DTB`; board hardware tweaks needed by U-Boot should therefore go into the Linux DTS, not into ad-hoc `fdtput` mutations of the U-Boot control DTB.

Current outputs:

- Raw Heimdall BOOT image: `out/j7xelte/j7xelte-u-boot.img`.
- Odin AP tar: `out/j7xelte/j7xelte-u-boot-odin.tar`.
- Odin AP tar with appended md5: `out/j7xelte/j7xelte-u-boot-odin.tar.md5`.

Current sanity checks from the generated image:

- Kernel payload size: `775896` bytes.
- Legacy DTBH size in boot header: `36864` bytes.
- Kernel load address: `0x10008000`.
- Tags address: `0x10000100`.
- Page size: `2048`.
- BOOT image SHA-256: `6aa363b39aa9cdebf4f64f60b0f28d3cb611cdaa1fd2d06bfd94d96e56abdd64`.

Flash command for the first BOOT-partition test:

```sh
heimdall flash --BOOT out/j7xelte/j7xelte-u-boot.img
```

If using Odin, select `out/j7xelte/j7xelte-u-boot-odin.tar.md5` as AP.

## First U-Boot Hardware Result

User flashed the generated BOOT artifact and confirmed:

- S-Boot loads U-Boot from BOOT.
- U-Boot reaches the boot menu.
- Boot menu is visible, so the simple framebuffer path is usable.
- Phone buttons navigate the boot menu.
- U-Boot fastboot mode did not work in this first test.

Follow-up change: keep `CONFIG_DEBUG_UART=y` for early visibility, but reduce console log spam in `board/samsung/exynos-mobile/debug-exynos7870.config` with `CONFIG_LOG_MAX_LEVEL=6` and `CONFIG_LOG_DEFAULT_LEVEL=4`.

## U-Boot REPL Diagnostics

User-captured REPL logs from the first working U-Boot build show:

- `bdinfo` reports two DRAM banks: `0x40000000..0x7e3fffff` and `0x80000000..0xbfffffff`, matching about 2020 MiB visible RAM.
- U-Boot relocates near the top of RAM at `0xbff4b000` and uses the S-Boot/simplefb framebuffer at `0x67000000`, 720x1280x32.
- `dm tree` shows eMMC `mmc@13540000` probed as `mmc 0` with 24 GPT partitions. `mmc@13550000` and `mmc@13560000` are present but their block devices are not probed, so the boot-time `Card did not respond to voltage select! : -110` warning is likely from a non-eMMC slot/function.
- `dm tree` shows USB gadget plumbing exists but is unprobed before fastboot: `phy@135c0000`, `usb@13600000`, and `usb@0` are present, with `usb@0` bound to `dwc3-generic-peripheral`.
- `run fastbootcmd` printing only `Fastboot Mode` is consistent with the normal U-Boot fastboot event loop: after successful setup it waits silently until host traffic, detach, or Ctrl+C. Host-side USB enumeration remains the decisive test.
- The serial node's FDT phandle is valid: `/soc/serial@13820000` has `pinctrl-0 = <0x2f>`, and `/soc/pinctrl@139f0000/uart2-bus-pins` has `phandle = <0x2f>` for pins `gpa1-1`, `gpa1-0`. The boot warning `err=-19` is therefore not an obvious bad phandle in the final control FDT.

Second diagnostic artifact changes:

- `board/samsung/exynos-mobile/exynos-mobile.env` no longer calls missing command `pause` from `bootcmd`; failed EFI boot falls back directly to `bootmenu`.
- `fastbootcmd` now prints that fastboot is waiting for a host and can be interrupted with Ctrl+C.
- `board/samsung/exynos-mobile/debug-exynos7870.config` enables diagnostic commands: `clk`, `efidebug`, `ext4`, `fat`, `gpt`, `i2c`, `mmc`, `part`, `pmic`, and `regulator`.
- `board/samsung/exynos-mobile/debug-exynos7870.config` enables fastboot remote diagnostics with `CONFIG_FASTBOOT_OEM_RUN=y`, `CONFIG_FASTBOOT_CMD_OEM_CONSOLE=y`, and console recording (`CONFIG_CONSOLE_RECORD=y`, `CONFIG_CONSOLE_RECORD_OUT_SIZE=0x6000`).
- `board/samsung/exynos-mobile/fastboot-dev.config` enables `CONFIG_EXYNOS_MOBILE_FASTBOOT_DEV=y`, making the development artifact default to `bootcmd=run fastbootcmd; bootmenu` while leaving the normal board environment's EFI/menu path available when that fragment is not merged.

## MUIC Fastboot Test Artifact

Normal USB fastboot still did not enumerate when U-Boot was entered through the UART jig flow. User hardware testing found that UART is only enabled by S-Boot when the UART accessory resistance is present from battery insertion, and that swapping to a normal USB cable before fastboot causes ghost input on the UART path. This strongly suggests the S2MU005 MUIC keeps connector D+/D- routed to the UART path and does not automatically reconnect them to the Exynos USB PHY.

The next artifact adds a j7xelte-specific pre-fastboot hook:

- `build-uboot-bootimg.sh` patches the generated external DTB copy so `/soc@0/i2c@13870000` is `status = "okay"` for U-Boot.
- `board/samsung/exynos-mobile/exynos-mobile.c` adds `s2mu005_muic_usb`, using downstream-backed S2MU005 values: I2C address `0x3d`, `CTRL1 = 0xb2`, `SW_CTRL = 0xb5`, control value `0x13`, and USB D-/D+ switch value `0x24`.
- `exynos_env_setup()` sets `prefastbootcmd=s2mu005_muic_usb` only when the root compatible is `samsung,j7xelte`.
- `fastbootcmd` runs `prefastbootcmd` before `fastboot -l $fastboot_addr_r usb 0`.

Hardware result: fastboot enumeration works after the MUIC switch. Host output from `fastboot getvar all` includes:

```text
(bootloader) version: 0.4
(bootloader) version-bootloader: U-Boot 2026.07-rc2-00064-g38dbe637c9df-
(bootloader) downloadsize: 0x07000000
(bootloader) max-download-size: 0x07000000
(bootloader) serialno: 520390c4ee8a746
(bootloader) version-baseband: N/A
(bootloader) product: samsung-j7xelte
(bootloader) platform: exynos7870
(bootloader) current-slot: a
(bootloader) is-userspace: no
```

Conclusion: the Exynos DWC3/fastboot path was functional enough to enumerate; the blocker was physical connector routing through S2MU005. The successful test path is to boot with the UART jig for logs/menu access, select fastboot, let U-Boot switch S2MU005 D+/D- to USB, then use a normal USB cable for host fastboot.

Follow-up hardware result: a one-off build with `prefastbootcmd=true` and no `s2mu005_muic_usb` call did not enumerate in fastboot even from a fully powered-off, battery-removed start with a regular USB cable. Treat explicit S2MU005 USB routing as mandatory on this device before U-Boot fastboot.

With the OEM fastboot diagnostic options enabled, live U-Boot commands can be run and their output can be drained through fastboot, for example:

```sh
fastboot oem run:'version'
fastboot oem console
```

Live fastboot diagnostics after fixing the stale IN-request dequeue show:

- `fastboot oem console` reliably returns `oem run` output for small and medium commands. A full `dm tree` overflows the `CONFIG_CONSOLE_RECORD_OUT_SIZE=0x6000` buffer; U-Boot commit `33ee1e9d380` adds `fastboot oem console-reset` to clear that state without rebooting.
- Hardware result with the fastboot-dev artifact flashed to BOOT: after `fastboot -s 520390c4ee8a746 flash boot out/j7xelte/j7xelte-u-boot.img` and `fastboot -s 520390c4ee8a746 reboot`, the device returned to U-Boot fastboot without button input. The running build reported `U-Boot 2026.07-rc2-00068-g33ee1e9d3804-dirty`.
- `fastboot -s 520390c4ee8a746 oem console-reset` was live-tested after intentionally overflowing the recorder with `dm tree`; it cleared the overflow and subsequent `oem run:'version'` output was readable through `oem console`.
- The running test artifact reports `U-Boot 2026.07-rc2-00066-g0a640683bda6-dirty`; it was built from the uncommitted fastboot dequeue patch, before the patch was committed.
- `bdinfo` reports `fdt_blob = 0xbdf14360`, `relocaddr = 0xbff3c000`, framebuffer `0x67000000`, and the same two DRAM banks: `0x40000000..0x7e3fffff` and `0x80000000..0xbfffffff`.
- S-Boot `/chosen` data is preserved in the control FDT. It includes `stdout-path = "/soc@0/serial@13820000"`, board `revision = <6>`, serial words, full Samsung Android bootargs, and simple framebuffer `0x67000000` at 720x1280 with stride `0xb40` and format `a8r8g8b8`.
- `mmc@13540000` is healthy as eMMC: device name `AJNB3R`, MMC 5.0, HS200 at 200 MHz, 14.7 GiB, 4-bit bus, 4 MiB boot partitions, and 4 MiB RPMB.
- The eMMC GPT has 24 partitions. BOOT is partition 10, RECOVERY 11, SYSTEM 20, CACHE 21, HIDDEN 22, CP_DEBUG 23, and USERDATA 24. U-Boot partition selectors are hexadecimal, so USERDATA is `mmc 0:18`.
- `blkmap info` shows a 11.2 GiB pseudo-disk mapped over USERDATA, but `part list blkmap 0` reports `Unknown partition table type 0` because the blkmap exposes the USERDATA partition as a raw pseudo-disk.
- EFI boot manager currently has two generated entries, `mmc 0` and `blkmap 0`, and both fail because there is no EFI boot payload in the scanned locations.
- `i2c bus` shows PMIC `pmic@66` on `i2c@10510000`, S2MU005 as `generic_3d` on `i2c@13870000`, and an unprobed `i2c@13840000`.
- `dm uclass` confirms the key live devices: serial `serial@13820000`, eMMC/SDIO/SD `mmc@13540000..13560000`, USB PHY `phy@135c0000`, pinctrl banks including `pinctrl@139f0000`, and gpio keys.

## USERDATA Linux Handoff

The UART handoff flow now uses a flashable USERDATA filesystem image instead of per-file `fastboot stage` plus `ext4write` commands:

- `build-userdata-linux-img.sh` creates `out/j7xelte/j7xelte-userdata-linux.img.raw` as a 96 MiB ext4 filesystem labeled `j7xelte-linux`, then converts it to sparse Android format at `out/j7xelte/j7xelte-userdata-linux.img`.
- The image contains `/boot/Image`, `/boot/initrd.gz`, and `/boot/exynos7870-j7xelte.dtb`.
- Live fastboot sanity checks report `partition-size:userdata = 0x00000002cf400000`, `partition-type:userdata = ext4`, and `max-download-size = 0x07000000`.
- Live U-Boot GPT output reports USERDATA as partition 24, start LBA `0x006dc800`, end LBA `0x01d567ff`. This is safely larger than the 96 MiB test filesystem image.
- `fastboot -s 520390c4ee8a746 flash userdata out/j7xelte/j7xelte-userdata-linux.img` succeeded. After rebooting into the newly flashed U-Boot, `ls blkmap 0 /boot` showed `Image` at `43182592` bytes, `exynos7870-j7xelte.dtb` at `33944` bytes, and `initrd.gz` at `542` bytes.
- `u-boot/board/samsung/exynos-mobile/exynos-mobile.env` exposes manual `userdata_boot`, which loads those three `/boot` files from `blkmap 0` and runs `booti`. The fastboot-dev `bootcmd` remains `run fastbootcmd; bootmenu`, so Linux boot is explicit via UART prompt or boot menu, not automatic. `bootdelay=2` leaves a short UART interrupt window before `fastbootcmd` switches the S2MU005 MUIC path back to USB.
