-- tests/kombat OLD=1: the bot's choice before 2026-11-28, for comparison: the first stance that beats the monkey's, the one Guybrush is in
-- if it does
a3k_choose = function(g, m)
	local t = mk.what_beats_me[m][1]
	if a3k_beats(g, m) then
		t = g
	end
	return t, -1
end
