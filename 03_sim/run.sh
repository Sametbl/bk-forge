#!/bin/bash
# Run SoC test cases with Xcelium.
#   ./run.sh                    run every case in cases.list
#   ./run.sh NAME [NAME ...]    run the named cases
#   LIST=1 ./run.sh             print the case names
# Environment:
#   JOBS=2        cases run at the same time
#   OUT=<dir>     result folder (default 03_sim/out)
#   WAVE=0|1      1 dumps a waveform (off by default)
#   CASE_WALL=2400  wall clock limit per case in seconds
#   KEEP=1        keep the Xcelium work folder of each case
#   WORK=<dir>    folder for the Xcelium work libraries (default /tmp)
#   RTL_F, BENCH_F  file lists (default 00_src/rtl.f, 01_bench/bench.f)
set -u

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
export BKF_ROOT=$ROOT
CASES_FILE=$HERE/cases.list
OUT=${OUT:-$HERE/out}
JOBS=${JOBS:-2}
WAVE=${WAVE:-0}
CASE_WALL=${CASE_WALL:-2400}
KEEP=${KEEP:-0}
WORK=${WORK:-/tmp}
RTL_F=${RTL_F:-$ROOT/00_src/rtl.f}
BENCH_F=${BENCH_F:-$ROOT/01_bench/bench.f}
TESTS=$ROOT/02_test

