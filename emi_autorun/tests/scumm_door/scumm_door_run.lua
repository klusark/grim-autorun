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
