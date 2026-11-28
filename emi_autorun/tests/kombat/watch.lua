-- tests/kombat: every move of the monkey as the game makes it, with the chances a3k_monkey_dist (act3_lib.lua) gives for its kinds (a
-- stance that beats Guybrush's, one that loses to it, a draw, a foul) and the kind it was; each fight's levels, meters, the monkey's
-- knowledge table (row: from, column: to) and its result. Lines "KT ...". A move begins when mk.choose_monkey_move counts the round and
-- ends when Guybrush's turn comes (mk.monkey_turn off) or the fight ends.
if kt_watch then
	local h = find_script(kt_watch)
	while h do
		stop_script(h)
		h = find_script(kt_watch)
	end
end
kt_kinds = function(m, g)
	local d = a3k_monkey_dist(m, g)
	local hit = 0
	local lose = 0
	local x = 1
	while x <= 5 do
		if x ~= g then
			if a3k_beats(x, g) then
				hit = hit + d[x]
			else
				lose = lose + d[x]
			end
		end
		x = x + 1
	end
	return hit, lose, d[g], d[0]
end
kt_know = function()
	local s = ""
	local a = 1
	while a <= 5 do
		local b = 1
		while b <= 5 do
			if mk.monkey_knowledge[a][b] then
				s = s .. "1"
			else
				s = s .. "0"
			end
			b = b + 1
		end
		s = s .. " "
		a = a + 1
	end
	return s
end
kt_outcome = function(p, gh, mh, stalls)
	local kind = "none"
	if stalls and stalls > p.st then
		kind = "draw"
	elseif gh < p.hg - 0.01 then
		kind = "beats"
	elseif abs(mh - (p.hm - 1.5)) < 0.01 then
		kind = "foul"
	elseif mh < p.hm - 0.01 then
		kind = "loses"
	end
	-- (no %s: ScummVM's format drops the last character of a string argument)
	ar_log("KT was " .. kind .. format(" (meters %.1f / %.1f -> %.1f / %.1f)", p.hg, p.hm, gh, mh))
end
kt_watch = function()
	local know = nil
	local round = nil
	local pending = nil
	local lhg = 0
	local lhm = 0
	while TRUE do
		if mk and mk.monkey_knowledge and mk.guybrush_meter and mk.current_monkey_stance and mk.monkey_maxHP and mk.monkey_maxHP > 0 then
			if know ~= mk.monkey_knowledge then
				know = mk.monkey_knowledge
				round = mk.round
				pending = nil
				ar_log(format("KT fight: monkey level %d, Guybrush level %d, meters %.1f / %.1f, stances %d / %d, knows ", mk.level, glob.monkey_kombat_level, mk.guybrush_health, mk.monkey_health, mk.current_guybrush_stance, mk.current_monkey_stance) .. kt_know())
			end
			if mk.round ~= round then
				round = mk.round
				pending = { m = mk.current_monkey_stance, g = mk.current_guybrush_stance, hg = mk.guybrush_health, hm = mk.monkey_health, st = mk.monkey_stalls }
				local h, l, d, f = kt_kinds(pending.m, pending.g)
				ar_log(format("KT monkey %d vs %d: beats %.4f loses %.4f draw %.4f foul %.4f", pending.m, pending.g, h, l, d, f))
			elseif pending and (not mk.monkey_turn or mk.quitting) then
				kt_outcome(pending, mk.guybrush_health, mk.monkey_health, mk.monkey_stalls)
				pending = nil
			end
			lhg = mk.guybrush_health
			lhm = mk.monkey_health
		elseif know and not mk then
			if pending then
				kt_outcome(pending, lhg, lhm, nil)
				pending = nil
			end
			if lhm <= 0 then
				KT_RESULT = "win"
			else
				KT_RESULT = "lose"
			end
			ar_log("KT result " .. KT_RESULT .. format(" (meters %.1f / %.1f)", lhg, lhm))
			know = nil
		end
		break_here()
	end
end
start_script(kt_watch)
