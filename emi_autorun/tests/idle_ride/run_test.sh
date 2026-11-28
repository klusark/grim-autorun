#!/bin/sh
# run_test.sh [ScummVM build dir]: the second lava ride (act3_12) begun while Guybrush idles, then out of the lava field and across the
# map to Monkey Town (act3_06's first walk). The PS2 whole run of 2026-11-28 died there: the talk key went through idle_buttonHandler
# without ending the idle, the ride kept the idle handler (flume.savehandler), the idle ended after the ride (idle_save_handler nil), and
# lav.exit's flume:exit put the idle handler back with nothing behind it: the walk's first key on the map called nil
# ("call expression not a function" in idle_buttonHandler). emi_lib.lua ends the idle with the turn key before such a key (ar_end_idle,
# from ar_gaze_at and ar_press_key).
# idle.lua waits at the priest until Guybrush idles (TIME_TO_IDLE) and logs the button handler; after.lua is the walk and the checks.
# From checkpoint 311 (the start of act3_12): on the original Monkey4.exe from orig/grim311.gsv by default; SVM=1 in ScummVM from
# saves_single/grim311.gsv, EMI_PS2=1 the PS2 release in it (from saves_single_ps2new/grim311.gsv.ps2); both in the ps2 branch's build by
# default (the autorun build of Nov 24 does not load these checkpoints). On the PC the bot walks up to the priest, and that key ends the
# idle by itself, so the bug is not reached there.
# NOFIX=1: without emi_lib's fix (the library's own ar_press_key, and ar_end_idle doing nothing), to see the test fail.
# PASS when Guybrush idled before the talk and Monkey Town is reached with a handler behind the idle one. (With the fix the talk ends
# the idle first and the ride keeps the game's handler; NOFIX=1 shows "flume.savehandler is the idle handler: 1" and dies on the map.)
EM=/c/Users/Joel/grim_tools/emi_autorun
T=$EM/tests/idle_ride
FROM=311
TAG=idle_ride${NOFIX:+_nofix}${SVM:+_svm}${EMI_PS2:+_ps2}
OUT=$EM/scratch/$TAG
mkdir -p "$OUT"
{
	# (the original brings back the saved task with a save: the first F11, at the boot set, loads it; the second runs this script again)
	if [ -z "$SVM" ]; then
		echo "if system.currentSet and system.currentSet.setFile and strlower(system.currentSet.setFile) == \"cdt.set\" then ar_load($FROM) end"
	else
		echo "ar_load($FROM)"
	fi
	echo "AR_CONTINUE = TRUE"
	echo "AR_TIMEOUT = 36000000"
	echo "stop_script(ar_watchdog)"
	echo "AR_WATCH_TASK = start_script(ar_watchdog)"
	for l in generated/emi_nav_planner.lua emi_nav_data${EMI_PS2:+_ps2}.lua emi_nav.lua emi_lib.lua ${EMI_PS2:+emi_ps2.lua} emi_poke.lua emi_myst.lua act3_lib.lua emi_ribbon.lua; do echo "ar_log(\"=== lib $l ===\")"; cat "$EM/$l"; echo; done
	[ -n "$NOFIX" ] && echo "ar_press_key = AR_PK_LIB" && echo "ar_end_idle = function() end"
	cat "$T/idle.lua"; echo
	echo 'ar_log("=== file act3_12_weeds.lua ===")'
	cat "$EM/act3_12_weeds.lua"; echo
	cat "$T/after.lua"; echo
} > "$OUT/$TAG.lua"
python "$EM/emi_nav_gen.py" "$EM/generated/emi_nav_planner.lua" || exit 1
cd $EM
if [ -z "$SVM" ]; then
	RESUME=$FROM LOG=$TAG NOLOG=300 ./run_orig.sh "$OUT/$TAG.lua" ${LIMIT:-1800} > /dev/null 2>&1
else
	if [ -n "$EMI_PS2" ]; then
		cp "$EM/saves_single_ps2new/grim$FROM.gsv.ps2" "$OUT/" 2>/dev/null
	else
		cp "$EM/saves_single/grim$FROM.gsv" "$OUT/" 2>/dev/null
	fi
	NOLOG=120 SVM_DIR=${1:-/home/Joel/scummvm-ps2/build-opt} SAVES=$OUT LOG=$TAG ./run_emi.sh "$OUT/$TAG.lua" ${LIMIT:-1800} > /dev/null 2>&1
fi
L=logs/$TAG.log
grep -a "IR \|idle: ended" $L | sed 's/^Debug: AUTORUN //' | tr -d '\r'
ok=1
grep -a -q "AUTORUN IR idle before the priest's talk: 1" $L || { echo "Guybrush did not idle before the talk"; ok=; }
grep -a -q "AUTORUN IR end" $L || ok=
grep -a -q "AUTORUN RESULT FAILED" $L && ok=
[ -n "$ok" ] && { echo PASS; exit 0; }
echo "FAIL ($L)"; exit 1
