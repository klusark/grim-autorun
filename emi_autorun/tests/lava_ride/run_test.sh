#!/bin/sh
# run_test.sh <puzzle> <boats> [ScummVM build dir]: the lava ride for the milk bottle with one of its four set-ups (puzzle 1: the bottle
# at node 9, 2: at node 12; boats 1 or 2: flume.generateN's two sets of empty boats), forced by force.lua. Plays a new game from the
# game's Act 3 jump (act3_01) through act3_04 (the church: the rides until the bottle), with every boat watched (trace.lua).
# FIELD=1: then the second ride too, to the ledge in the lava field (act3_12 up to the end of its ride), with glob.rock_lava set as
# act3_11's rocks set it, and the same set-up of boats.
# FROM=303 (the original only): from that checkpoint of the original's last run (orig/grim303.gsv, the end of act3_03) instead of a new
# game, so that only the rides are played.
# SIMTIME=n: the original's frame time in ms (17 by default).
# On the original Monkey4.exe by default; SVM=1 runs ScummVM (the build dir, default ~/scummvm/build-opt), EMI_PS2=1 the PS2 release in it
# (default build ~/scummvm-ps2/build-opt); LABEL=x goes into the log's name (one per build).
# PASS when the bottle is taken on the first ride (and the ledge reached on the first ride); RIDES=n allows n rides each.
EM=/c/Users/Joel/grim_tools/emi_autorun
T=$EM/tests/lava_ride
P=${1:-2}; S=${2:-1}
TAG=p${P}s${S}${FIELD:+_field}${FROM:+_from$FROM}${SIMTIME:+_st$SIMTIME}${SVM:+_svm}${EMI_PS2:+_ps2}${LABEL:+_$LABEL}
OUT=$EM/scratch/lava_ride_$TAG
mkdir -p "$OUT"
{
	# (the original brings back the saved task with a save: the first F11, at the boot set, loads it; the second runs this script again)
	[ -n "$FROM" ] && echo "if system.currentSet and system.currentSet.setFile and strlower(system.currentSet.setFile) == \"cdt.set\" then ar_load($FROM) end"
	echo "AR_CONTINUE = TRUE"
	echo "AR_TIMEOUT = 36000000"
	echo "LR_PUZZLE = $P"
	echo "LR_SUB = $S"
	# (the PS2's own sectors, and its library after each emi_lib, as run_single.sh puts them)
	for l in generated/emi_nav_planner.lua emi_nav_data${EMI_PS2:+_ps2}.lua emi_nav.lua emi_lib.lua ${EMI_PS2:+emi_ps2.lua} emi_poke.lua emi_myst.lua act3_lib.lua emi_ribbon.lua; do echo "ar_log(\"=== lib $l ===\")"; cat "$EM/$l"; echo; done
	cat "$T/force.lua" "$T/trace.lua"; echo
	CH="01 02 03 04"; [ -n "$FROM" ] && CH=04
	for n in $CH; do f=$(ls $EM/act3_${n}_*.lua); echo "ar_log(\"=== file $(basename $f) ===\")"; cat "$f"; echo; done
	if [ -n "$FIELD" ]; then
		echo 'ar_log("=== the second ride ===")'
		echo 'glob.rock_lava = TRUE'
		sed -n '1,/the ride ended in the lava field/p' "$EM/act3_12_weeds.lua"
		echo
	fi
	echo 'ar_log("LR done")'
} > "$OUT/lava_ride_$TAG.lua"
python "$EM/emi_nav_gen.py" "$EM/generated/emi_nav_planner.lua" || exit 1
cd $EM
if [ -z "$SVM" ]; then
	RESUME=$FROM LOG=lava_ride_$TAG NOLOG=200 ./run_orig.sh "$OUT/lava_ride_$TAG.lua" ${LIMIT:-1500} > /dev/null 2>&1
else
	NOLOG=120 SVM_DIR=${3:-$([ -n "$EMI_PS2" ] && echo /home/Joel/scummvm-ps2/build-opt || echo /home/Joel/scummvm/build-opt)} SAVES=$OUT LOG=lava_ride_$TAG ./run_emi.sh "$OUT/lava_ride_$TAG.lua" ${LIMIT:-1500} > /dev/null 2>&1
fi
L=logs/lava_ride_$TAG.log
gen=$(grep -a -o "GENERATING PUZZLE [0-9.]*" $L | sort -u | tr '\n' ' ')
rides=$(grep -a -c "AUTORUN RIDING puzzle" $L)
hot=$(grep -a -c "AUTORUN bottle is hot" $L)
frides=$(grep -a -c "AUTORUN RIDING to the lava field" $L)
echo "$TAG: ${gen}bottle rides $rides, bottle hot $hot${FIELD:+, field rides $frides}, $(grep -a -o 'RESULT [A-Z]*' $L | tail -1)"
[ "$gen" = "GENERATING PUZZLE $P.$S " ] || { echo "FAIL: the puzzle was not $P.$S"; exit 1; }
ok=1
[ "$hot" -ge 1 ] && [ "$rides" -le "${RIDES:-1}" ] && grep -a -q "AUTORUN PASS the milk bottle" $L || ok=
if [ -n "$FIELD" ]; then
	[ "$frides" -le "${RIDES:-1}" ] && grep -a -q "AUTORUN PASS the ride ended in the lava field" $L || ok=
fi
grep -a -q "AUTORUN LR done" $L || ok=
[ -n "$ok" ] && { echo PASS; exit 0; }
echo "FAIL ($L)"; exit 1
