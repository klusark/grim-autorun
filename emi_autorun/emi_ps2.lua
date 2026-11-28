-- The PlayStation 2 release (run_emi.sh EMI_PS2=1 puts this file after emi_lib.lua). What the PS2 game does differently from the PC one,
-- done the way a player does it with the pad's keys.
AR_PS2 = TRUE

-- No script runs while a PS2 movie plays (the engine holds them all), so the skipper cannot hold Escape as it does on the PC: with this
-- global set the engine stops the movie as the player's Escape does (grim-tools.patch). AR_NO_SKIP or AR_REAL: the movies play.
if not AR_NO_SKIP and not AR_REAL then
	AR_PS2_SKIP_MOVIES = TRUE
end

-- A menu pauses every task there is (game_pauser:pause, pause_scripts), the autorun's too, and no task can be woken from Lua
-- (unpause_script does not undo pause_scripts). A task started after the pause runs: the wrapper starts the menu driver then.
if not AR_PS2_PAUSE_OLD then
	AR_PS2_PAUSE_OLD = game_pauser.pause
	game_pauser.pause = function(self, on, a3, a4, a5)
		AR_PS2_PAUSE_OLD(self, on, a3, a4, a5)
		if on and not find_script(ar_ps2_menu_driver) then
			start_script(ar_ps2_menu_driver)
		end
	end
end

-- The save menu of the boot (cdt.enter_menu: SAVELOAD_MENU_SAVE_MODE) asks for the slot the game will save in: an empty one is chosen
-- (glob.MY_SAVE_GAME) and the game goes on; a slot with a game in it would load that game instead.
ar_ps2_slot_empty = function()
	local item = saveload_menu.menu.items[saveload_menu.menu.cur_item]
	return item and item.empty ~= NOT_EMPTY and item.txtprops.x and not item.txtprops.disabled
end

ar_ps2_save_menu = function()
	local tries = 0
	while not ar_ps2_slot_empty() and tries < 20 do
		ar_press_key(ar_real_key("TURN_RIGHT"))
		break_here()
		if not ar_ps2_slot_empty() then
			ar_press_key(ar_real_key("MOVE_BACKWARD"))
			break_here()
		end
		tries = tries + 1
	end
	ar_log("ps2: the save slot of the boot: " .. tostring(saveload_menu.menu.cur_item))
	ar_press_key(ar_real_key("DIALOG_CHOOSE"))
end

ar_ps2_menu_driver = function()
	local frames = 0
	while game_pauser.is_paused and frames < 3600 do
		if saveload_menu and saveload_menu.is_active and saveload_menu.is_valid and system.buttonHandler == saveload_menu then
			if saveload_menu.mode == SAVELOAD_MENU_SAVE_MODE and cdt and system.currentSet == cdt then
				sleep_for(300)
				ar_ps2_save_menu()
				sleep_for(300)
			end
		end
		break_here()
		frames = frames + 1
	end
end

-- The title waits for Start (cdt.press_start, "Press Start"): Return is the PC keyboard's Start (cdt.start_buttonHandler)
ar_ps2_title = function()
	return cdt and system.buttonHandler == cdt.start_buttonHandler and not cdt.ignore_start
end

ar_ps2_boot = function()
	if AR_LOADED or not system.currentSet or system.currentSet ~= cdt then
		return
	end
	ar_wait_for(ar_ps2_title, 120000, "the PS2 title (Press Start)")
	ar_log("ps2: Start at the title")
	ar_press_key(RETURNKEY)
	-- (the save menu, then the opening credits, also in cdt; the game begins in another set)
	ar_wait_for(ar_ps2_out_of_title, 600000, "the game to begin after the title")
	ar_ps2_tank_controls()
end

