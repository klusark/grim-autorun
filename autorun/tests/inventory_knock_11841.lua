-- Ticket 11841: the inventory opened while Manny walks to Glottis' locked garage door to knock (a new game, chapter 1's way to the garage).
-- The original locks up too (suit_inv with cutSceneLevel 1); ScummVM's _controls.lua.patchr ignores the inventory key and the hotkeys while a Sentence runs.
-- Run: SVM_DIR=<build> TS=100 sh run_chapter.sh tests/inventory_knock_11841.lua 200 (KN_FRAMES: frames into the walk before the key, 20/60/100)
-- PASS: the last KN line has dlg 1 (Glottis' dialog), FAIL: set suit_inv.set cut 1
KN_FRAMES = KN_FRAMES or 60
ar_log("start in " .. ar_set_name())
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
	ar_log("step: hallway to garage")
	ar_go(ha.ga_door, ga)
end

if system.currentSet ~= ga then
	ar_log("FAIL not in the garage: " .. ar_set_name())
	ar_finish()
end

-- TEMPORARY: ticket 11841, the inventory opened while Manny walks to Glottis' door to knock
k_log = function(what)
	ar_log("KN " .. what .. ": set " .. tostring(system.currentSet and system.currentSet.setFile) .. " cut " .. tostring(cutSceneLevel) .. " handler " .. tostring(system.buttonHandler == SampleButtonHandler) .. " inv " .. tostring(system.buttonHandler == suitInventoryButtonHandler) .. " sentence " .. tostring(find_script(Sentence)) .. " dlg " .. tostring(system.buttonHandler == gl1) .. " at " .. format("%.2f %.2f", manny:getpos().x, manny:getpos().y))
end
AR_SAYING = TRUE
ar_walk_to(2.3, 8.2, 0)
k_log("start")
start_script(Sentence, "walkOut", ga.gs_door)
local f = 0
while f < KN_FRAMES do
	break_here()
	f = f + 1
end
k_log("before the inventory key")
ar_press("inventory")
f = 0
while f < 1200 do
	break_here()
	if mod(f, 60) == 0 then
		k_log("frame " .. f)
	end
	if f == 300 and system.buttonHandler == suitInventoryButtonHandler then
		k_log("closing the inventory")
		ar_press("inventory")
	end
	f = f + 1
end
k_log("end")
