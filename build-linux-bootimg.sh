#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

DEVICE=j7xelte
OUT=${OUT:-"$ROOT/out/$DEVICE"}
LINUX_O=${LINUX_O:-"$OUT/linux-build"}
JOBS=${JOBS:-$(nproc)}
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
CONFIG_FRAGMENT=${CONFIG_FRAGMENT:-"$ROOT/configs/linux-j7xelte-boot-test.config"}
PANIC_INIT_SRC=${PANIC_INIT_SRC:-"$ROOT/initramfs/j7xelte-panic-init.S"}

LINUX_IMAGE="$LINUX_O/arch/arm64/boot/Image"
LINUX_DTB="$LINUX_O/arch/arm64/boot/dts/exynos/exynos7870-j7xelte.dtb"
BOOT_IMG=${BOOT_IMG:-"$OUT/j7xelte-linux-test-boot.img"}
INITRAMFS_DIR=${INITRAMFS_DIR:-"$OUT/initramfs"}
INITRAMFS_INIT="$INITRAMFS_DIR/init"
INITRAMFS_LIST="$INITRAMFS_DIR/initramfs.list"
INITRAMFS_CPIO="$INITRAMFS_DIR/initramfs.cpio"
INITRAMFS_GZ="$INITRAMFS_DIR/initramfs.cpio.gz"

CMDLINE=${CMDLINE:-"console=tty0 console=ttySAC2,115200n8 earlycon keep_bootcon ignore_loglevel loglevel=8 initcall_debug panic=1 oops=panic printk.always_kmsg_dump=1 j7xelte.late_panic=1 clk_ignore_unused pd_ignore_unused"}

require_tool() {
	if ! command -v "$1" >/dev/null; then
		printf 'missing required tool: %s\n' "$1" >&2
		exit 1
	fi
}

require_tool mkbootimg
require_tool "${CROSS_COMPILE}gcc"
require_tool gzip

mkdir -p "$OUT" "$LINUX_O" "$INITRAMFS_DIR"

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	defconfig

"$ROOT/linux/scripts/kconfig/merge_config.sh" -m -O "$LINUX_O" \
	"$LINUX_O/.config" \
	"$CONFIG_FRAGMENT"

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	olddefconfig

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	usr/gen_init_cpio

"${CROSS_COMPILE}gcc" -nostdlib -static -Wl,--build-id=none \
	-o "$INITRAMFS_INIT" "$PANIC_INIT_SRC"

{
	printf 'dir /dev 0755 0 0\n'
	printf 'nod /dev/console 0600 0 0 c 5 1\n'
	printf 'file /init %s 0755 0 0\n' "$INITRAMFS_INIT"
} >"$INITRAMFS_LIST"

"$LINUX_O/usr/gen_init_cpio" "$INITRAMFS_LIST" >"$INITRAMFS_CPIO"
gzip -n -c "$INITRAMFS_CPIO" >"$INITRAMFS_GZ"

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	-j"$JOBS" Image exynos/exynos7870-j7xelte.dtb

if [ ! -s "$LINUX_IMAGE" ]; then
	printf 'missing Linux Image after build: %s\n' "$LINUX_IMAGE" >&2
	exit 1
fi

if [ ! -s "$LINUX_DTB" ]; then
	printf 'missing Linux DTB after build: %s\n' "$LINUX_DTB" >&2
	exit 1
fi

mkbootimg \
	--kernel "$LINUX_IMAGE" \
	--ramdisk "$INITRAMFS_GZ" \
	--dtb "$LINUX_DTB" \
	--cmdline "$CMDLINE" \
	--base 0x80000000 \
	--kernel_offset 0x00080000 \
	--ramdisk_offset 0x08000000 \
	--second_offset 0x00f00000 \
	--tags_offset 0x00000100 \
	--dtb_offset 0x07000000 \
	--pagesize 2048 \
	--header_version 2 \
	-o "$BOOT_IMG"

printf 'Wrote %s\n' "$BOOT_IMG"
printf 'Wrote %s\n' "$INITRAMFS_GZ"
printf 'Kernel command line: %s\n' "$CMDLINE"
