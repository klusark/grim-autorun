#!/bin/sh
# run_test.sh [ScummVM build dir]: ScummVM bug 11866 (EMI PS2: crash at the SCUMM Bar darts). From a new game to the SCUMM Bar, dare the
# dart players to hit the skull over the door, then the life preserver on the kitchen door; the crash came when the view switched back
# to the front of the bar. PASS when the run reaches "T11866 PASS". Runs the PS2 release (EMI_PS2=1); EMI_PS2= runs the PC one.
EM=/c/Users/Joel/grim_tools/emi_autorun
T=$EM/tests/dart_dare
OUT=$EM/scratch/dart_dare_test
rm -rf "$OUT"; mkdir -p "$OUT"
cat "$EM/ch01_wed.lua" "$T/dare.lua" > "$OUT/dare_run.lua"
cd $EM
EXTRA="emi_poke.lua emi_myst.lua" EMI_PS2=${EMI_PS2-1} NOLOG=60 SVM_DIR=${1:-/home/Joel/scummvm-ps2/build-opt} SAVES=$OUT LOG=dart_dare ./run_emi.sh "$OUT/dare_run.lua" 600 > /dev/null 2>&1
if grep -aq 'T11866 PASS' logs/dart_dare.log; then echo PASS; else echo "FAIL (logs/dart_dare.log)"; grep -a -E 'FAIL|rror|ssert|scummvm exit' logs/dart_dare.log | tail -5; exit 1; fi
