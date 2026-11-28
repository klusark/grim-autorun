-- ScummVM #11820: Guybrush going in the SCUMM Bar door from Melee town (mel.scu_door, a left door: opendoor_l, turn_left 20,
-- walk_forward 1.4 s, the door closes). SD lines every frame from the use until the set changes: Guybrush's position, yaw, the door's yaw.
SD_ON = nil
sd_watch = function()
	local f = 0
	while 1 do
		if SD_ON then
			if system.currentSet ~= mel then
				ar_log("SD set changed at frame " .. f)
				SD_ON = nil
			else
				local p = guybrush:getpos()
				local r = guybrush:getrot()
				local d = mel.scu_door.doorAct:getrot()
				ar_log(format("SD %d %.4f %.4f %.4f yaw %.2f door %.2f moving %s", f, p.x, p.y, p.z, r.y, d.y, tostring(guybrush:is_moving())))
				f = f + 1
			end
		end
		break_here()
	end
end
start_script(sd_watch)
AR_CONTINUE = TRUE
ar_in_mdo = function() return ar_set_name() ~= "wedding ship" and cutSceneLevel == 0 end
ar_wait_for_control()
ar_do("use", wed.brazier)
ar_do("pickUp", wed.coalpile)
ar_do("use", wed.cannon, props.hotcoal)
ar_wait_for(ar_in_mdo, 60000, "set mdo")
ar_wait_for_control()
ar_walk_to(52, 0, -46)
ar_wait_for_control()
if system.currentSet == gme then
	ar_do("use", gme.mem_door)
	ar_wait_for_control()
end
ar_do("use", mem.mel_door)
ar_wait_for_control()
ar_check(ar_set_name() == "melee town", "in Melee town")
SD_ON = TRUE
ar_do("use", mel.lua_door)
ar_wait_for_control()
SD_ON = nil
ar_check(ar_set_name() == "SCUMM Bar", "in the SCUMM bar")
ar_log("SD done")
