-- Watches the lava ride: each boat by its home node (b<node>, Guybrush's boat G), logged when its node, direction, the blocked
-- mark of its node or its scripts (run, fly) change, and every 15 frames its position. Lines "LR <frame> ...".
-- (a checkpoint brings back the watcher of the run that saved it: stopped first)
if lr_watch then
	local h = find_script(lr_watch)
	while h do
		stop_script(h)
		h = find_script(lr_watch)
	end
end
LR_F = 0
lr_id = function(b)
	if type(b) ~= "table" then
		return tostring(b)
	end
	if flume and b == flume.guyboat then
		return "G"
	end
	return b.lr_id or "?"
end
lr_s = function(b)
	local p = b:getpos()
	local r = b:getrot()
	return lr_id(b) .. "@" .. tostring(b.at_node and b.at_node.name) .. " d" .. tostring(b.curr_dir) .. format(" %.2f %.2f y%.1f", p.x, p.z, r.y)
end
lr_log = function(s)
	ar_log("LR " .. LR_F .. " " .. s)
end
lr_watch = function()
	local fl = nil
	local last = { }
	while TRUE do
		LR_F = LR_F + 1
		if flume and flume.guyboat and not flume.demo and fl ~= flume then
			fl = flume
			LR_F = 0
			local b = next(flume.boats, nil)
			while b do
				if b ~= flume.guyboat and b.at_node then
					b.lr_id = "b" .. b.at_node.name
				end
				b = next(flume.boats, b)
			end
			lr_log("RIDE START")
		end
		if flume and flume.boats and fl == flume and flume.guyboat then
			local b = next(flume.boats, nil)
			while b do
				local n = b.at_node
				local alive = tostring(b.run and find_script(b.run) and 1) .. tostring(b.fly and find_script(b.fly) and 1)
				local k = tostring(n and n.name) .. "/" .. tostring(b.curr_dir) .. "/" .. tostring(n and n.blocked and lr_id(n.blocked)) .. "/" .. alive .. "/" .. tostring(b.target and b.target.name)
				if last[b] ~= k then
					last[b] = k
					lr_log("STATE " .. lr_s(b) .. " rf " .. alive .. " blk " .. tostring(n and n.blocked and lr_id(n.blocked)) .. " tgt " .. tostring(b.target and b.target.name))
				end
				if mod(LR_F, 15) == 0 then
					lr_log("POS " .. lr_s(b))
				end
				b = next(flume.boats, b)
			end
			if flume.direction ~= LR_DIR then
				LR_DIR = flume.direction
				lr_log("DIRECTION " .. tostring(LR_DIR))
			end
		end
		break_here()
	end
end
start_script(lr_watch)
