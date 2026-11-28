-- The lava ride with a chosen puzzle: LR_PUZZLE (1: the bottle at node 9, 2: at node 12) and LR_SUB (the boats: 1 or 2), as the
-- game draws them (glob.flume_puzzle once a game, the boats each time the lava field is entered: flume.generateN's rndint(1, 2)).
-- lav's enter runs dofile("lava_flume2.lua") and flume:setup() at once, so the puzzle's generate function is wrapped right after the file.
LR_DOFILE = LR_DOFILE or dofile
dofile = function(f)
	local r = LR_DOFILE(f)
	if f == "lava_flume2.lua" and flume and LR_PUZZLE then
		glob.flume_puzzle = LR_PUZZLE
		local g = "generate" .. LR_PUZZLE
		local orig = flume[g]
		flume[g] = function(a)
			LR_RNDINT = rndint
			rndint = function(x, y)
				rndint = LR_RNDINT
				return LR_SUB
			end
			%orig(a)
			rndint = LR_RNDINT
		end
	end
	return r
end
