-- Act 3 helpers (loaded after emi_lib.lua via EXTRA)
AR_TIMEOUT = 60000000

-- A walk that is cut short by a change of set (a wild monkey on the map takes Guybrush to the jungle) must not die in the stand-point
-- search: the object belongs to the old set.
A3_SP_ORIG = ar_stand_points
ar_stand_points = function(obj)
	if AR_DOOR_SET and system.currentSet ~= AR_DOOR_SET then
		return { }, 0
	end
	return A3_SP_ORIG(obj)
end

A3_SET_JUN = "Monkey Island Jungle"
-- The jungle's way back to the map: the set tables are built while the set is entered (the name is there before the door object is)
a3_jun_door = function()
	ar_try_wait(function() return jun and jun.mom_doorr and cutSceneLevel == 0 end, 20000)
	return jun and jun.mom_doorr
end
A3_SET_MOM = "Monkey Island Map"

-- Walks to a door of the map (mom.xxx_door) and through it; a wild monkey that catches Guybrush on the way (the jungle set) is left
-- by the jungle's way back and the walk tried again. `want` is the set name the door leads to.
a3_go = function(door, want)
	local tries = 0
	local keep = AR_KEEP_GOING
	while tries < 8 do
		if A3_STAY_JUN and ar_set_name() == A3_SET_JUN then
			return TRUE
		end
		if ar_set_name() == A3_SET_JUN then
			ar_log("caught by a monkey in the jungle, going back (try " .. tostring(tries) .. ")")
			ar_do("use", a3_jun_door())
			ar_wait_for_control()
		end
		AR_KEEP_GOING = TRUE
		AR_FAILED = FALSE
		ar_do("use", door)
		AR_KEEP_GOING = keep
		ar_wait_for_control()
		if ar_set_name() == want then
			AR_FAILED = FALSE
			return TRUE
		end
		tries = tries + 1
	end
	return ar_fail("could not get through " .. tostring(door.name) .. " to " .. tostring(want) .. ", in " .. ar_set_name())
end

A3_FACE_ORIG = ar_face
ar_face = function(obj)
	if AR_DOOR_SET and system.currentSet ~= AR_DOOR_SET then
		return
	end
	return A3_FACE_ORIG(obj)
end
A3_WALK_ORIG = ar_walk_to
ar_walk_to = function(x, y, z, stop_when, max_ms)
	if AR_DOOR_SET and system.currentSet ~= AR_DOOR_SET then
		return
	end
	return A3_WALK_ORIG(x, y, z, stop_when, max_ms)
end

-- Walk planning keeps out of the trigger boxes (HOT sectors) of doors other than the one walked to: on the island map the paths
-- pass right through them and the game walks Guybrush out of the set on contact.
A3_CELL_ORIG = ar_cell_y
A3_HOTC = { }
A3_HOTC_SET = nil
a3_hot_door = function(x, y, z)
	local set = ar_set_name()
	if A3_HOTC_SET ~= set then
		A3_HOTC_SET = set
		A3_HOTC = { }
	end
	local key = (floor(x * 4 + 0.5) + 2000) * 100000 + (floor(z * 4 + 0.5) + 2000) * 40 + floor(y * 2 + 0.5) + 20
	local c = A3_HOTC[key]
	if c == nil then
		c = 0
		local id, name = GetPointSector(x, y, z, HOT)
		if id and name then
			local o = system.currentSet[tostring(name)]
			-- (only the doors: the other triggers (the mouth of the Monkey Head, the ends of the lone palm tree) are floor to walk over)
			if type(o) == "table" and o.walkOut and strfind(tostring(name), "door", 1, TRUE) then
				c = o
			end
		end
		A3_HOTC[key] = c
	end
	if c == 0 then
		return nil
	end
	return c
end
ar_cell_y = function(x, z, y)
	local ny, cheat = A3_CELL_ORIG(x, z, y)
	if ny and not cheat then
		local d = a3_hot_door(x, ny, z)
		if d and not A3_NO_AVOID and d ~= A3_TARGET_OBJ and d ~= A3_START_OBJ then
			return nil
		end
	end
	return ny, cheat
end
A3_APPROACH_ORIG = ar_approach
ar_approach = function(obj)
	A3_TARGET_OBJ = obj
	local r = A3_APPROACH_ORIG(obj)
	A3_TARGET_OBJ = nil
	return r
end