-- The PS2 game starts in camera-relative movement (MarioControl: the keys walk toward the screen's directions); the library steers
-- the PC way, turn and walk forward. Ctrl+M is the game's own key for the other mode (HOTKEY_MOVEMENT_MODE, CommonButtonHandler).
ar_ps2_tank_controls = function()
	if not MarioControl then
		return
	end
	ar_wait_for_control()
	-- (SampleButtonHandler ignores every key while a set is switching: set_switching lasts until the new set's enter is done)
	ar_wait_for(ar_ps2_not_switching, 120000, "the set switch to end (Ctrl+M)")
	AR_HELD[CONTROLKEY] = TRUE
	ar_press_key(HOTKEY_MOVEMENT_MODE)
	AR_HELD[CONTROLKEY] = nil
	ar_log("ps2: Ctrl+M, character-relative movement: MarioControl " .. tostring(MarioControl))
end

ar_ps2_not_switching = function()
	return not set_switching and cutSceneLevel <= 0
end

-- (cdt, then the set "blank" while the first island's resources load)
ar_ps2_out_of_title = function()
	local set = system.currentSet
	return set and set ~= cdt and set.setFile and strlower(set.setFile) ~= "blank.set"
end
ar_ps2_boot()

-- (what the keys see when a check fails: the PS2 handlers drop keys in more states than the PC ones)
-- (the libraries are loaded again at each act, ar_fail and ar_steer made anew: the wrappers wrap whatever is there now, once)
if ar_fail ~= AR_PS2_FAIL then
	AR_PS2_FAIL_OLD = ar_fail
	AR_PS2_FAIL = function(msg)
		local p = manny:getpos()
		ar_log("ps2 at the failure: set_switching " .. tostring(set_switching) .. " cut " .. tostring(cutSceneLevel) .. " MarioControl " .. tostring(MarioControl) .. " handler normal " .. tostring(ar_handler_normal()) .. " handler " .. tostring(system.buttonHandler) .. " yaw " .. tostring(manny:getrot().y) .. " turning " .. tostring(manny:is_turning()) .. " held left " .. tostring(AR_HELD[ar_real_key("TURN_LEFT")]) .. " right " .. tostring(AR_HELD[ar_real_key("TURN_RIGHT")]) .. " analog " .. tostring(system_prefs.cfg.analog_mode) .. " config " .. tostring(system_prefs.cfg.controller_config))
		local ho, hv = next(hotlist or { }, nil)
		while ho do
			ar_log("ps2 offered at the failure: " .. tostring(ho.name) .. " " .. tostring(hv))
			ho, hv = next(hotlist, ho)
		end
		local vis = GetVisibleThings()
		local va, vv = next(vis or { }, nil)
		local vs = "ps2 visible at the failure:"
		while va do
			local po = parent_object[va]
			vs = vs .. " " .. tostring(po and po.name or va)
			va, vv = next(vis, va)
		end
		ar_log(vs)
		va, vv = next(vis or { }, nil)
		while va do
			local po = parent_object[va]
			if po and po.name == "/txtall042/cologne" then
				local a = { }
				a.x, a.y, a.z = GetActorWorldPos(system.currentActor.hActor)
				local b = { }
				b.x, b.y, b.z = GetActorWorldPos(va)
				ar_log("ps2 cologne in visible: touchable " .. tostring(po.touchable) .. " range " .. tostring(po.range) .. " prox " .. tostring(point2_prox_lite(b, a)) .. " same as props " .. tostring(po == props.cologne) .. " state " .. tostring(po.state))
			end
			va, vv = next(vis, va)
		end
		ar_log("ps2 nofocus " .. tostring(system.nofocus) .. " focuschange " .. tostring(focuschange) .. " TrackGuybrush " .. tostring(find_script(TrackGuybrush)) .. " forced " .. tostring(next(forced_hotlist or { }, nil)))
		if not system.nofocus then
			Build_Hotlist()
			local h2, v2 = next(hotlist or { }, nil)
			while h2 do
				ar_log("ps2 offered after Build_Hotlist: " .. tostring(h2.name) .. " " .. tostring(v2))
				h2, v2 = next(hotlist, h2)
			end
		end
		local so = sentence_lines and sentence_lines._order
		local sl = "ps2 sentence_line_active " .. tostring(sentence_line_active) .. " numitems " .. tostring(so and so.numitems) .. " hotlist_max " .. tostring(hotlist_max) .. " key " .. tostring(ar_real_key("CHANGE_HOT_UP")) .. ":"
		local si = 0
		while so and si <= (so.numitems or 0) do
			sl = sl .. " " .. tostring(so[si] and so[si].name)
			si = si + 1
		end
		ar_log(sl)
		ar_log("ps2 hot_object " .. tostring(hot_object and hot_object.name) .. " setup " .. tostring(system.currentSet and system.currentSet:current_setup()))
		local k, a = next(system.actorTable, nil)
		while k do
			if type(a) == "table" and a ~= manny and a.hActor and a.getpos then
				local q = a:getpos()
				if q and q.x and abs(q.x - p.x) < 3 and abs(q.z - p.z) < 3 then
					ar_log("ps2 near the failure: " .. tostring(a.name) .. format(" at %.2f %.2f %.2f", q.x, q.y, q.z))
				end
			end
			k, a = next(system.actorTable, k)
		end
		return AR_PS2_FAIL_OLD(msg)
	end
	ar_fail = AR_PS2_FAIL
end

-- Guybrush turns at 1000 degrees a second on the PS2 (GUYBRUSH_GAME_TURN_RATE; the PC's 85): a frame of the turn key is some 17 degrees
-- at 60 frames a second, and the steering, which learns the step only from steps under 2.5 times the one it knows (3 to begin with),
-- swung across the heading for ever. The first frame of a press turns only a degree or so, which pulls the learned step down again:
-- it is kept at a frame's turn at least (1000 degrees a second: as many degrees as the frame has milliseconds). SIMFPS=180 makes the
-- steps finer (5.6 degrees); ch01-06 pass at 60 too, twice as fast.
-- A third of a frame's turn: the steering stops within 1.6 steps (9.1 degrees at 60 frames a second), just more than half a frame's
-- turn (8.5), so it cannot swing past the heading, and less than the 15 degrees the planner's follower wants before it walks to a
-- crossing (with a whole frame's turn, 26.7, the steering was done at 16.9 degrees and the follower waited for it: Guybrush stood in
-- Lucre town, ch16; with half a frame's, 13.3, a walk drifted 30 cm off its line into the plank diving door of the Jambalaya map).
AR_TURN_STEP = system.frameTime * 0.34
if ar_steer ~= AR_PS2_STEER then
	AR_PS2_STEER_OLD = ar_steer
	AR_PS2_STEER = function(x, y, z, thr)
		-- (fixed, not a floor: the steering's own estimate grows from the real steps, which pass its test of under 2.5 times the one it
		-- knows, back to a whole frame's turn)
		AR_TURN_STEP = system.frameTime * 0.34
		return AR_PS2_STEER_OLD(x, y, z, thr)
	end
	ar_steer = AR_PS2_STEER
end

-- (trace tasks of earlier test builds that checkpoints carry)
if AR_PS2_FOCUS_TASK then
	stop_script(AR_PS2_FOCUS_TASK)
	AR_PS2_FOCUS_TASK = nil
end
if AR_PS2_NEAR_TASK then
	stop_script(AR_PS2_NEAR_TASK)
	AR_PS2_NEAR_TASK = nil
end
if AR_PS2_ULG_TASK then
	stop_script(AR_PS2_ULG_TASK)
	AR_PS2_ULG_TASK = nil
end
if AR_PS2_FLY_OLD and Actor.flyto == AR_PS2_FLY then
	Actor.flyto = AR_PS2_FLY_OLD
end
if AR_PS2_WFC2_OLD and wait_for_chore == AR_PS2_WFC2 then
	wait_for_chore = AR_PS2_WFC2_OLD
end
if AR_PS2_FLUME_TASK then
	stop_script(AR_PS2_FLUME_TASK)
	AR_PS2_FLUME_TASK = nil
end
if AR_PS2_CH_OLD and Actor.collisionHandler == AR_PS2_CH then
	Actor.collisionHandler = AR_PS2_CH_OLD
end
