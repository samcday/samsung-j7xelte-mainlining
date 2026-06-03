#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

SERIAL=${SERIAL:-520390c4ee8a746}
BOOT_IMG=${BOOT_IMG:-"$ROOT/out/j7xelte/j7xelte-linux-test-boot.img"}
RETURN_TIMEOUT=${RETURN_TIMEOUT:-90}
FASTBOOT_BOOT_TIMEOUT=${FASTBOOT_BOOT_TIMEOUT:-60}
DUMP_RAMOOPS=${DUMP_RAMOOPS:-1}
CLEAR_RAMOOPS=${CLEAR_RAMOOPS:-1}
RAMOOPS_BASE=${RAMOOPS_BASE:-0x46e00000}
RAMOOPS_SIZE=${RAMOOPS_SIZE:-0x8000}
OUT=${OUT:-"$ROOT/out/j7xelte"}
BOOT_CONSOLE_LOG=${BOOT_CONSOLE_LOG:-"$OUT/linux-fastboot-console.log"}

require_tool() {
	if ! command -v "$1" >/dev/null; then
		printf 'missing required tool: %s\n' "$1" >&2
		exit 1
	fi
}

require_tool fastboot
require_tool timeout

mkdir -p "$OUT"

if [ ! -s "$BOOT_IMG" ]; then
	printf 'missing boot image: %s\n' "$BOOT_IMG" >&2
	exit 1
fi

fastboot -s "$SERIAL" getvar product >/dev/null
fastboot -s "$SERIAL" oem console-reset >/dev/null || true
if [ "$CLEAR_RAMOOPS" = 1 ]; then
	fastboot -s "$SERIAL" oem run:"mw.b $RAMOOPS_BASE 0 $RAMOOPS_SIZE" >/dev/null
	fastboot -s "$SERIAL" oem console-reset >/dev/null || true
fi

timeout "$FASTBOOT_BOOT_TIMEOUT" fastboot -s "$SERIAL" boot "$BOOT_IMG"

deadline=$((SECONDS + RETURN_TIMEOUT))
while [ "$SECONDS" -lt "$deadline" ]; do
	if timeout 3 fastboot -s "$SERIAL" getvar product >/dev/null 2>&1; then
		printf 'Device returned to fastboot: %s\n' "$SERIAL"
		fastboot -s "$SERIAL" getvar version-bootloader || true
		fastboot -s "$SERIAL" oem console >"$BOOT_CONSOLE_LOG" 2>&1 || true
		printf 'Wrote %s\n' "$BOOT_CONSOLE_LOG"
		fastboot -s "$SERIAL" oem console-reset >/dev/null 2>&1 || true
		if [ "$DUMP_RAMOOPS" = 1 ]; then
			"$ROOT/dump-j7xelte-ramoops.sh"
		fi
		exit 0
	fi
	sleep 1
done

printf 'Device did not return to fastboot within %s seconds: %s\n' "$RETURN_TIMEOUT" "$SERIAL" >&2
exit 1
