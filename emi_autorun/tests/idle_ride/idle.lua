-- Guybrush idles at the priest before the talk, as he did in the PS2 whole run of 2026-11-28 when the ghost took more than
-- TIME_TO_IDLE (10 s) to come near: the talk key is not one that ends the idle, so the conversation, and the ride it starts, begin with
-- idle_buttonHandler in front (flume.savehandler keeps it). Waiting is all a player does here.
IR_TALK = ar_talk
ar_talk = function(obj)
	if col and obj == col.priest_obj then
		ar_try_wait(function() return system.buttonHandler == idle_buttonHandler end, 30000)
		ar_log("IR idle before the priest's talk: " .. tostring(system.buttonHandler == idle_buttonHandler))
	end
	return IR_TALK(obj)
end

-- the button handler as the game has it, logged when it changes (the inventory pauses this task, so its own changes are not seen)
IR_NAME = function(h)
	if h == nil then
		return "nil"
	elseif h == SampleButtonHandler then
		return "Sample"
	elseif h == idle_buttonHandler then
		return "idle"
	elseif h == EmptyButtonHandler then
		return "Empty"
	elseif flume and h == flume.buttonHandler then
		return "flume"
	end
	return "other"
end

IR_WATCH = function()
	local last = ""
	while TRUE do
		local now = IR_NAME(system.buttonHandler) .. ", idle_save_handler " .. IR_NAME(idle_save_handler) .. ", flume.savehandler " .. IR_NAME(flume and flume.savehandler)
		if now ~= last then
			ar_log("IR handler " .. now .. " (" .. tostring(system.currentSet and system.currentSet.setFile) .. ")")
			last = now
		end
		break_here()
	end
end
IR_WATCH_TASK = start_script(IR_WATCH)
