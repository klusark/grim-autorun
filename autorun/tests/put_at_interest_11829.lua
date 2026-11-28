-- Ticket 11829: PutActorAtInterest (the Home key) and PutActorAt at ha's interest point (6.82 3.05 0.33), outside every active walk sector.
-- The original clamps it edge by edge (WalkPlane_ClosestPoint 0x4a6b30) to 6.85 2.83, in lo_door_trigger; master put him at 6.82 2.81 (no hot sector)
-- for PutActorAtInterest and inside the elevator (6.99 3.18) for PutActorAt. Run: SVM_DIR=<build> TS=100 sh run_chapter.sh tests/put_at_interest_11829.lua 200;
-- the original: TESTFILE=$PWD/tests/put_at_interest_11829.lua sh orig_launch_run.sh 150 <log>. PASS: the three put lines say 7.10 3.15 lo_door, 6.85 2.83 lo_door_trigger, 6.85 2.83 lo_door_trigger
-- the new game starts here, once the intro is over: the save the other runs start from
ar_wait_for_control()
-- (100% modes: the game's menus, once)
if AR_FULL then
	ar_extra_run("menus", ar_menu_tour)
end

if system.currentSet == mo then
	-- the cards on the desk, and a card from them punched at the hole punch in the hallway: chapter 4 needs the punched card,
	-- and Manny is in both rooms now anyway
	ar_log("step: the cards")
	ar_do("pickUp", mo.cards)
	ar_check(ar_has(mo.cards), "Manny has the cards")
	ar_log("step: office to hallway")
	ar_go(mo.ha_door, ha)
end

if system.currentSet == ha then
	ar_log("step: punch a card")
	ar_do("use", ha.hole_punch, mo.cards)
	ar_check(ar_has(mo.one_card), "Manny has a card")
	ar_check(mo.one_card.punched, "the card is punched")
end
-- TEMPORARY: ticket 11829, Home (put_at_interest) back to the elevator in ha
AR_SAYING = TRUE
el_log = function(what)
	local p = manny:getpos()
	local hid, hname = manny:find_sector_type(HOT)
	ar_log("EL " .. what .. ": " .. tostring(system.currentSet.setFile) .. " cut " .. tostring(cutSceneLevel) .. " sentence " .. tostring(find_script(Sentence)) .. " walking " .. tostring(manny:is_moving()) .. " at " .. format("%.2f %.2f", p.x, p.y) .. " hot " .. tostring(hname) .. " ga open " .. tostring(ha.ga_door:is_open()) .. " choring " .. tostring(ha.ga_door.interest_actor:is_choring()) .. " lo open " .. tostring(ha.lo_door:is_open()) .. " choring " .. tostring(ha.lo_door.interest_actor:is_choring()))
end
el_log("start")
SetActorPos = SetActorPos or PutActorAt
PutActorAt(manny.hActor, 7.1, 3.15, 0)
break_here()
el_log("put inside the elevator floor 7.10 3.15")
PutActorAt(manny.hActor, 6.823565, 3.048805, 0.332061)
break_here()
el_log("put at the interest point itself")
PutActorAt(manny.hActor, 7.12497997, 0.899999976, 0)
break_here()
PutActorAtInterest(manny.hActor)
el_log("PutActorAtInterest")
local f = 0
while f < 240 do
	break_here()
	if mod(f, 15) == 0 then
		el_log("frame " .. f)
	end
	f = f + 1
end