-- The island as a graph: every place is reached from the map (mom). a3_to_map() leaves the current place for the map, a3_goto(place)
-- goes from wherever Guybrush is to the place (names are the set names).
a3_exit_door = function()
	local s = ar_set_name()
	if s == "monkey beach" then return mib.mom_door end
	if s == "toothrot camp" then return toc.mom_door end
	if s == "canyon" then
		-- (the canyon's two doors lead to different pieces of the map: the plateau has the right one)
		if manny:getpos().y > 5 then
			return can.mom_door_right
		end
		return can.mom_door_left
	end
	if s == "monkey head" then return moh.mom_door end
	if s == "monkey town" then return mon.mom_door end
	if s == "Pachinko Rock" then return pac.mom_door end
	if s == "church of lechuck" then return col.lav_door end
	if s == "field of lava" then return lav.mom_door_path end
	return nil
end
a3_map_door = function(place)
	if place == "monkey beach" then return mom.mib_door end
	if place == "toothrot camp" then return mom.toc_door end
	if place == "canyon" then return mom.can_door_left end
	if place == "monkey head" then return mom.moh_door end
	if place == "monkey town" then return mom.mon_door end
	if place == "Pachinko Rock" then return mom.sco_door end
	if place == "field of lava" then return mom.lav_door end
	if place == "church of lechuck" then return mom.col_door end
	return nil
end
a3_to_map = function()
	local s = ar_set_name()
	if s == A3_SET_MOM then
		return TRUE
	end
	if s == A3_SET_JUN then
		ar_do("use", a3_jun_door())
		ar_wait_for_control()
		return ar_set_name() == A3_SET_MOM
	end
	local d = a3_exit_door()
	if not d then
		return ar_fail("no known way out of " .. s .. " to the map")
	end
	ar_do("use", d)
	ar_wait_for_control()
	return ar_set_name() == A3_SET_MOM
end
a3_goto = function(place)
	if ar_set_name() == place then
		return TRUE
	end
	a3_to_map()
	local d = a3_map_door(place)
	if not d then
		return ar_fail("no map door to " .. place)
	end
	return a3_go(d, place)
end

-- Asks every line the dialog offers (each once, lowest number first), says the exit line of a node when nothing new is left; the
-- exit line of the first node ends the conversation. skip: table of line numbers not to pick.
a3_ask_all = function(name, skip)
	local used = { }
	local guard = 0
	local d = a3_dlg_running(name, 900000)
	while d and d.running and guard < 300 do
		guard = guard + 1
		ar_dialog_ready(d, 20000)
		if d.running then
			local best = nil
			local k, v = next(d, nil)
			while k do
				if type(k) == "number" and type(v) == "table" and v.text and v[d.node] and not v.off and not used[k] and not (skip and skip[k]) and (not best or k < best) then
					best = k
				end
				k, v = next(d, k)
			end
			if best then
				used[best] = TRUE
				ar_pick(d, best)
			else
				ar_pick_exit(d)
			end
			sleep_for(600)
		end
	end
end
a3_auto_dialog = function()
	a3_ask_all(A3_DLG, A3_DLG_SKIP)
end
a3_dialog = function(name, skip)
	A3_DLG = name
	A3_DLG_SKIP = skip
	return start_script(a3_auto_dialog)
end

-- (the guards above only hold while a verb is being given)
A3_DO_ORIG = ar_do
ar_do = function(verb, noun1, noun2)
	local r = A3_DO_ORIG(verb, noun1, noun2)
	AR_DOOR_SET = nil
	return r
end

AR_CONTROL_TIMEOUT = 600000
-- A conversation left at once (the exit line of its first node)
a3_quick_dialog_task = function()
	local d = a3_dlg_running(A3_DLG, 900000)
	if d then
		ar_say_exit(A3_DLG)
	end
end
a3_quick_dialog = function(name)
	A3_DLG = name
	return start_script(a3_quick_dialog_task)
end

-- A map of the walkable floor at any height (sloped sets): one character per cell, the sector id mod 36, 'M' Guybrush
a3_map = function(x0, x1, z0, z1, step, y0, y1)
	local p = manny:getpos()
	local z = z1
	ar_log(format("A3MAP set %s x %.0f..%.0f", ar_set_name(), x0, x1))
	while z >= z0 do
		local row = ""
		local x = x0
		while x <= x1 do
			local c = "."
			local y = y0 or -1
			while y <= (y1 or 20) and c == "." do
				local id = GetPointSector(x, y, z)
				if id then
					c = strsub("abcdefghijklmnopqrstuvwxyz0123456789", mod(id, 36) + 1, mod(id, 36) + 1)
				end
				y = y + (A3_YSTEP or 0.25)
			end
			if abs(x - p.x) < step / 2 and abs(z - p.z) < step / 2 then
				c = "M"
			end
			row = row .. c
			x = x + step
		end
		ar_log(format("A3MAP %6.1f ", z) .. row)
		z = z - step
	end
end

-- (the box Guybrush stands in when a walk starts is not avoided: he comes out of a door inside its trigger box)
A3_CELL_ORIG2 = ar_cell_y
ar_cell_y = function(x, z, y)
	return A3_CELL_ORIG2(x, z, y)
end
A3_APPROACH_ORIG2 = ar_approach
ar_approach = function(obj)
	local p = manny:getpos()
	A3_START_OBJ = a3_hot_door(p.x, p.y, p.z)
	local r = A3_APPROACH_ORIG2(obj)
	A3_START_OBJ = nil
	return r
end

-- A conversation where exactly these lines are picked, in order (then the exit line if it is still running)
a3_lines_task = function()
	local d = a3_dlg_running(A3_DLG, 900000)
	local i = 1
	while d and d.running and A3_LINES[i] do
		ar_dialog_ready(d, 30000)
		if d.running then
			ar_pick(d, A3_LINES[i])
			sleep_for(600)
		end
		i = i + 1
	end
	-- (the exit line of each node down to the first: a list that ends in an inner node leaves by two)
	local exits = 0
	while d and d.running and exits < 4 do
		exits = exits + 1
		ar_dialog_ready(d, 30000)
		if d.running then
			ar_pick_exit(d)
			sleep_for(600)
		end
	end
end
a3_dialog_lines = function(name, lines)
	A3_DLG = name
	A3_LINES = lines
	return start_script(a3_lines_task)
end

-- The lava ride (church of LeChuck -> a boat down the flume, lava_flume2.lua). Left/right keys choose the branch at a fork. The bot reads
-- the ride's state (flume.nodes, flume.boats: each boat's node, direction, home node, way home and whether its scripts still run) and
-- plays it by the script's own rules:
-- * A boat whose scripts are over stands on its node (at the node's start) like a bumper. A boat heading somewhere (curr_dir set) that
--   runs into it knocks it out (flume.collide): the standing boat leaves its node by the other branch than the one it was hit along, the
--   boat that ran into it backs off (post_bump) to a quarter from the end of the node it came from (or of that node's backbounce: 11 -> 8)
--   and takes that node's other branch. Moving boats never knock each other out.
-- * An empty boat steers by its way home (flume.find_path at the root, and after a bump), else left unless the left branch is a node
--   without choice, never into a sink, and stops on the first free node that is its home or the home of another boat with a name after
--   its own home's (string order).
-- * Speeds: Guybrush 4, an empty boat 7.2, half as fast again on a node without choice; backing off 1.6 and 2.88, its second leg 1.4
--   times that. Boats touch 1.84 apart (measured on the original: the knock-outs and the back-offs come out within a frame or two).
-- As Guybrush enters a fork the bot follows every boat forward in time for each way he can go from there (up to A3F_FORKS forks ahead,
-- his bumps and the boats they knock on included) and takes the first step of the way that gets him onto the target soonest: the node
-- of the milk bottle (node.special), the exit (dookie) once the bottle is taken, or A3_RIDE_TARGET. Its key is pressed until the boat
-- heads that way: a direction left over from before a bump would steer the next fork the game's way.
A3F_BUMP = 1.84
A3F_FRAME = 0.025
A3F_HORIZON = 60
A3F_FORKS = 7
A3F_MARGIN = 0.5

a3f_d = function(a, b)
	local dx = a.x - b.x
	local dz = a.z - b.z
	return sqrt(dx * dx + dz * dz)
end

-- the point at distance r from a toward b
a3f_toward = function(a, b, r)
	local l = a3f_d(a, b)
	if l < 0.001 then
		return a
	end
	return { x = a.x + (b.x - a.x) * r / l, z = a.z + (b.z - a.z) * r / l }
end

a3f_direct = function(n)
	return n.nochoice == flume.DIRECT
end

a3f_fork = function(n)
	return not a3f_direct(n) and not n.is_sink
end

a3f_speed = function(b, n)
	local s = flume.speed
	if b ~= flume.guyboat then
		s = s * flume.empty_mult
	end
	if a3f_direct(n) then
		s = s * 1.5
	end
	return s
end

-- post_bump's speed, backing off on node `from`
a3f_backspeed = function(b, from)
	local s = flume.speed * 0.4
	if b ~= flume.guyboat then
		s = s * flume.empty_mult
	end
	if a3f_direct(from) then
		s = s * 1.5
	end
	return s
end

-- post_bump's back-off point on a node: a quarter of the way from its end
a3f_quarter = function(n)
	return { x = (n.pos_A.x - n.pos_B.x) * 0.25 + n.pos_B.x, z = (n.pos_A.z - n.pos_B.z) * 0.25 + n.pos_B.z }
end

-- The planner's world: for each node name, the boats that stand on it, each from a time to a time
a3f_copy = function(w)
	local c = { }
	local k, l = next(w, nil)
	while k do
		local cl = { }
		local i = 1
		while l[i] do
			cl[i] = { b = l[i].b, from = l[i].from, to = l[i].to }
			i = i + 1
		end
		c[k] = cl
		k, l = next(w, k)
	end
	return c
end

-- the boat that stands on node n at some time from t1 to t2 (its entry: b, from, to), or nil
a3f_on = function(w, n, t1, t2)
	local l = w[n.name]
	local i = 1
	while l and l[i] do
		if l[i].from <= t2 and t1 < l[i].to then
			return l[i]
		end
		i = i + 1
	end
	return nil
end

-- node n is taken: a boat stands on it at t or is on its way to stand on it
a3f_taken = function(w, n, t)
	local l = w[n.name]
	local i = 1
	while l and l[i] do
		if t < l[i].to then
			return TRUE
		end
		i = i + 1
	end
	return nil
end

a3f_stand = function(w, n, b, from)
	if not w[n.name] then
		w[n.name] = { }
	end
	local l = w[n.name]
	local i = 1
	while l[i] do
		i = i + 1
	end
	l[i] = { b = b, from = from, to = 100000 }
end

a3f_leave = function(w, n, b, t)
	local l = w[n.name]
	local i = 1
	while l and l[i] do
		if l[i].b == b and l[i].from <= t and t < l[i].to then
			l[i].to = t
		end
		i = i + 1
	end
end

-- post_bump: the boat backs off from where it ran into the boat on node n (it came from node `from` heading d, from point po) to the
-- quarter point of `from` (or of its backbounce node) and goes on to the start of that node's other branch: returns that node, the time
-- it gets there, its direction and the node it backed off on
a3f_backoff = function(b, from, d, n, po, t)
	local s = a3f_backspeed(b, from)
	local x = from.backbounce or from
	local d2 = 3 - d
	local m = x.branches[d2]
	if not m then
		d2 = d
		m = x.branches[d2]
	end
	local q = a3f_quarter(x)
	local p = a3f_toward(n.pos_A, po, A3F_BUMP)
	local tm = t + a3f_d(p, q) / s + a3f_d(q, m.pos_A) / (s * 1.4) + 2 * A3F_FRAME
	return m, tm, d2, x
end

-- An empty boat b traversing node n from point p at time t (dir: the branch it was knocked to, else nil; path, pc: its way home),
-- until it stops on a node or runs into a standing boat; its stop goes into the world, a boat it knocks out is followed in turn (depth:
-- how many more knock-outs are followed)
a3f_follow = function(w, b, n, p, t, dir, path, pc, depth)
	local steps = 0
	while steps < 40 and t < A3F_HORIZON do
		steps = steps + 1
		if n.is_sink then
			return
		end
		if n == flume.nodes["root"] and b.target then
			local found
			found, path = flume.find_path(n, b.target)
			pc = 1
		end
		local s = a3f_speed(b, n)
		local d = nil
		local po = p
		local leg
		if dir and not a3f_direct(n) then
			d = dir
			leg = a3f_d(p, n.branches[d].pos_A)
		elseif a3f_direct(n) then
			d = flume.LEFT
			po = n.pos_B
			leg = a3f_d(p, n.pos_B) + a3f_d(n.pos_B, n.branches[d].pos_A)
		else
			if path then
				d = path[pc]
				pc = pc + 1
			end
			if not d then
				if n.branches[flume.LEFT].nochoice then
					d = flume.RIGHT
				else
					d = flume.LEFT
				end
			end
			if n.branches[d].is_sink then
				d = 3 - d
			end
			leg = a3f_d(p, n.branches[d].pos_A)
		end
		local nx = n.branches[d]
		local ta = t + leg / s + A3F_FRAME
		if nx.blocked ~= flume.NOBLOCK and b.target and not a3f_taken(w, nx, t) and ((nx.def_blocker and nx.name > b.target.name) or nx == b.target) then
			a3f_stand(w, nx, b, ta)
			return
		end
		local o = a3f_on(w, nx, ta, ta)
		if o and o.b ~= b then
			if depth > 0 then
				a3f_knock(w, b, n, d, nx, po, ta - A3F_BUMP / s, o.b, depth - 1)
			end
			return
		end
		t = ta
		p = nx.pos_A
		n = nx
		dir = nil
	end
end

-- The boat `victim` standing on node n is run into at time t by `mover`, which came from node `from` heading d from point po: the
-- victim leaves n by the other branch; an empty mover backs off (Guybrush's own back-off is followed by the planner)
a3f_knock = function(w, mover, from, d, n, po, t, victim, depth)
	a3f_leave(w, n, victim, t)
	a3f_follow(w, victim, n, n.pos_A, t, 3 - d, nil, 1, depth)
	if mover ~= flume.guyboat then
		local m, tm, d2, x2 = a3f_backoff(mover, from, d, n, po, t)
		local found, path = nil, nil
		if mover.target then
			found, path = flume.find_path(x2, mover.target)
		end
		local o = a3f_on(w, m, tm, tm)
		if o and o.b ~= mover then
			if depth > 0 then
				a3f_knock(w, mover, x2, d2, m, a3f_quarter(x2), tm - A3F_BUMP / (a3f_backspeed(mover, from) * 1.4), o.b, depth - 1)
			end
			return
		end
		a3f_follow(w, mover, m, m.pos_A, tm, nil, path, 1, depth)
	end
end

a3f_moving = function(b)
	return (b.run and find_script(b.run)) or (b.fly and find_script(b.fly))
end

-- a moving empty boat, from its state now
a3f_follow_live = function(w, b)
	local n = b.at_node
	local p = b:getpos()
	local s = a3f_speed(b, n)
	if n.blocked == b then
		-- (it has taken this node and is on its way to stand on it)
		a3f_stand(w, n, b, a3f_d(p, n.pos_A) / s)
		return
	end
	if b.curr_dir and n.branches[b.curr_dir] then
		local nx = n.branches[b.curr_dir]
		local ta = a3f_d(p, nx.pos_A) / s + A3F_FRAME
		local o = a3f_on(w, nx, ta, ta)
		if o and o.b ~= b then
			a3f_knock(w, b, n, b.curr_dir, nx, p, ta - A3F_BUMP / s, o.b, 1)
			return
		end
		a3f_follow(w, b, nx, nx.pos_A, ta, nil, b.path, b.path_cnt or 1, 1)
		return
	end
	a3f_follow(w, b, n, p, 0, nil, b.path, b.path_cnt or 1, 1)
end

-- the ride now: the standing boats, then where the moving ones will stop
a3f_world = function()
	local w = { }
	local g = flume.guyboat
	local b = next(flume.boats, nil)
	while b do
		if b ~= g and b.at_node and not a3f_moving(b) then
			a3f_stand(w, b.at_node, b, 0)
		end
		b = next(flume.boats, b)
	end
	b = next(flume.boats, nil)
	while b do
		if b ~= g and b.at_node and a3f_moving(b) then
			a3f_follow_live(w, b)
		end
		b = next(flume.boats, b)
	end
	return w
end

a3f_boat_name = function(b)
	if b.target then
		return "the boat of " .. b.target.name
	end
	return "a boat"
end

-- Guybrush's boat traversing node n from point p at time t: the soonest time it gets onto the target with up to `forks` more decisions,
-- the first direction and the way as text
a3f_plan_from = function(w, n, p, t, forks, target, bumps)
	if n.is_sink or t > A3F_HORIZON then
		return nil
	end
	local g = flume.guyboat
	local best, bestd, bestway = nil, nil, nil
	local d = flume.LEFT
	while d <= flume.RIGHT do
		local nx = n.branches[d]
		local ok = nx and (a3f_fork(n) or d == flume.LEFT)
		if ok and nx.is_sink and nx ~= target then
			ok = nil
		end
		if ok and a3f_fork(n) and forks <= 0 then
			ok = nil
		end
		if ok then
			local s = a3f_speed(g, n)
			local po = p
			local leg = a3f_d(p, nx.pos_A)
			if a3f_direct(n) then
				po = n.pos_B
				leg = a3f_d(p, n.pos_B) + a3f_d(n.pos_B, nx.pos_A)
			end
			local f2 = forks
			if a3f_fork(n) then
				f2 = forks - 1
			end
			local r, way = a3f_arrive(w, n, d, nx, po, t + leg / s + A3F_FRAME, s, f2, target, bumps)
			if r and (not best or r < best) then
				best = r
				bestd = d
				if a3f_fork(n) then
					bestway = n.name .. (d == flume.LEFT and " L " or " R ") .. way
				else
					bestway = n.name .. " " .. way
				end
			end
		end
		d = d + 1
	end
	return best, bestd, bestway
end

-- Guybrush's boat comes to node nx (from node `from` heading d, from point po, at speed s) at time ta: onto it, or into the boat that
-- stands on it (then it backs off, and the boats knocked out go their ways)
a3f_arrive = function(w, from, d, nx, po, ta, s, forks, target, bumps)
	local o = a3f_on(w, nx, ta, ta + A3F_MARGIN)
	if not o then
		if nx == target then
			return ta, nx.name .. format(" (%.1f s)", ta)
		end
		local r, d2, way = a3f_plan_from(w, nx, nx.pos_A, ta, forks, target, bumps)
		return r, way
	end
	if bumps >= 3 then
		return nil
	end
	local tb = ta - A3F_BUMP / s
	local w2 = a3f_copy(w)
	a3f_knock(w2, flume.guyboat, from, d, nx, po, tb, o.b, 2)
	local m, tm, d2, x2 = a3f_backoff(flume.guyboat, from, d, nx, po, tb)
	local r, way = a3f_arrive(w2, x2, d2, m, a3f_quarter(x2), tm, a3f_backspeed(flume.guyboat, from) * 1.4, forks, target, bumps + 1)
	if not r then
		return nil
	end
	return r, "bumps " .. a3f_boat_name(o.b) .. " on " .. nx.name .. format(" (%.1f s), back on ", tb) .. x2.name .. " to " .. way
end

-- where the ride is to take Guybrush: A3_RIDE_TARGET, the exit once the bottle is taken (or the ride is given up), else the node the
-- game shows the milk bottle at
a3_ride_target = function()
	if A3_RIDE_TARGET then
		return flume.nodes[A3_RIDE_TARGET]
	end
	if props.milk_bottle.state ~= PROP_INITIAL or A3_RIDE_ABORT then
		return flume.nodes["dookie"]
	end
	local k, n = next(flume.nodes, nil)
	while k do
		if n.special then
			return n
		end
		k, n = next(flume.nodes, k)
	end
	return flume.nodes["dookie"]
end

a3_ride_plan = function(n, target)
	local w = a3f_world()
	local r, d, way = a3f_plan_from(w, n, flume.guyboat:getpos(), 0, A3F_FORKS, target, 0)
	if not d then
		-- (no way in sight: on round the ride, never into a sink)
		d = flume.LEFT
		if n.branches[d].is_sink and n.branches[d] ~= target then
			d = flume.RIGHT
		end
		way = "no way in sight, on round"
	end
	ar_log("ride: at node " .. n.name .. " for " .. target.name .. " want " .. d .. ": " .. way)
	return d
end

-- the key that steers the boat to branch d (camera-relative controls swap them when the boat faces the other way: flume.buttonHandler)
a3_ride_press = function(d)
	local name = "TURN_LEFT"
	if d == flume.RIGHT then
		name = "TURN_RIGHT"
	end
	if MarioControl and normalize_angle(flume.guyboat:getrot().y) > 180 then
		if name == "TURN_LEFT" then
			name = "TURN_RIGHT"
		else
			name = "TURN_LEFT"
		end
	end
	local key = ar_real_key(name)
	ar_press_key(key)
	ar_release_key(key)
end

-- (a node is entered when its script starts: a new run script with the boat put at the node's start; a bump starts post_bump far from
-- it, and steering then is not taken until the next node)
a3_ride_bot = function()
	local lastrun = nil
	local since = 0
	local planned = nil
	local want = nil
	local node = nil
	local presses = 0
	while TRUE do
		local g = flume and flume.guyboat
		if g and not flume.demo and g.at_node and g.run then
			if g.run ~= lastrun then
				lastrun = g.run
				since = 0
				planned = nil
			end
			since = since + 1
			local n = g.at_node
			if not planned and since <= 10 and a3f_fork(n) and a3f_d(g:getpos(), n.pos_A) < 0.6 then
				planned = TRUE
				want = nil
				-- (the laps: a ride that comes round to the start again without the bottle is given up, act3_04)
				if n.name == "root" then
					A3_RIDE_LAPS = (A3_RIDE_LAPS or 0) + 1
				end
				local target = a3_ride_target()
				if n ~= target then
					want = a3_ride_plan(n, target)
					node = n
					presses = 0
				end
			end
			if want and g.at_node == node and g.curr_dir ~= want and presses < 40 then
				a3_ride_press(want)
				presses = presses + 1
			elseif want and g.curr_dir == want then
				want = nil
			end
		else
			lastrun = nil
			want = nil
		end
		break_here()
	end
end
a3_bottle_hot = function()
	return forced_hotlist and forced_hotlist[props.milk_bottle] and props.milk_bottle.state == PROP_INITIAL
end
a3_riding = function()
	return flume and flume.guyboat and not flume.demo
end

-- ar_dlg returns the table of an earlier run of the conversation; this waits until it is running
a3_dlg_running = function(name, timeout)
	local waited = 0
	local d = getglobal(name)
	while not (d and d.running) and waited < (timeout or 30000) do
		sleep_for(100)
		waited = waited + 100
		d = getglobal(name)
	end
	if d and d.running then
		return d
	end
	return nil
end
ar_dlg = function(name)
	return a3_dlg_running(name, 20000)
end

-- Talks to an object until the named conversation is running (the walk up to a moving person can be cut short)
a3_talk = function(obj, dlg)
	local tries = 0
	-- (a talk that is not offered is tried again, not the end of the run: the priest of the church floats about after he has been met,
	-- and can be out of his range of Guybrush when Guybrush gets to his use point)
	local failed = AR_FAILED
	local keep = AR_KEEP_GOING
	while tries < 5 do
		AR_KEEP_GOING = TRUE
		ar_talk(obj)
		AR_KEEP_GOING = keep
		local d = a3_dlg_running(dlg, 6000)
		if d then
			AR_FAILED = failed
			return d
		end
		tries = tries + 1
		ar_wait_for_control()
	end
	return ar_fail("could not start the conversation " .. dlg)
end

-- The priest of the church (col.priest_obj, range 5) floats about over the lava (priest.futz_around: x -1.46..3.9, z 0.32..1.04, a new
-- place every few seconds). After the cymbals Guybrush can be left in the north-east tip of stair4 (x 0.02, z -4.35), from where no walk
-- north starts (the corner of the floor by sector27 holds him), and a priest at the far end of his float is out of reach: the walk up to
-- him then fails. So Guybrush steps into the middle of stair4, walks up sector27 by the priest's use point, waits there for the priest
-- to float within reach and talks to him then; each try that does not start the conversation is tried again.
a3_priest_near = function()
	local p = priest:getpos()
	local g = guybrush:getpos()
	local dx = p.x - g.x
	local dz = p.z - g.z
	return dx * dx + dz * dz < 4.5 * 4.5
end
a3_talk_priest = function(dlg)
	local tries = 0
	local failed = AR_FAILED
	local keep = AR_KEEP_GOING
	while tries < 5 do
		tries = tries + 1
		ar_wait_for_control()
		ar_walk_to(-0.6, 0, -4.6)
		ar_walk_to(-0.4, 0, -2.6)
		ar_try_wait(a3_priest_near, 30000)
		AR_KEEP_GOING = TRUE
		ar_talk(col.priest_obj)
		AR_KEEP_GOING = keep
		local d = a3_dlg_running(dlg, 6000)
		if d then
			AR_FAILED = failed
			return d
		end
		ar_log("the priest's conversation did not start (try " .. tries .. ")")
	end
	return ar_fail("could not start the conversation " .. dlg)
end

a3_to_map_once = a3_to_map
a3_to_map = function()
	local n = 0
	while ar_set_name() ~= A3_SET_MOM and n < 4 do
		a3_to_map_once()
		n = n + 1
	end
	return ar_set_name() == A3_SET_MOM
end

-- A door that only works by stepping into its trigger box (the lava field's way back to the map): after the verb, walk to the door's
-- own point
a3_step_into = function(door)
	local startset = system.currentSet
	ar_do("use", door)
	if system.currentSet == startset then
		local o = ar_obj_pos(door)
		ar_walk_to(o.x, o.y, o.z)
		ar_try_wait(ar_door_left, 15000)
		ar_settled()
	end
end
a3_to_map_once2 = a3_to_map_once
a3_to_map_once = function()
	if ar_set_name() == "field of lava" then
		AR_DOOR_SET = system.currentSet
		-- Two ways out to the map: the path at the end of the hill, and the door at the far end of the field. The one that the floor
		-- under Guybrush leads to (a floor of thin ribbons: the planner of the ribbons finds out which door box can be reached)
		local door = lav.hot_out_door or lav.mom_door_path
		if a3r_plan then
			A3R_DOOR = "mom_door_path"
			a3r_plan(99999, 99999)
			A3R_DOOR = nil
			if A3R_FOUND then
				door = lav.mom_door_path
			end
		end
		a3_step_into(door)
		AR_DOOR_SET = nil
		ar_wait_for_control()
		return ar_set_name() == A3_SET_MOM
	end
	return a3_to_map_once2()
end

-- like a3_map but the cells inside a trigger box (HOT) of a door show the first letter of its name in capitals
a3_map_hot = function(x0, x1, z0, z1, step, y0, y1)
	local p = manny:getpos()
	local z = z1
	ar_log(format("A3MAP set %s x %.0f..%.0f", ar_set_name(), x0, x1))
	while z >= z0 do
		local row = ""
		local x = x0
		while x <= x1 do
			local c = "."
			local y = y0
			while y <= y1 and c == "." do
				local id = GetPointSector(x, y, z)
				if id then
					c = "+"
					local hid, hname = GetPointSector(x, y, z, HOT)
					if hid and hname then
						c = strupper(strsub(hname, 1, 1))
					end
				end
				y = y + (A3_YSTEP or 0.25)
			end
			if abs(x - p.x) < step / 2 and abs(z - p.z) < step / 2 then
				c = "M"
			end
			row = row .. c
			x = x + step
		end
		ar_log(format("A3MAP %6.1f ", z) .. row)
		z = z - step
	end
end

-- The island's map is two pieces that are not joined by floor: the east piece (beach, camp, canyon, vista point, volcano castle, the
-- lava field's south door) and the west piece (village, monkey head, the lava field's east door). The lava field joins them: in at
-- the south, over the fallen palm tree, out at the east door.
a3_is_west_place = function(place)
	return place == "monkey town" or place == "monkey head"
end
a3_map_side = function()
	local p = manny:getpos()
	if (p.z < -3 and p.x < 19) or p.x < -3 then
		return "W"
	end
	return "E"
end
a3_cross_lava = function(to_west)
	if to_west then
		a3_go(mom.lav_door, "field of lava")
		if not glob.knocked_lav_tree then
			return ar_fail("the lone palm tree is not down: no way over the lava field")
		end
		ar_do("use", lav.mom_door_east)
	else
		a3_go(mom.lav_door_east, "field of lava")
		ar_do("use", lav.mom_door2)
	end
	ar_wait_for_control()
	if ar_set_name() ~= A3_SET_MOM then
		return ar_fail("did not get across the lava field")
	end
	return TRUE
end
a3_goto = function(place)
	if ar_set_name() == place then
		return TRUE
	end
	a3_to_map()
	if ar_set_name() ~= A3_SET_MOM then
		return ar_fail("not on the map")
	end
	-- (the map is two pieces that the lava field joins: the way to a place on the other piece is through the lava field)
	local side = a3_map_side()
	if place ~= "field of lava" and a3_is_west_place(place) ~= (side == "W") then
		if not a3_cross_lava(a3_is_west_place(place)) then
			return nil
		end
	end
	local d = a3_map_door(place)
	if place == "field of lava" and a3_map_side() == "W" then
		d = mom.lav_door_east
	end
	if not d then
		return ar_fail("no map door to " .. place)
	end
	return a3_go(d, place)
end

-- Floors that are thin sloped ribbons (the canyon, the lava field's hill): a sector there only answers within about a centimetre of
-- its plane, so the planner's cell test also scans the height finely (A3_FINE = TRUE)
A3_FINEC = { }
A3_FINEC_SET = nil
a3_fine_y = function(x, z, y)
	local set = ar_set_name()
	if A3_FINEC_SET ~= set then
		A3_FINEC_SET = set
		A3_FINEC = { }
	end
	local key = (floor(x * 4 + 0.5) + 2000) * 100000 + (floor(z * 4 + 0.5) + 2000) * 40 + floor(y * 1 + 0.5) + 20
	local c = A3_FINEC[key]
	if c then
		if c == -999 then
			return nil
		end
		return c
	end
	local d = 0
	while d <= (A3_FINE_RANGE or 0.9) do
		if GetPointSector(x, y + d, z) then
			A3_FINEC[key] = y + d
			return y + d
		end
		if d > 0 and GetPointSector(x, y - d, z) then
			A3_FINEC[key] = y - d
			return y - d
		end
		d = d + 0.01
	end
	A3_FINEC[key] = -999
	return nil
end
A3_CELL_ORIG3 = ar_cell_y
ar_cell_y = function(x, z, y)
	local ny, cheat = A3_CELL_ORIG3(x, z, y)
	if not ny and (A3_FINE or ar_set_name() == "field of lava" or ar_set_name() == "canyon") then
		ny = a3_fine_y(x, z, y)
		if ny then
			local d = a3_hot_door(x, ny, z)
			if d and not A3_NO_AVOID and d ~= A3_TARGET_OBJ and d ~= A3_START_OBJ then
				return nil
			end
		end
	end
	return ny, cheat
end

-- Map of a sloped set: for every cell the sector id (mod 36) found by scanning the height finely; prints the heights of a few columns
a3_fine_map = function(x0, x1, z0, z1, step, y0, y1)
	local z = z1
	ar_log(format("A3FINE set %s x %.0f..%.0f step %.2f", ar_set_name(), x0, x1, step))
	while z >= z0 do
		local row = ""
		local x = x0
		while x <= x1 do
			local c = "."
			local y = y0
			while y <= y1 and c == "." do
				local id = GetPointSector(x, y, z)
				if id then
					c = strsub("abcdefghijklmnopqrstuvwxyz0123456789", mod(id, 36) + 1, mod(id, 36) + 1)
				end
				y = y + 0.02
			end
			row = row .. c
			x = x + step
		end
		ar_log(format("A3FINE %6.1f ", z) .. row)
		z = z - step
	end
end

-- like a3_fine_map but the character is the floor height (0-9 = floor of y+1, so -1..8)
a3_fine_map_y = function(x0, x1, z0, z1, step, y0, y1)
	local z = z1
	ar_log(format("A3FINEY set %s x %.1f..%.1f step %.2f (digit = floor(y)+1)", ar_set_name(), x0, x1, step))
	while z >= z0 do
		local row = ""
		local x = x0
		while x <= x1 do
			local c = "."
			local y = y0
			while y <= y1 and c == "." do
				local id = GetPointSector(x, y, z)
				if id then
					c = tostring(floor(y) + 1)
				end
				y = y + 0.01
			end
			row = row .. c
			x = x + step
		end
		ar_log(format("A3FINEY %6.1f ", z) .. row)
		z = z - step
	end
end

-- A finer line test (the stock one samples every 0.4: a gap between two sectors of the map that is narrower slips through, and the
-- walk then stops at the edge)
ar_line_ok = function(x1, z1, x2, z2, y1, y2)
	local d = sqrt((x2 - x1) * (x2 - x1) + (z2 - z1) * (z2 - z1))
	local n = floor(d / 0.15) + 1
	local i = 1
	local y = y1
	while i <= n do
		y = ar_cell_y(x1 + (x2 - x1) * i / n, z1 + (z2 - z1) * i / n, y)
		if not y then
			return nil
		end
		i = i + 1
	end
	return TRUE
end
AR_GRID = 0.25

-- (the objects of the map are made again after a visit to the jungle: a door is named by its key and looked up at each try)
a3_go_obj = a3_go
a3_go = function(door, want)
	local key = nil
	if type(door) == "table" then
		local k, v = next(mom, nil)
		while k do
			if v == door then
				key = k
			end
			k, v = next(mom, k)
		end
	end
	if not key then
		return a3_go_obj(door, want)
	end
	local tries = 0
	local keep = AR_KEEP_GOING
	while tries < 8 do
		if A3_STAY_JUN and ar_set_name() == A3_SET_JUN then
			return TRUE
		end
		if ar_set_name() == A3_SET_JUN then
			ar_log("caught by a monkey in the jungle, going back (try " .. tostring(tries) .. ")")
			ar_do("use", a3_jun_door())
			ar_wait_for_control()
		end
		AR_KEEP_GOING = TRUE
		AR_FAILED = FALSE
		ar_do("use", mom[key])
		AR_KEEP_GOING = keep
		ar_wait_for_control()
		if ar_set_name() == want then
			AR_FAILED = FALSE
			return TRUE
		end
		tries = tries + 1
	end
	return ar_fail("could not get through " .. key .. " to " .. tostring(want) .. ", in " .. ar_set_name())
end

-- A task that logs where the run is every few seconds (for finding where a run hangs)
a3_watcher = function()
	while TRUE do
		local p = manny:getpos()
		local bh = "normal"
		if type(system.buttonHandler) == "table" then bh = "dialog" end
		ar_log(format("WATCH %s %.1f %.1f %.1f cut=%d msg=%s bh=%s", ar_set_name(), p.x, p.y, p.z, cutSceneLevel, tostring(IsMessageGoing()), bh))
		sleep_for(A3_WATCH_MS or 10000)
	end
end

-- A verb whose walk ended in another set (the door fired on the way) is not a failure
A3_FAIL_ORIG = ar_fail
ar_fail = function(msg)
	if AR_DOOR_SET and system.currentSet ~= AR_DOOR_SET then
		ar_log("(set changed during the verb, not a failure: " .. msg .. ")")
		return nil
	end
	return A3_FAIL_ORIG(msg)
end

-- waits for a conversation to end (as long as it takes: some are minutes of speech)
a3_dlg_done = function(name, ms)
	AR_DLG_NAME = name
	ar_wait_for(ar_dlg_ended, ms or 900000, "the dialog " .. name .. " to end")
	ar_wait_for_control()
end

-- Monkey Kombat (monkey_kombat2.lua): five stances, each beaten by two others; a turn is three of the four words (Ack Oop Eek Chee,
-- the four direction keys) that make the phrase for the move from the stance one is in to the stance wanted (glob.mk_phrase_table),
-- the same word three times keeps the stance. The sides take turns; after each move the two stances decide the exchange, whoever moved:
-- the stance that beats the other deals mk.starting_damage (2), a draw heals the side that moved by mk.stall_refresh (1) and puts both
-- into one new stance. Guybrush can reach every stance, so his own turns are always won. The monkey answers only with the moves it knows
-- from its stance (mk.monkey_knowledge: the pairs within mk.level of the five mk.triangles, drawn at the fight's start) and by the
-- weights of mk.monkey_reactions[level]: the best move (one that beats Guybrush's stance), a draw, a losing move, a made-up phrase (a
-- foul 56 times in 64: it costs the monkey mk.screwup_damage, 1.5). a3k_monkey_dist follows mk.choose_monkey_move for every pair of
-- stances; a3k_solve finds, at the fight's start, the chance of winning from every pair of stances and both meters (value iteration,
-- spread over frames), and the bot takes at each turn the stance with the best chance: mostly the stance that beats the monkey's which it
-- cannot answer, at times a draw to heal. On Monkey4.exe (tests/kombat, 2026-11-28) the old choice (the first stance that beats the
-- monkey's) won 45 of 50 fights at level 1 against a level 1 monkey and 41 of 50 at level 2 against level 3; this one 50 of 50, 115 of
-- 130 and, at 3 against 3, 64 of 70; the monkey's moves (2,300) fit a3k_monkey_dist, and its chances predict both choices' wins.
A3K_SWEEPS = 8
A3K_BUDGET = 3000

a3k_beats = function(a, b)
	return mk.what_beats_me[b][1] == a or mk.what_beats_me[b][2] == a
end

a3k_knows = function(from, to)
	return mk.monkey_knowledge[from] and mk.monkey_knowledge[from][to]
end

-- a move of the monkey into dist (0: a made-up phrase: the same word three times keeps the stance, 4 in 64; the phrase of each of the
-- other four stances, 1 in 64 each; anything else is a foul)
a3k_add = function(dist, x, p, m)
	if x ~= 0 then
		dist[x] = dist[x] + p
		return
	end
	dist[m] = dist[m] + p * 4 / 64
	local y = 1
	while y <= 5 do
		if y ~= m then
			dist[y] = dist[y] + p / 64
		end
		y = y + 1
	end
	dist[0] = dist[0] + p * 56 / 64
end

-- one kind of move of mk.choose_monkey_move: the first of its candidates the monkey knows from its stance, half the time the next one of
-- the same kind when it knows that one too
a3k_pick = function(dist, cand, starts, k, p, m)
	local idx = starts[k]
	local x = cand[idx]
	while not (x == 0 or a3k_knows(m, x)) do
		idx = idx + 1
		x = cand[idx]
	end
	local alt = nil
	if k < 4 and idx + 1 < starts[k + 1] then
		local y = cand[idx + 1]
		if y and y ~= 0 and a3k_knows(m, y) then
			alt = y
		end
	end
	if alt then
		a3k_add(dist, x, p / 2, m)
		a3k_add(dist, alt, p / 2, m)
	else
		a3k_add(dist, x, p, m)
	end
end

-- the monkey's move from stance m against Guybrush in g: the chance of each stance it ends in (dist[0]: a foul)
a3k_monkey_dist = function(m, g)
	local cand = { mk.what_beats_me[g][1], mk.what_beats_me[g][2], g, mk.what_do_i_beat[g][1], mk.what_do_i_beat[g][2], 0, 0 }
	local starts = { 1, 3, 4, 6 }
	local removed = 0
	local i = 1
	while i <= 5 do
		local x = cand[i]
		if x ~= 0 and not a3k_knows(x, g) and not a3k_knows(g, x) then
			removed = removed + 1
			local j = i + 1
			while j <= 6 do
				cand[j - 1] = cand[j]
				j = j + 1
			end
			local k = 1
			while k <= 4 do
				if starts[k] > i then
					starts[k] = starts[k] - 1
				end
				k = k + 1
			end
			i = i - 1
		end
		i = i + 1
	end
	local dist = { 0, 0, 0, 0, 0 }
	dist[0] = 0
	if removed == 4 then
		-- (only the draw is left: a move it knows, at random)
		local known = { }
		local n = 0
		local x = 1
		while x <= 5 do
			if a3k_knows(m, x) then
				n = n + 1
				known[n] = x
			end
			x = x + 1
		end
		i = 1
		while i <= n do
			dist[known[i]] = dist[known[i]] + 1 / n
			i = i + 1
		end
		return dist
	end
	local react = mk.monkey_reactions[mk.level]
	local k = 1
	while k <= 4 do
		if react[k] > 0 then
			a3k_pick(dist, cand, starts, k, react[k] / 100, m)
		end
		k = k + 1
	end
	return dist
end

-- the stance both are put into after a draw (mk.do_kombat): from a random stance on, the first that is not Guybrush's and from which the
-- monkey knows a move
a3k_moves_from = function(s)
	local j = 1
	while j <= 5 do
		if j ~= s and a3k_knows(s, j) then
			return TRUE
		end
		j = j + 1
	end
	return nil
end
a3k_reset_dist = function(g)
	local d = { 0, 0, 0, 0, 0 }
	local s0 = 1
	while s0 <= 5 do
		local s = s0
		local n = 0
		while n < 10 and not (s ~= g and a3k_moves_from(s)) do
			s = s + 1
			if s > 5 then
				s = 1
			end
			n = n + 1
		end
		d[s] = d[s] + 0.2
		s0 = s0 + 1
	end
	return d
end

-- the chance of winning with Guybrush to move (vg) or the monkey to move (vm): his meter a (whole points), twice the monkey's b2, and the
-- monkey's and Guybrush's draws so far, ms and gs: counted only where a third draw ends the fight (the PS2: mk.monkey_slapping; the
-- monkey's third is Guybrush's loss, his own third a fight without a winner), else always 0
a3k_key = function(g, m, a, b2, ms, gs)
	return ((((a * 64 + b2) * 8 + g) * 8 + m) * 4 + ms) * 4 + gs
end
a3k_vg = function(g, m, a, b2, ms, gs)
	if b2 <= 0 then
		return 1
	end
	if a <= 0 then
		return 0
	end
	return A3K.vg[a3k_key(g, m, a, b2, ms, gs)] or 0
end
a3k_vm = function(g, m, a, b2, ms, gs)
	if b2 <= 0 then
		return 1
	end
	if a <= 0 then
		return 0
	end
	return A3K.vm[a3k_key(g, m, a, b2, ms, gs)] or 0
end

-- Guybrush in g moves to c against the monkey in m
a3k_after = function(g, m, a, b2, ms, gs, c)
	if c == m then
		local ngs = gs
		if A3K.stall_end then
			if gs >= 2 then
				return 0
			end
			ngs = gs + 1
		end
		local na = min(a + A3K.heal, A3K.ghp)
		local rd = A3K.rd[c]
		local t = 0
		local s = 1
		while s <= 5 do
			if rd[s] > 0 then
				t = t + rd[s] * a3k_vm(s, s, na, b2, ms, ngs)
			end
			s = s + 1
		end
		return t
	end
	if a3k_beats(c, m) then
		return a3k_vm(c, m, a, b2 - A3K.dmg2, ms, gs)
	end
	return a3k_vm(c, m, a - A3K.dmg, b2, ms, gs)
end

-- the monkey in m moves against Guybrush in g
a3k_mval = function(g, m, a, b2, ms, gs)
	local d = A3K.md[m * 8 + g]
	local t = d[0] * a3k_vg(g, m, a, b2 - A3K.foul2, ms, gs)
	local x = 1
	while x <= 5 do
		local p = d[x]
		if p > 0 then
			if x == g then
				local nms = ms
				if A3K.stall_end then
					nms = ms + 1
				end
				if nms <= 2 then
					local nb = min(b2 + A3K.heal2, A3K.mhp2)
					local rd = A3K.rd[g]
					local s = 1
					while s <= 5 do
						if rd[s] > 0 then
							t = t + p * rd[s] * a3k_vg(s, s, a, nb, nms, gs)
						end
						s = s + 1
					end
				end
			elseif a3k_beats(x, g) then
				t = t + p * a3k_vg(g, x, a - A3K.dmg, b2, ms, gs)
			else
				t = t + p * a3k_vg(g, x, a, b2 - A3K.dmg2, ms, gs)
			end
		end
		x = x + 1
	end
	return t
end

-- (a task: the fight's chances, solved once at its start; A3K.ready when done. With the draws counted no state comes back, and one
-- sweep from the most draws down and from the lowest meters up is exact; without, the heals of the draws take a few sweeps)
a3k_solve = function()
	local K = mk.monkey_knowledge
	A3K = { ready = nil, knowledge = K, vg = { }, vm = { }, md = { }, rd = { } }
	A3K.ghp = floor(mk.guybrush_maxHP + 0.25)
	A3K.mhp2 = floor(mk.monkey_maxHP * 2 + 0.5)
	A3K.dmg = mk.starting_damage
	A3K.dmg2 = mk.starting_damage * 2
	A3K.heal = mk.stall_refresh
	A3K.heal2 = mk.stall_refresh * 2
	A3K.foul2 = mk.screwup_damage * 2
	A3K.stall_end = mk.monkey_slapping
	local top = 0
	local sweeps = A3K_SWEEPS
	if A3K.stall_end then
		top = 2
		sweeps = 1
	end
	local m = 1
	while m <= 5 do
		local g = 1
		while g <= 5 do
			A3K.md[m * 8 + g] = a3k_monkey_dist(m, g)
			g = g + 1
		end
		A3K.rd[m] = a3k_reset_dist(m)
		m = m + 1
	end
	local done = 0
	local sweep = 1
	while sweep <= sweeps do
		local ms = top
		while ms >= 0 do
			local gs = top
			while gs >= 0 do
				local a = 1
				while a <= A3K.ghp do
					local b2 = 1
					while b2 <= A3K.mhp2 do
						local g = 1
						while g <= 5 do
							m = 1
							while m <= 5 do
								local key = a3k_key(g, m, a, b2, ms, gs)
								local best = 0
								local c = 1
								while c <= 5 do
									local v = a3k_after(g, m, a, b2, ms, gs, c)
									if v > best then
										best = v
									end
									c = c + 1
								end
								A3K.vg[key] = best
								A3K.vm[key] = a3k_mval(g, m, a, b2, ms, gs)
								m = m + 1
							end
							g = g + 1
						end
						done = done + 25
						if done >= A3K_BUDGET then
							done = 0
							break_here()
							if not mk or mk.monkey_knowledge ~= K then
								return
							end
						end
						b2 = b2 + 1
					end
					a = a + 1
				end
				gs = gs - 1
			end
			ms = ms - 1
		end
		sweep = sweep + 1
	end
	A3K.ready = TRUE
	local rule = ""
	if A3K.stall_end then
		rule = ", the third draw ends the fight"
	end
	ar_log(format("KOMBAT solved: level %d, meters %d / %.1f, %d sweeps", mk.level, A3K.ghp, A3K.mhp2 / 2, sweeps) .. rule)
end

-- the stance for Guybrush's move: the best chance (the beating stances first, his own first among them, then a draw, then the rest), or
-- before the fight is solved the beating stance the monkey is least likely to answer
a3k_choose = function(g, m)
	local order = { }
	local n = 0
	if a3k_beats(g, m) then
		n = n + 1
		order[n] = g
	end
	local i = 1
	while i <= 2 do
		if mk.what_beats_me[m][i] ~= g then
			n = n + 1
			order[n] = mk.what_beats_me[m][i]
		end
		i = i + 1
	end
	n = n + 1
	order[n] = m
	local c = 1
	while c <= 5 do
		if c ~= m and not a3k_beats(c, m) then
			n = n + 1
			order[n] = c
		end
		c = c + 1
	end
	local a = floor(mk.guybrush_health + 0.25)
	local b2 = floor(mk.monkey_health * 2 + 0.5)
	local best, bestv = nil, -1
	if A3K and A3K.ready and A3K.knowledge == mk.monkey_knowledge then
		local ms = 0
		local gs = 0
		if A3K.stall_end then
			ms = min(mk.monkey_stalls or 0, 2)
			gs = min(mk.guybrush_stalls or 0, 2)
		end
		i = 1
		while i <= n do
			local v = a3k_after(g, m, a, b2, ms, gs, order[i])
			if v > bestv + 0.000001 then
				best = order[i]
				bestv = v
			end
			i = i + 1
		end
		return best, bestv
	end
	-- (not solved yet: the beating stance with the least chance of being beaten back)
	i = 1
	while i <= 2 and i <= n do
		local d = a3k_monkey_dist(m, order[i])
		local hit = 0
		local x = 1
		while x <= 5 do
			if x ~= order[i] and a3k_beats(x, order[i]) then
				hit = hit + d[x]
			end
			x = x + 1
		end
		if not best or 1 - hit > bestv + 0.000001 then
			best = order[i]
			bestv = 1 - hit
		end
		i = i + 1
	end
	return best, -1
end

A3_KOMBAT_KEYS = { "MOVE_FORWARD", "TURN_RIGHT", "MOVE_BACKWARD", "TURN_LEFT" }
a3_kombat_ready = function()
	return mk and mk.guybrush_meter and not mk.quitting and not mk.monkey_turn and not mk.no_input and not mk.no_press_buttons
		and mk.cur_button == 1 and mk.last_button == 1 and mk.current_guybrush_stance and mk.current_monkey_stance
end
a3_kombat_bot = function()
	while TRUE do
		-- (a new fight: its chances are worked out while it begins; the first move waits for them, 20 s at most)
		if mk and mk.monkey_knowledge and mk.guybrush_maxHP and mk.guybrush_maxHP > 0 and mk.monkey_maxHP > 0 and mk.monkey_meter
			and not (A3K and A3K.knowledge == mk.monkey_knowledge) then
			A3K = { knowledge = mk.monkey_knowledge }
			A3K_TASK = start_script(a3k_solve)
		end
		if a3_kombat_ready() and not (A3K and A3K.ready) then
			ar_try_wait(function() return not mk or (A3K and A3K.ready) end, 20000)
		end
		if a3_kombat_ready() then
			local g = mk.current_guybrush_stance
			local m = mk.current_monkey_stance
			local target, chance = a3k_choose(g, m)
			-- (A3_KOMBAT_THROW, for Jojo Jr.: the level 5 monkey throws the fight once Guybrush is down to his last blow
			-- (monkey_kombat2.lua final_blows: his next loss leaves him 1, his next win leaves Jojo 1, and Jojo then ties). As the speed
			-- runners do, Guybrush keeps his stance, loses until his meter is that low, then wins twice: 5 or 6 rounds instead of 10)
			-- (the solver does not know the throw: on his last blow he takes the stance that beats Jojo's, his own if it does)
			if A3_KOMBAT_THROW and mk.guybrush_health > mk.base_damage then
				target = g
			elseif A3_KOMBAT_THROW then
				target = mk.what_beats_me[m][1]
				if a3k_beats(g, m) then
					target = g
				end
			end
			local words
			if target == g then
				words = { 1, 1, 1 }
			else
				words = glob.mk_phrase_table[g][target]
			end
			ar_log(format("KOMBAT me %d monkey %d -> stance %d, words %d %d %d (health %.1f / %.1f, chance %.3f)", g, m, target, words[1], words[2], words[3], mk.guybrush_health, mk.monkey_health, chance or -1))
			local i = 1
			while i <= 3 do
				-- (the game says the word and waits for the line to end before it takes the next key: the press is made when no line is up.
				-- On the original a word pressed while the line before it ("Ack") was still up was lost, and the exchange waited for its
				-- third word for good, Nov 11)
				ar_try_wait(function() return not IsMessageGoing() end, 5000)
				sleep_for(100)
				ar_press_key(ar_real_key(A3_KOMBAT_KEYS[words[i]]))
				sleep_for(80)
				ar_release_key(ar_real_key(A3_KOMBAT_KEYS[words[i]]))
				sleep_for(150)
				i = i + 1
			end
			-- wait until the game has taken the phrase (it leaves the ready state: the turn passes, the buttons lock), then until the next
			-- turn. Waiting only for the ready state, the original was still in it 1.5 s after the third word, and the words were pressed a
			-- second time: the two phrases mixed and every fight was lost (Nov 11)
			local taken = 0
			while mk and a3_kombat_ready() and taken < 8000 do
				sleep_for(100)
				taken = taken + 100
			end
			local waited = 0
			while mk and a3_kombat_ready() == nil and waited < 20000 do
				sleep_for(100)
				waited = waited + 100
			end
			sleep_for(A3_KOMBAT_PAUSE or 300)
		end
		sleep_for(100)
	end
end
a3_kombat_active = function()
	return mk ~= nil
end

a3_go_keyed = a3_go
a3_go = function(door, want)
	if A3_STAY_JUN then
		-- (look for a monkey: the walk is stopped when the wild monkey of the map has caught Guybrush)
		A3_JUN_WAIT = TRUE
	end
	return a3_go_keyed(door, want)
end

-- The lava field crossing, both ways. The fallen palm tree is the bridge: the game's own "use the tree" walks Guybrush across it.
a3_cross_lava = function(to_west)
	if to_west then
		a3_go(mom.lav_door, "field of lava")
		if not glob.knocked_lav_tree then
			ar_do("use", lav.tree)
		end
		-- (over the tree to the ledge side, then out by the east door)
		if lav and lav.tree and ar_set_name() == "field of lava" then
			local p = manny:getpos()
			if p.x < 22.5 then
				ar_do("use", lav.tree)
			end
		end
		ar_do("use", lav.mom_door_east)
	else
		a3_go(mom.lav_door_east, "field of lava")
		local p = manny:getpos()
		if p.x > 22.5 then
			ar_do("use", lav.tree)
		end
		ar_do("use", lav.mom_door2)
	end
	ar_wait_for_control()
	if ar_set_name() ~= A3_SET_MOM then
		return ar_fail("did not get across the lava field")
	end
	return TRUE
end

a3_cross_lava = function(to_west)
	if to_west then
		a3_go(mom.lav_door, "field of lava")
		if ar_set_name() ~= "field of lava" then
			-- (a wild monkey caught Guybrush on the way: the caller deals with the jungle)
			return nil
		end
		if not glob.knocked_lav_tree then
			ar_do("use", lav.tree)
		end
		local p = manny:getpos()
		local n = 0
		while p.x < 22.5 and n < 3 do
			ar_do("use", lav.tree)
			p = manny:getpos()
			n = n + 1
		end
		ar_do("use", lav.mom_door_east)
	else
		a3_go(mom.lav_door_east, "field of lava")
		if ar_set_name() ~= "field of lava" then
			return nil
		end
		local p = manny:getpos()
		local n = 0
		while p.x > 22.5 and n < 3 do
			ar_do("use", lav.tree)
			p = manny:getpos()
			n = n + 1
		end
		ar_do("use", lav.mom_door2)
	end
	ar_wait_for_control()
	if ar_set_name() ~= A3_SET_MOM then
		return ar_fail("did not get across the lava field")
	end
	return TRUE
end

-- A walk on the map that ended in another place (a door's box was crossed on the way): out again and another try
a3_go_inner = a3_go
a3_go = function(door, want)
	local n = 0
	local keep = AR_KEEP_GOING
	AR_KEEP_GOING = TRUE
	while n < 4 do
		if ar_set_name() ~= A3_SET_MOM and ar_set_name() ~= A3_SET_JUN and ar_set_name() ~= want then
			a3_to_map()
		end
		AR_FAILED = FALSE
		a3_go_inner(door, want)
		if ar_set_name() == want or (A3_STAY_JUN and ar_set_name() == A3_SET_JUN) then
			AR_KEEP_GOING = keep
			AR_FAILED = FALSE
			return TRUE
		end
		n = n + 1
	end
	AR_KEEP_GOING = keep
	return ar_fail("could not reach " .. tostring(want))
end

a3_go_outer = a3_go
a3_go = function(door, want)
	local key = nil
	if type(door) == "table" then
		local k, v = next(mom, nil)
		while k do
			if v == door then
				key = k
			end
			k, v = next(mom, k)
		end
	end
	if not key then
		return a3_go_outer(door, want)
	end
	local n = 0
	local keep = AR_KEEP_GOING
	AR_KEEP_GOING = TRUE
	while n < 8 do
		if ar_set_name() == A3_SET_JUN and not A3_STAY_JUN then
			-- (caught by a wild monkey of the map: back to the map by the door of the jungle, and on)
			ar_log("caught by a monkey in the jungle, going back (try " .. tostring(n) .. ")")
			ar_do("use", a3_jun_door())
			ar_wait_for_control()
		end
		if ar_set_name() ~= A3_SET_MOM and ar_set_name() ~= A3_SET_JUN and ar_set_name() ~= want then
			a3_to_map()
		end
		AR_FAILED = FALSE
		if ar_set_name() == A3_SET_MOM and mom[key] then
			-- (the game's own walk to a place goes straight, through the trigger strips of the places on the way: Guybrush walks the
			-- planned way, round the strips, to the place's use point first)
			local d = mom[key]
			if d.use_pnt_x then
				ar_walk_to(d.use_pnt_x, d.use_pnt_y, d.use_pnt_z, function() return ar_set_name() ~= A3_SET_MOM end)
			end
			if ar_set_name() == A3_SET_MOM then
				a3_go_inner(d, want)
			else
				-- (the walk went into the place's strip: the place is entered as by the verb, and settles)
				ar_settled()
			end
		end
		if ar_set_name() == want or (A3_STAY_JUN and ar_set_name() == A3_SET_JUN) then
			AR_KEEP_GOING = keep
			AR_FAILED = FALSE
			return TRUE
		end
		n = n + 1
	end
	AR_KEEP_GOING = keep
	return ar_fail("could not reach " .. tostring(want))
end

-- A margin around the trigger boxes to be avoided: a walk drifts a little off its straight legs
a3_hot_door_exact = a3_hot_door
a3_hot_door = function(x, y, z)
	local d = a3_hot_door_exact(x, y, z)
	if d then
		return d
	end
	local m = A3_MARGIN or 0.45
	d = a3_hot_door_exact(x + m, y, z)
	if d then return d end
	d = a3_hot_door_exact(x - m, y, z)
	if d then return d end
	d = a3_hot_door_exact(x, y, z + m)
	if d then return d end
	return a3_hot_door_exact(x, y, z - m)
end

-- A frame-exact clock (ms): A3_CLK
A3_CLK = 0
a3_clock_task = function()
	while TRUE do
		break_here()
		A3_CLK = A3_CLK + system.frameTime
	end
end
if not A3_CLOCK_TASK or not find_script(A3_CLOCK_TASK) then
	A3_CLOCK_TASK = start_script(a3_clock_task)
end

-- The time the rocks of the Pachinko Rock are made (the game's make_rock), logged with the clock
a3_pac_wrap = function()
	if A3_PAC_WRAPPED then
		return
	end
	A3_PAC_WRAPPED = TRUE
	A3_MAKE_ROCK_ORIG = pac.make_rock
	pac.make_rock = function(self)
		A3_LAST_CREATE = A3_CLK
		ar_log("ROCK made at clock " .. floor(A3_CLK))
		return A3_MAKE_ROCK_ORIG(self)
	end
end

-- a plain wait: no "nothing happened" check, for events that take a long game time and show nothing (the rocks, a long speech)
a3_wait = function(cond, ms, what)
	local waited = 0
	while not cond() and waited < ms do
		sleep_for(250)
		waited = waited + 250
	end
	if not cond() then
		return ar_fail("timed out waiting for " .. tostring(what))
	end
	return TRUE
end

-- the bottle shows only while the boat is at its node: a finer look
a3_bottle_hot_fine = a3_bottle_hot

-- Feeds Timmy a banana. Timmy wanders about a set: Guybrush walks up to where he is now before each try (stands 1.5 west of him); up to 6 tries.
a3_feed_timmy = function(obj)
	local n = 0
	local fed = nil
	local failed_before = AR_FAILED
	while not fed and n < 6 do
		n = n + 1
		-- (Guybrush walks up to where Timmy is now, until the game offers him, and then the verb is given; Timmy runs in after the set
		-- is entered: until then his place is that of the set before)
		ar_try_wait(function() return timmy.in_set == system.currentSet end, 10000)
		sleep_for(1500)
		local tp = timmy:getpos()
		AR_OBJ = obj
		if not ar_obj_offered() then
			ar_walk_to(tp.x - 1.5, tp.y, tp.z, ar_obj_offered)
		end
		AR_KEEP_GOING = TRUE
		fed = ar_do("use", obj, props.bananas)
		AR_KEEP_GOING = FALSE
		ar_wait_for_control()
		sleep_for(1000)
	end
	AR_FAILED = failed_before
	return fed
end

