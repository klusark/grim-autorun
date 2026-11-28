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
