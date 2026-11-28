-- Act 2 chapter 21: back from Knuttin by the rowboat to Jambalaya town, on foot to the plank diving competition
ar_load(220)
ar_log("=== ACT2 ch21 to pla ===")
ar_wait_for_control()
ar_put_away()
a2_combine(props.bronzehat, props.monkeymug)
ar_log("INV " .. ar_inventory())
ar_do("use", kab.cpt_door)
ar_wait_for(function() return system.currentSet == cpt end, 60000, "Knuttin town")
sleep_for(2000)
ar_wait_for_control()
ar_do("use", cpt.boat)
ar_wait_for(function() return ar_set_name() == "jambalaya map" end, 60000, "the map")
sleep_for(3000)
ar_wait_for_control()
ar_state("on the map")
ar_log("boat at " .. system.currentActor:getpos().x .. "," .. system.currentActor:getpos().z)
-- (the way is planned on the floor of the map and round the trigger strips of the places: the ship's, x -10..0, z -34..-46, would take the
-- boat there; the town's is at the end)
-- (the PS2: no way is found to the town's beach on the grid and the legs of the fallback go into the strip of Casaba's ship, cgs_door, which
-- takes the boat aboard: the way act2_14 came, backwards, by the points it reached)
if AR_PS2 then
	-- (and into the town's strip where it lies on the water: 28 -42 is off it, the walk stopped at 23.8 -52.9)
	local legs = { { -11, -22 }, { -7, -27 }, { -0.5, -31.9 }, { 8.5, -48.6 }, { 32, -47 } }
	local li = 1
	while legs[li] and ar_set_name() == "jambalaya map" do
		a2_boat_to(system.currentActor, legs[li][1], -20, legs[li][2])
		li = li + 1
	end
end
a2_boat_to(system.currentActor, 28, -20, -42)
ar_log("boat " .. system.currentActor:getpos().x .. "," .. system.currentActor:getpos().z)
ar_wait_for(function() return ar_set_name() == "jambalaya town" end, 60000, "town")
sleep_for(3000)
ar_wait_for_control()
ar_state("in town")
ar_checkpoint(221)
