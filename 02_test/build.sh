#!/bin/bash
# Rebuild the test images: C programs, ISA tests (+ reference traces), boot ROM and boot images.
#   ./build.sh [c|isa|boot|all]      default: all
#   JOBS=4 ./build.sh                parallel builds
#   NO_TRACE=1 ./build.sh isa        skip the Spike reference traces
# Needs riscv32-unknown-elf-gcc on PATH; the traces also need spike.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
JOBS=${JOBS:-4}
WHAT=${1:-all}
command -v riscv32-unknown-elf-gcc >/dev/null || { echo "riscv32-unknown-elf-gcc not found on PATH"; exit 1; }
if [ "${NO_TRACE:-0}" != 1 ] && ! command -v spike >/dev/null; then
    echo "spike not found on PATH (set NO_TRACE=1 to skip the reference traces)"; exit 1
fi

build_dir () {
    local d=$1
    if make -C "$d" clean build >"$d/build.log" 2>&1; then
        rm -f "$d/build.log"
        echo "built  ${d#$HERE/}"
    else
        echo "FAILED ${d#$HERE/} (see $d/build.log)"
    fi
}
export -f build_dir
export HERE

if [ "$WHAT" = all ] || [ "$WHAT" = c ]; then
    ls -d "$HERE"/c_programs/*/ | sed 's:/$::' | xargs -P "$JOBS" -I{} bash -c 'build_dir {}'
fi
if [ "$WHAT" = all ] || [ "$WHAT" = isa ]; then
    EXTRA=""
    [ "${NO_TRACE:-0}" = 1 ] && EXTRA="REFERENCE_TRACE=0"
    find "$HERE/isa" -name makefile -printf '%h\n' | sort | xargs -P "$JOBS" -I{} bash -c "make -C {} clean build $EXTRA >{}/build.log 2>&1 && rm -f {}/build.log && echo built  {} || echo FAILED {}"
fi
if [ "$WHAT" = all ] || [ "$WHAT" = boot ]; then
    B=$HERE/boot
    make -C "$B/uart_bootloader" clean all >/dev/null && make -C "$B/boot_test_app" clean all >/dev/null || { echo "FAILED boot"; exit 1; }
    mkdir -p "$B/images"
    APP=$B/boot_test_app/build/boot_test_app_sim.bin
    MK="python3 $B/make_boot_image.py $APP"
    $MK "$B/images/good.hex" --size 65536 >/dev/null
    $MK "$B/images/bad_magic.hex" --bad-magic >/dev/null
    $MK "$B/images/bad_range.hex" --bad-range >/dev/null
    $MK "$B/images/bad_crc.hex" --corrupt-payload 300 >/dev/null
    $MK "$B/images/blank.hex" --blank >/dev/null
    python3 - "$B/images" <<'PY'
import sys
img = sys.argv[1]
garbage = bytes([0x00, 0xFF, 0x4D, 0x41, 0x52, 0x4D, 0x41, 0x52, 0x00, 0x7E]) + bytes(range(0x80, 0xA0))
good = open(img + "/good.hex").read().split()
open(img + "/garbage_good.hex", "w").write("".join("%02x\n" % b for b in garbage) + "".join(v + "\n" for v in good))
PY
    rm -f "$B"/images/*.packet
    echo "built  boot ROM images and boot images"
fi
