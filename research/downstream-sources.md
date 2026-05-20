# Downstream Source Candidates

Goal: identify downstream source trees that can act as an oracle for Samsung Galaxy J7 2016 SM-J710FN / `j7xelte`, preferably as close as possible to Samsung's original GPL release.

## Current Preference

Primary kernel oracle: `jcadduono/android_kernel_samsung_exynos7870`, branch `stock-6.0`.

Reason: its history preserves Samsung OSRC imports, including exact J7 2016 imports:

- `fc3304a0bd45` imports Samsung OSRC `J710FXXU1APD9`.
- `65e8de62ed5d` imports Samsung OSRC `J710GNZTU1APD9`.
- `e00576abdce3` imports config from Samsung OSRC `J710KKKU1APE2`.
- Branch `stock-6.0` adds practical build scripts and device-specific configs on top of the OSRC imports.

Use `fc3304a0bd45` when the cleanest SM-J710F GPL baseline is required. Use `stock-6.0` when the helper scripts, `device_j7xelte_xx`, `device_j7xelte_ktt`, and generated build flow are useful.

Important files in `jcadduono/android_kernel_samsung_exynos7870` branch `stock-6.0`:

- `build.sh`: maps `j7xelte` to `SM-J710 - Samsung Galaxy J7 (2016)` and defaults to `DEVICE=j7xelte`, `VARIANT=xx`.
- `arch/arm64/configs/samsung_defconfig`.
- `arch/arm64/configs/device_j7xelte_xx`.
- `arch/arm64/configs/device_j7xelte_ktt`.
- `arch/arm64/boot/dts/exynos7870-j7xelte_common.dtsi`.
- `arch/arm64/boot/dts/exynos7870-j7xelte_eur_open_00.dts` through `_04.dts`.
- `arch/arm64/boot/dts/exynos7870-j7xelte_eur_open_gpio_00.dtsi` through `_04.dtsi`.
- `arch/arm64/boot/dts/exynos7870-j7xelte_eur_open_battery_00.dtsi` and `_01.dtsi`.

Samsung Open Source currently returns one direct result for `SM-J710` / `J710G`: `SM-J710GN`, version `J710GNDXS4CTJ1`, description `SM-J710GN_SEA_OO_Opensource.zip`, upload id `11779`. Searches for `SM-J710FN`, `J710FN`, and `SM-J710F` returned no current result. If the Samsung download can be obtained, treat it as an official late-source comparison point, but prefer the exact `J710FXXU1APD9` import above for this SM-J710FN workspace until proven otherwise.

Supporting Android-side source candidates:

- `jcadduono/android_device_samsung_j7xelte`, branch `android-6.0`: TWRP-era device tree close to the stock Android 6.0 generation. `BoardConfig.mk` records `TARGET_BOOTLOADER_BOARD_NAME := universal7870`, `TARGET_BOARD_PLATFORM := exynos5`, boot image base `0x10000000`, page size `2048`, and `BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --tags_offset 0x00000100 --board SRPOL10A000RU`. `init/init_j7xelte.cpp` maps `J710FN` bootloaders to model `SM-J710FN`, product `j7xeltexx`, and device `j7xelte`.
- `Exynos7870/android_device_samsung_j7xelte`, branch `lineage-15.1`: later Android 8.1-era Lineage device tree. Useful for partition/product/vendor clues, less authoritative for original hardware facts.
- `Exynos7870/android_kernel_samsung_exynos7870`, branch `lineage-15.1`: later 3.18.112 downstream kernel with many Exynos7870 device variants. Useful to see custom-ROM fixes, not the primary oracle.
- `samsungexynos7870/android_kernel_samsung_exynos7870`: newer/community Android branches with broader churn. Use only as a tertiary comparison source.

Mainline and close-to-mainline prior art:

- `linux/arch/arm64/boot/dts/exynos/exynos7870-j7xelte.dts` exists in the local mainline kernel checkout.
- `https://gitlab.com/exynos7870-mainline/linux.git` is the close-to-mainline fork referenced by postmarketOS for Exynos7870 development.
- `https://gitlab.postmarketos.org/postmarketOS/pmaports/-/tree/main/device/testing/linux-postmarketos-exynos7870` is the pmOS kernel package referenced by the wiki.

## Evaluation Criteria

Prefer sources with:

- Direct SM-J710FN / J710F / `j7xelte` support.
- Minimal cleanup or feature churn from the original Samsung release.
- Complete kernel defconfig, devicetree, board files, and driver data.
- Matching Android generation and boot image assumptions.
- Clear commit history or archive provenance.

Use derivative ROM trees as supporting references, not primary truth, when cleaner Samsung GPL drops are available.