names=("$@")
if [ -n "${LIST:-}" ]; then cut -d'|' -f1 "$CASES_FILE"; exit 0; fi
if [ ${#names[@]} -eq 0 ]; then mapfile -t names < <(cut -d'|' -f1 "$CASES_FILE"); fi

if ! command -v xrun >/dev/null; then
    source /etc/profile.d/modules.sh 2>/dev/null
    module load xcelium/2509 2>/dev/null
    command -v xrun >/dev/null || { echo "xrun not found on PATH"; exit 90; }
fi
[ -f "$RTL_F" ] && [ -f "$BENCH_F" ] || { echo "file list missing: $RTL_F $BENCH_F"; exit 91; }

if [ -f "$TESTS/prebuilt.tar.gz" ] && [ ! -f "$TESTS/c_programs/fibonacci/build/fibonacci_1b.hex" ]; then
    echo "unpacking 02_test/prebuilt.tar.gz"
    tar -xzf "$TESTS/prebuilt.tar.gz" -C "$TESTS"
fi

strip_ansi () { sed 's/\x1b\[[0-9;]*m//g' "$@" | tr -d '\000'; }

# image and trace a case needs: the +define+C_TEST_x / ISA_TEST_x selects them in 01_bench/include/bench_defines.svh
check_files () {
    local f
    for f in "${@}"; do
        case "$f" in +[A-Z_0-9]*=/*.hex|+[A-Z_0-9]*=/*.txt) f=${f#*=}; [ -f "$f" ] || { echo "missing file: $f"; return 1; } ;; esac
    done
    return 0
}

# summary of one run: the same lines the verdict below looks at
make_summary () {   # <log> <rc> <stalled-or-timeout flag>
    local LOG=$1 RC=$2 started=0 build run_fatal run_error
    {
        if [ "$RC" -eq 137 ] || [ "$RC" -eq 124 ]; then
            echo "  VERDICT : TIMEOUT  (killed at the ${CASE_WALL}s wall clock limit)"
        else
            grep -qE 'Loading snapshot|xcelium> run' "$LOG" && started=1
            build=$(grep -E '\*E,|\*F,|ELBERR' "$LOG" | { if [ "$started" -eq 1 ]; then grep -v 'xmsim: \*[EFW],'; else cat; fi; })
            run_fatal=$(grep -E 'xmsim: \*F,' "$LOG" | head -3)
            run_error=$(grep -E 'xmsim: \*E,' "$LOG" | head -3)
            if [ -n "$build" ]; then
                echo "  VERDICT : BUILD-ERROR"; echo "$build" | head -3 | sed 's/^/              /'
            elif grep -qE '\*W,CUVWSI' "$LOG"; then
                echo "  VERDICT : PORT-ERROR  (an input port was left unconnected)"
            elif [ "$started" -eq 1 ] && [ -n "$run_fatal" ]; then
                echo "  VERDICT : COMPLETED (runtime fatal, exit $RC)"; echo "$run_fatal" | sed 's/^/              /'
            elif [ "$started" -eq 1 ] && [ -n "$run_error" ]; then
                echo "  VERDICT : COMPLETED (runtime error, exit $RC)"; echo "$run_error" | sed 's/^/              /'
            else
                echo "  VERDICT : COMPLETED (exit $RC)"
            fi
            grep -E 'Total pass|Total fail|PASSED|FAILED|[0-9]+ pass|[0-9]+ fail' "$LOG" | tail -4 | sed 's/^/    /'
            grep -E 'access faults|no unmapped|RESULT' "$LOG" | tail -4 | sed 's/^/    /'
            grep -E 'HALT|no halt store|STALL :' "$LOG" | tail -2 | sed 's/^/    /'
        fi
    }
}

# judge <name> <case folder> -> prints "PASS <evidence>" or "FAIL <reason>"
judge () {
    local name=$1 d=$2 txt full rc bad=0 line evidence="" halted
    txt=$(strip_ansi "$d/summary.txt")
    if [ -f "$d/uart.txt" ]; then txt=$(printf '%s\n%s\n' "$txt" "$(strip_ansi "$d/uart.txt" | grep -E 'PASSED|FAILED')"); fi
    if [ "$name" = DEBUG_DMI ]; then txt=$(echo "$txt" | grep -vE "RESULT : FAIL  \(0 pass, 0 fail, 0 missing, [0-9]+ warn\)"); fi
    line=$(echo "$txt" | grep -oE "ALL PASS *\([0-9]+ (pass|checks)\)|PASSED  -  [0-9]+ che[a-z]*|FAILED[^|]*|FAIL *\([^)]*\)|TIMEOUT|STALLED|BUILD-ERROR|PORT-ERROR" | tr '\n' ' ' | cut -c1-58)
    bad=$(echo "$txt" | grep -cE "FAILED|RESULT : FAIL|TIMEOUT|STALLED|BUILD-ERROR|PORT-ERROR")
    rc=$(echo "$txt" | sed -n 's/.*exit \([0-9]*\).*/\1/p' | head -1)
    if [ -z "$rc" ] || [ "$rc" -ne 0 ]; then bad=$((bad+1)); line="${line}[exit ${rc:-missing}]"; fi

    full=$(strip_ansi "$d/run.log" 2>/dev/null; [ -f "$d/uart.txt" ] && strip_ansi "$d/uart.txt")
    halted=$(echo "$full" | grep -c 'HALT : the program wrote')
    if   echo "$full" | grep -qE 'BOOT-CHECK PASSED +- +[1-9][0-9]* checks'; then evidence=boot
    elif [ "$name" = DEBUG_DMI ] && echo "$full" | grep -qF '[DMI TEST] PASS' && echo "$full" | grep -qE 'RESULT : ALL PASS'; then evidence=debug_test
    elif [ "$name" = DEBUG_RESET ] && echo "$full" | grep -qF '[RESET TEST] PASS' && echo "$full" | grep -qE 'RESULT : ALL PASS'; then evidence=debug_test
    elif [ "$name" = DEBUG_RESET_WIDTH ] && echo "$full" | grep -qF '[RESET WIDTH TEST] PASS' && echo "$full" | grep -qE 'RESULT : ALL PASS'; then evidence=debug_test
    elif [ "$name" = SYSCTL_RESET ] && echo "$full" | grep -qF '[SYSCTL TEST] PASS' && echo "$full" | grep -qE 'sysctl_reset : PASSED +- +[1-9][0-9]* checks, 0 errors'; then evidence=sysctl_test
    elif echo "$full" | grep -qE 'RESULT : ALL PASS +\([1-9][0-9]* (pass|checks)\)'; then evidence=isa
    elif [ "$name" = WRONG_PATH ] && [ "$halted" -gt 0 ] && echo "$full" | grep -qE '(Instruction access faults|Refused fetches \(not sent\)) : [1-9]'; then evidence=wrong_path
    elif [ "$name" = VID01_SOC ] && echo "$full" | grep -qE 'VID01-SOC-CHECK PASSED +- +[1-9][0-9]* checks' && echo "$full" | grep -qE 'vid01_soc : PASSED +- +[1-9][0-9]* checks, 0 errors'; then evidence=vid01_soc
    elif echo "$full" | grep -qE '[a-z_0-9]+ : PASSED +- +[1-9][0-9]* checks, 0 errors'; then evidence=c_program
    fi
    [ -z "$evidence" ] && { bad=$((bad+1)); line="${line}** NO PASS LINE **"; }
    if [ "$evidence" = c_program ] && [ "$halted" -eq 0 ]; then bad=$((bad+1)); line="${line}[no halt store]"; fi
    if echo "$full" | grep -qE '^ *STALL : no instruction retired'; then bad=$((bad+1)); line="${line}[STALL]"; fi
    if echo "$full" | grep -qE 'SOC-(RESET|OUTPUT)-CHECK FAILED'; then bad=$((bad+1)); line="${line}[SoC checker FAILED]"; fi
    echo "$full" | grep -qE 'SOC-RESET-CHECK PASS - [0-9]+ i_rstn assertions' || { bad=$((bad+1)); line="${line}[no SOC-RESET-CHECK PASS]"; }
    echo "$full" | grep -qE 'SOC-OUTPUT-CHECK PASS - [1-9][0-9]* scans' || { bad=$((bad+1)); line="${line}[no SOC-OUTPUT-CHECK PASS]"; }
    if [ "$name" = SCAN_MODE ] && ! echo "$full" | grep -qF '[SCAN TEST] PASS'; then bad=$((bad+1)); line="${line}[no SCAN TEST PASS]"; fi
    if [ "$name" = SECOND_RESET ] && ! echo "$full" | grep -qE 'SOC-RESET-CHECK PASS - ([3-9]|[1-9][0-9]+) i_rstn assertions, [3-9] complete releases'; then bad=$((bad+1)); line="${line}[extra resets not seen]"; fi
    if [ "$bad" -eq 0 ]; then echo "PASS  $line [$evidence]"; else echo "FAIL  $line"; fi
}

run_one () {
    local name=$1 line kind args budget w dir rc res defs=() wave=+define+NO_WAVE
    line=$(grep -E "^$name\|" "$CASES_FILE") || { echo "FAIL  $name : no such case"; return 0; }
    IFS='|' read -r _ kind args <<<"$line"
    args=${args//@TESTS@/$TESTS}
    dir=$OUT/$name; rm -r -f "$dir"; mkdir -p "$dir"
    w=$(mktemp -d "$WORK/bkf_${name}.XXXXXX")
    if [ "$kind" = S ]; then defs+=(+define+BENCH_SOC=1); budget=${ISA_RUNTIME_CYCLES:-6000000}
    else defs+=(+define+BENCH_C_PROGRAM=1); budget=${C_RUNTIME_CYCLES:-40000000}; fi
    [ "$WAVE" = 1 ] && wave=+define+WAVE
    case "$args" in *SIM_BOOT_ROM_LOADER*) defs+=("+define+SOC_BOOT_ROM_INIT_FILE=\"$TESTS/boot/uart_bootloader/build/uart_bootloader_sim_1b.hex\"") ;; esac
    # shellcheck disable=SC2086
    ( cd "$w" && { setsid timeout --signal=KILL "$CASE_WALL" xrun +xm64bit -sv -unbuffered -top tb_soc \
          "${defs[@]}" -f "$RTL_F" -f "$BENCH_F" \
          $wave +define+ISA_TEST_FROM_MAKEFILE +define+SIM_HEARTBEAT_CYCLES=50000 +define+RUNTIME_CYCLES=$budget \
          $args -timescale 1ns/1ps +access+rcw -l "$w/run.log" >"$w/stdout.log" 2>&1 & wait $!; } )
    rc=$?
    cp "$w/run.log" "$dir/" 2>/dev/null
    cp "$w/uart.txt" "$w/uart0_log.txt" "$dir/" 2>/dev/null
    make_summary "$dir/run.log" "$rc" >"$dir/summary.txt"
    [ "$KEEP" = 1 ] || rm -r -f "$w"
    res=$(judge "$name" "$dir")
    echo "${res%% *}" >"$dir/status"
    printf '%-26s %s\n' "$name" "$res" | tee "$dir/result.txt"
}

mkdir -p "$OUT"
for n in "${names[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 2; done
    run_one "$n" &
done
wait

pass=0; fail=0
echo "=========================================================================="
for n in "${names[@]}"; do
    if [ "$(cat "$OUT/$n/status" 2>/dev/null)" = PASS ]; then pass=$((pass+1))
    else fail=$((fail+1)); cat "$OUT/$n/result.txt" 2>/dev/null || echo "$n  FAIL  no result"; fi
done
echo "  $pass passed, $fail failed (of ${#names[@]})"
echo "=========================================================================="
[ "$fail" -eq 0 ]
