#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

DEVICE=j7xelte
OUT=${OUT:-"$ROOT/out/$DEVICE"}
LINUX_O=${LINUX_O:-"$OUT/linux-build"}
UBOOT_O=${UBOOT_O:-"$OUT/u-boot-build"}
TOOLS_O=${TOOLS_O:-"$OUT/tools"}
JOBS=${JOBS:-$(nproc)}
CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-}
HW_REV=${HW_REV:-6}
HW_REV_END=${HW_REV_END:-$HW_REV}

LINUX_DTB="$LINUX_O/arch/arm64/boot/dts/exynos/exynos7870-j7xelte.dtb"
SBOOT_DTB="$OUT/exynos7870-j7xelte-sboot.dtb"
DTB_IMG="$OUT/j7xelte-dtb.img"
BOOT_IMG="$OUT/j7xelte-u-boot.img"
ODIN_DIR="$OUT/odin"
ODIN_TAR="$OUT/j7xelte-u-boot-odin.tar"
ODIN_TAR_MD5="$OUT/j7xelte-u-boot-odin.tar.md5"

require_tool() {
	if ! command -v "$1" >/dev/null; then
		printf 'missing required tool: %s\n' "$1" >&2
		exit 1
	fi
}

get_dtbtool() {
	if command -v dtbTool-exynos >/dev/null; then
		command -v dtbTool-exynos
		return
	fi

	local src="$TOOLS_O/dtbtool-exynos-src"
	local bin="$TOOLS_O/dtbTool-exynos"

	if [ ! -x "$bin" ]; then
		mkdir -p "$TOOLS_O"
		if [ ! -d "$src/.git" ]; then
			git clone --depth=1 https://github.com/dsankouski/dtbtool-exynos "$src"
		fi
		cc -O2 -fomit-frame-pointer -Wall \
			-I"$ROOT/linux/scripts/dtc/libfdt" \
			-o "$bin" \
			"$src/dtbtool-exynos.c" \
			"$ROOT/linux/scripts/dtc/libfdt/fdt.c" \
			"$ROOT/linux/scripts/dtc/libfdt/fdt_ro.c" \
			"$ROOT/linux/scripts/dtc/libfdt/fdt_strerror.c"
		strip "$bin"
	fi

	printf '%s\n' "$bin"
}

require_tool git
require_tool cc
require_tool fdtput
require_tool md5sum
require_tool python3
require_tool tar
require_tool "${CROSS_COMPILE}gcc"

mkdir -p "$OUT" "$LINUX_O" "$UBOOT_O"

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	defconfig

make -C "$ROOT/linux" O="$LINUX_O" \
	ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" \
	exynos/exynos7870-j7xelte.dtb

if [ ! -s "$LINUX_DTB" ]; then
	printf 'missing Linux DTB after build: %s\n' "$LINUX_DTB" >&2
	exit 1
fi

install -m 0644 "$LINUX_DTB" "$SBOOT_DTB"
fdtput -t u "$SBOOT_DTB" / model_info-chip 7870
fdtput -t s "$SBOOT_DTB" / model_info-platform android
fdtput -t s "$SBOOT_DTB" / model_info-subtype samsung
fdtput -t u "$SBOOT_DTB" / model_info-hw_rev "$HW_REV"
fdtput -t u "$SBOOT_DTB" / model_info-hw_rev_end "$HW_REV_END"

if [ -z "${DTBTOOL:-}" ]; then
	DTBTOOL=$(get_dtbtool)
fi
"$DTBTOOL" -o "$DTB_IMG" -s 2048 "$SBOOT_DTB"

make -C "$ROOT/u-boot" O="$UBOOT_O" \
	ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" \
	exynos-mobile_defconfig

"$ROOT/u-boot/scripts/kconfig/merge_config.sh" -m -O "$UBOOT_O" \
	"$UBOOT_O/.config" \
	"$ROOT/u-boot/board/samsung/exynos-mobile/debug-exynos7870.config" \
	"$ROOT/u-boot/board/samsung/exynos-mobile/fastboot-dev.config"

make -C "$ROOT/u-boot" O="$UBOOT_O" \
	ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" \
	olddefconfig

make -C "$ROOT/u-boot" O="$UBOOT_O" \
	ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" \
	EXT_DTB="$LINUX_DTB" \
	-j"$JOBS" u-boot-nodtb.bin

python3 - "$UBOOT_O/u-boot-nodtb.bin" "$DTB_IMG" "$BOOT_IMG" <<'PY'
import hashlib
import struct
import sys
from pathlib import Path

kernel_path = Path(sys.argv[1])
dt_path = Path(sys.argv[2])
out_path = Path(sys.argv[3])

page_size = 2048
base = 0x10000000
kernel_offset = 0x00008000
ramdisk_offset = 0x01000000
second_offset = 0x00f00000
tags_offset = 0x00000100
board = b"SRPOL10A000RU\0"

kernel = kernel_path.read_bytes()
dt = dt_path.read_bytes()

digest = hashlib.sha1()
for payload in (kernel, b"", b""):
    digest.update(payload)
    digest.update(struct.pack("<I", len(payload)))
digest.update(dt)
digest.update(struct.pack("<I", len(dt)))
image_id = digest.digest().ljust(32, b"\0")

def pad(data):
    return data + (b"\0" * ((page_size - (len(data) % page_size)) % page_size))

# Legacy Samsung/Android header v0 with the old dt_size union populated.
# The trailing zero fields match osm0sis mkbootimg's v2-sized struct output.
header = struct.pack(
    "<8s10I16s512s32s1024sIQIIQ",
    b"ANDROID!",
    len(kernel),
    base + kernel_offset,
    0,
    base + ramdisk_offset,
    0,
    base + second_offset,
    base + tags_offset,
    page_size,
    len(dt),
    0,
    board.ljust(16, b"\0"),
    b"\0" * 512,
    image_id,
    b"\0" * 1024,
    0,
    0,
    0,
    0,
    0,
)

out_path.write_bytes(pad(header) + pad(kernel) + pad(dt))
PY

printf 'SEANDROIDENFORCE' >> "$BOOT_IMG"

rm -rf "$ODIN_DIR"
mkdir -p "$ODIN_DIR"
install -m 0644 "$BOOT_IMG" "$ODIN_DIR/boot.img"
tar -C "$ODIN_DIR" -H ustar -c boot.img > "$ODIN_TAR"
install -m 0644 "$ODIN_TAR" "$ODIN_TAR_MD5"
md5sum -t "$ODIN_TAR" >> "$ODIN_TAR_MD5"

printf 'Wrote %s\n' "$BOOT_IMG"
printf 'Wrote %s\n' "$ODIN_TAR"
printf 'Wrote %s\n' "$ODIN_TAR_MD5"
