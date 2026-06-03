#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

SERIAL=${SERIAL:-520390c4ee8a746}
OUT=${OUT:-"$ROOT/out/j7xelte"}
BASE=${BASE:-0x46e00000}
SIZE=${SIZE:-0x8000}
CHUNK=${CHUNK:-0x200}
RAW_LOG=${RAW_LOG:-"$OUT/ramoops-md.log"}
BIN_OUT=${BIN_OUT:-"$OUT/ramoops.bin"}
TEXT_OUT=${TEXT_OUT:-"$OUT/ramoops-strings.txt"}

require_tool() {
	if ! command -v "$1" >/dev/null; then
		printf 'missing required tool: %s\n' "$1" >&2
		exit 1
	fi
}

require_tool fastboot
require_tool python3

mkdir -p "$OUT"
: >"$RAW_LOG"
: >"$BIN_OUT"

base=$((BASE))
size=$((SIZE))
chunk=$((CHUNK))
end=$((base + size))

addr=$base
while [ "$addr" -lt "$end" ]; do
	remaining=$((end - addr))
	if [ "$remaining" -lt "$chunk" ]; then
		count=$remaining
	else
		count=$chunk
	fi

	fastboot -s "$SERIAL" oem console-reset >/dev/null 2>&1
	fastboot -s "$SERIAL" oem run:"md.b 0x$(printf '%x' "$addr") 0x$(printf '%x' "$count")" >/dev/null 2>&1
	fastboot -s "$SERIAL" oem console >>"$RAW_LOG" 2>&1

	addr=$((addr + count))
done

python3 - "$RAW_LOG" "$BIN_OUT" "$TEXT_OUT" <<'PY'
import re
import sys
from pathlib import Path

raw_path = Path(sys.argv[1])
bin_path = Path(sys.argv[2])
text_path = Path(sys.argv[3])

data = bytearray()
for line in raw_path.read_text(errors="replace").splitlines():
    line = re.sub(r"^\(bootloader\)\s*", "", line)
    match = re.match(r"^[0-9a-fA-F]+:\s*((?:[0-9a-fA-F]{2}\s+){1,16})", line)
    if not match:
        continue
    data.extend(int(byte, 16) for byte in match.group(1).split())

bin_path.write_bytes(data)

strings = []
current = []
for byte in data:
    if 32 <= byte < 127 or byte in (9, 10, 13):
        current.append(byte)
    else:
        if len(current) >= 4:
            strings.append(bytes(current).decode("ascii", errors="replace"))
        current = []
if len(current) >= 4:
    strings.append(bytes(current).decode("ascii", errors="replace"))

text_path.write_text("\n".join(strings) + ("\n" if strings else ""))
PY

printf 'Wrote %s\n' "$RAW_LOG"
printf 'Wrote %s\n' "$BIN_OUT"
printf 'Wrote %s\n' "$TEXT_OUT"
