# postmarketOS Notes

Local wiki dumps supplied by the user:

- `~/Downloads/pmos-j7xelte.html`
- `~/Downloads/pmos-exynos7.html`
- `~/Downloads/pmos-exy7870.html`

Use these pages for existing pmOS status, known quirks, and links to source trees or prior art. Record distilled facts here with page/file references.

## Device Page Facts

From `~/Downloads/pmos-j7xelte.html`:

- Lines 568-608: `samsung-j7xelte` is a generic Exynos 7 port, mainline is marked yes, device package is `device-samsung-exynos7`, and kernel package is `linux-postmarketos-exynos7870`.
- Lines 580-596: hardware is Exynos 7870 Octa, Cortex-A53, Mali-T830 MP1, 720x1280 Super AMOLED, 16 GB storage, 2 GB RAM, aarch64, Android 6.0.1 originally and Android 8.1 extended.
- Lines 609-685: flashing, internal storage, SD card, touchscreen, 3D acceleration, Wi-Fi, FDE work; USB networking, audio, cameras, Bluetooth, GPS, modem, USB OTG, and accelerometer are broken or partial on the page snapshot.
- Lines 708-716: page says this device is supported in the mainline kernel tree, but notes U-Boot fastboot is broken for internal postmarketOS install and generic kernels do not boot due to lack of proper DRM.
- Lines 718-719: relevant pmaports merge requests are `pmaports!1853` for initial support and `pmaports!7651` for the mainline port.

From `~/Downloads/pmos-exy7870.html`:

- Lines 693-709: Exynos7870 codename is listed as `joshua`, architecture aarch64, 8x Cortex-A53 at 1.6 GHz, Mali-T830 MP1, mainline yes, community page `https://gitlab.com/exynos7870-mainline`.
- Lines 710-774: Exynos7870 component status shows CPU, UART, storage, USB, display, GPU, pinctrl, and I2C working; SPI, audio, video, thermal, GPS, camera, and suspend broken; modem partial.
- Lines 838-890: close-to-mainline kernel instructions use `https://gitlab.com/exynos7870-mainline/linux.git`, `ARCH=arm64`, `exynos7870.config`, `postmarketos.config`, and `linux-postmarketos-exynos7870`; UART is described as micro-USB accessory serial at 115200 baud.

From `~/Downloads/pmos-exynos7.html`:

- Lines 827-863: generic Exynos 7 U-Boot status marks primary bootloader replacement broken, secondary bootloader working, mainline U-Boot working, internal storage and SD card working, USB host broken, USB peripheral/fastboot working, display working, and buttons working.
- Lines 910-935: Exynos 7 devices use Samsung S-Boot or S-LK by default; the page recommends a secondary U-Boot in the Android boot partition and links Tauchgang/U-Boot manual build docs.
- Lines 939-956: warns not to use `pmbootstrap flasher flash_kernel` after U-Boot is installed because it overwrites U-Boot; some devices cannot flash internal storage if U-Boot fastboot does not detect eMMC.
- Lines 963-973: generic kernel Wi-Fi does not work; close-to-mainline issues include no charger driver, no brightness control with simple framebuffer, and USB gadget host packet quirk.
