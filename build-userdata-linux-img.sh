#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

DEVICE=j7xelte
OUT=${OUT:-"$ROOT/out/$DEVICE"}
LINUX_O=${LINUX_O:-"$OUT/linux-build"}
KERNEL=${KERNEL:-"$LINUX_O/arch/arm64/boot/Image"}
DTB=${DTB:-"$LINUX_O/arch/arm64/boot/dts/exynos/exynos7870-j7xelte.dtb"}
INITRD=${INITRD:-"$OUT/initramfs/initramfs.cpio.gz"}
IMAGE_SIZE=${IMAGE_SIZE:-96M}
RAW_IMG=${RAW_IMG:-"$OUT/j7xelte-userdata-linux.img.raw"}
SPARSE_IMG=${SPARSE_IMG:-"$OUT/j7xelte-userdata-linux.img"}
STAGING_DIR=${STAGING_DIR:-"$OUT/userdata-root"}

require_tool() {
	if ! command -v "$1" >/dev/null; then
		printf 'missing required tool: %s\n' "$1" >&2
		exit 1
	fi
}

require_file() {
	if [ ! -s "$1" ]; then
		printf 'missing required file: %s\n' "$1" >&2
		exit 1
	fi
}

require_tool mke2fs
require_tool img2simg
require_tool rm
require_tool mkdir
require_tool cp
require_tool truncate

require_file "$KERNEL"
require_file "$DTB"
require_file "$INITRD"

rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR/boot"
cp "$KERNEL" "$STAGING_DIR/boot/Image"
cp "$DTB" "$STAGING_DIR/boot/exynos7870-j7xelte.dtb"
cp "$INITRD" "$STAGING_DIR/boot/initrd.gz"

rm -f "$RAW_IMG" "$SPARSE_IMG"
truncate -s "$IMAGE_SIZE" "$RAW_IMG"
mke2fs -q -t ext4 -L j7xelte-linux -d "$STAGING_DIR" "$RAW_IMG"
img2simg "$RAW_IMG" "$SPARSE_IMG"

printf 'Wrote %s\n' "$RAW_IMG"
printf 'Wrote %s\n' "$SPARSE_IMG"
printf 'USERDATA contents:\n'
printf '  /boot/Image\n'
printf '  /boot/initrd.gz\n'
printf '  /boot/exynos7870-j7xelte.dtb\n'
