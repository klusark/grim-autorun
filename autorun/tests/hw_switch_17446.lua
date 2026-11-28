-- Ticket 17446: the options menu's 3D hardware acceleration switched off and on again (SetHardwareState, what the menu calls).
-- The switch saves and restores the game, and --autorun runs this script again after each restore: HW_STEP carries the phase.
-- Run: SVM_DIR=<build> TS=100 RENDEREVERY=1 sh run_chapter.sh tests/hw_switch_17446.lua 60 --renderer=opengl (and opengl_shaders)
-- PASS: "HW after off, hardware nil", "HW after on, hardware 1", "HW done" (before the fix: Assertion failed: _gameScreen, exit 127)
ar_load(29)
ar_wait_for_control()
hw_frames = function(n)
	local f = 0
	while f < n do
		break_here()
		f = f + 1
	end
end
if not HW_STEP then
	HW_STEP = 1
	ar_log("HW start, hardware " .. tostring(Is3DHardwareEnabled()))
	SetHardwareState(FALSE)
	hw_frames(100000)
elseif HW_STEP == 1 then
	HW_STEP = 2
	ar_log("HW after off, hardware " .. tostring(Is3DHardwareEnabled()) .. " set " .. ar_set_name())
	hw_frames(60)
	SetHardwareState(TRUE)
	hw_frames(100000)
elseif HW_STEP == 2 then
	HW_STEP = 3
	ar_log("HW after on, hardware " .. tostring(Is3DHardwareEnabled()) .. " set " .. ar_set_name())
	hw_frames(60)
	ar_log("HW done")
end
