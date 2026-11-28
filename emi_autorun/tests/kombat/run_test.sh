#!/bin/sh
# run_test.sh <Guybrush's level> <monkey's level> <fights> [ScummVM build dir]: Monkey Kombat in the jungle, the bot's choice of stances
# (act3_lib.lua a3k_*) against the game's monkey, fight after fight at the same levels (fights.lua), every move of the monkey logged
# with the chances the bot's model gives for it (watch.lua). On the original Monkey4.exe from its checkpoint 307 (orig/grim307.gsv, the
# end of act3_07: Kombat learnt; FROM=n another); SVM=1 in ScummVM from saves_single/grim307.gsv, EMI_PS2=1 the PS2 release in it
# (from saves_single_ps2full/grim307.gsv.ps2, the ps2 branch's build). OLD=1: the bot's choice before
# 2026-11-28 (old_choice.lua). Prints the fights won and check.py's comparison of the monkey's moves with the model; PASS when the
# model holds (no move of a kind it gave no chance, chi-square within p = 0.001).
EM=/c/Users/Joel/grim_tools/emi_autorun
T=$EM/tests/kombat
PL=${1:-2}; ML=${2:-3}; N=${3:-10}; FROM=${FROM:-307}
TAG=p${PL}m${ML}${OLD:+_old}${SVM:+_svm}${EMI_PS2:+_ps2}
OUT=$EM/scratch/kombat_$TAG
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
	echo "KT_PL = $PL"
	echo "KT_ML = $ML"
	echo "KT_N = $N"
	for l in generated/emi_nav_planner.lua emi_nav_data${EMI_PS2:+_ps2}.lua emi_nav.lua emi_lib.lua ${EMI_PS2:+emi_ps2.lua} emi_poke.lua emi_myst.lua act3_lib.lua emi_ribbon.lua; do echo "ar_log(\"=== lib $l ===\")"; cat "$EM/$l"; echo; done
	[ -n "$OLD" ] && cat "$T/old_choice.lua"
	cat "$T/watch.lua" "$T/fights.lua"; echo
	echo 'ar_log("KT end")'
} > "$OUT/kombat_$TAG.lua"
python "$EM/emi_nav_gen.py" "$EM/generated/emi_nav_planner.lua" || exit 1
cd $EM
if [ -z "$SVM" ]; then
	RESUME=$FROM LOG=kombat_$TAG NOLOG=300 ./run_orig.sh "$OUT/kombat_$TAG.lua" ${LIMIT:-3600} > /dev/null 2>&1
else
	if [ -n "$EMI_PS2" ]; then
		cp "$EM/saves_single_ps2full/grim$FROM.gsv.ps2" "$OUT/" 2>/dev/null
	else
		cp "$EM/saves_single/grim$FROM.gsv" "$OUT/" 2>/dev/null
	fi
	NOLOG=300 SVM_DIR=${4:-/home/Joel/scummvm-ps2/build-opt} SAVES=$OUT LOG=kombat_$TAG ./run_emi.sh "$OUT/kombat_$TAG.lua" ${LIMIT:-3600} > /dev/null 2>&1
fi
L=logs/kombat_$TAG.log
echo "$TAG: $(grep -a -o 'KT done: .*' $L | tail -1 | tr -d '\r')"
python "$T/check.py" $L && { echo PASS; exit 0; }
echo "FAIL ($L)"; exit 1
