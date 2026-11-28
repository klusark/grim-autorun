-- tests/kombat: KT_N fights of Monkey Kombat in the jungle, Guybrush at level KT_PL against a monkey of level KT_ML. The jungle is
-- reached as act3_08 reaches it (the map's monkey catches Guybrush on the way across the map); each fight is begun by the game's own
-- mk:start_fight, as MImonkey.use begins one, with an exit function: mk.free then leaves the monkey where it is for the next fight
-- instead of running it away. The level is set back before each fight (a win raises it).
ar_log("=== KT kombat fights ===")
ar_wait_for_control()
A3_STAY_JUN = TRUE
local n = 0
while ar_set_name() ~= A3_SET_JUN and n < 8 do
	n = n + 1
	a3_to_map()
	if ar_set_name() ~= A3_SET_JUN then
		if mod(n, 2) == 1 then
			a3_goto("monkey town")
		else
			a3_goto("monkey head")
		end
	end
end
A3_STAY_JUN = nil
ar_check(ar_set_name() == A3_SET_JUN, "in the jungle")
ar_try_wait(function() return jun and jun.MImonkey_obj and cutSceneLevel == 0 end, 15000)
ar_wait_for_control()
kt_exit = function()
end
local bot = start_script(a3_kombat_bot)
KT_WINS = 0
local i = 0
while i < KT_N do
	i = i + 1
	ar_wait_for_control()
	glob.monkey_kombat_level = KT_PL
	stop_script(MImonkey.run_around)
	MImonkey:stop_moving()
	dofile("monkey_kombat2.lua")
	MImonkey.collision_handler = nil
	KT_RESULT = nil
	mk:start_fight(MImonkey, KT_ML, 1, kt_exit)
	ar_wait_for(function() return mk == nil end, 900000, "the fight to end")
	ar_try_wait(function() return KT_RESULT end, 5000)
	ar_wait_for_control()
	if KT_RESULT == "win" then
		KT_WINS = KT_WINS + 1
	end
	ar_log("KT fight " .. i .. " " .. tostring(KT_RESULT) .. ", won " .. KT_WINS .. " of " .. i)
end
stop_script(bot)
ar_log("KT done: won " .. KT_WINS .. " of " .. KT_N)
