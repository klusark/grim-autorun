-- ScummVM #11866 (PS2): the dart players dared to hit the skull, then the life preserver: the crash (assert msgId) when the view switched back
ar_log("=== t11866 ===")
ar_wait_for_control()
ar_walk_to(52, 0, -46)
ar_wait_for_control()
if system.currentSet == gme then
	ar_do("use", gme.mem_door)
	ar_wait_for_control()
end
ar_do("use", mem.mel_door)
ar_wait_for_control()
ar_do("use", mel.lua_door)
ar_wait_for_control()
ar_check(ar_set_name() == "SCUMM Bar", "in the SCUMM bar")

T87_TRIAL = 0

-- every line an actor is given to say: the crash of the ticket was a say_line with no line (assert msgId)
T66_NIL = 0
T66_SAY_OLD = Actor.say_line
Actor.say_line = function(self, msg, a, b, c, d)
	if not msg then
		T66_NIL = T66_NIL + 1
		ar_log("T11866 say_line with no line by " .. tostring(self.name))
		local k, v = next(dart1.impressed_line, nil)
		while k do
			ar_log("T11866 impressed_line[" .. tostring(k) .. "] = " .. tostring(v))
			k, v = next(dart1.impressed_line, k)
		end
	elseif self == guybrush and strfind(msg, "/guyscu2[89]") then
		ar_log("T11866 Guybrush says " .. msg)
	end
	return T66_SAY_OLD(self, msg, a, b, c, d)
end
t66_dlg = function()
	return dart1 and dart1.running
end
start_script(scu.george_obj.talkTo, scu.george_obj)
ar_wait_for(t66_dlg, 30000, "dart dialog")
ar_say("dart1", 60)
ar_say("dart1", 226)
ar_log("T11866 skull done, setup " .. tostring(scu:current_setup()))
ar_say("dart1", 65)
ar_dlg_choice("dart1", "the menu")
t66_d = dart1
ar_log("T11866 menu: scroll_mode " .. tostring(t66_d.scroll_mode) .. " selected " .. tostring(t66_d.selected_line) .. " node " .. tostring(t66_d.node) .. " parent " .. tostring(t66_d.parent and t66_d.parent.scroll_mode) .. " Dialog " .. tostring(Dialog.scroll_mode) .. " line_count " .. tostring(t66_d.line_count) .. " max_top " .. tostring(t66_d.max_top) .. " top_line " .. tostring(t66_d.top_line))
local t66_i = 1
while t66_d.current_choices and t66_d.current_choices[t66_i] do
	ar_log("T11866 menu " .. t66_i .. ": " .. tostring(t66_d.current_choices[t66_i].text))
	t66_i = t66_i + 1
end
ar_say("dart1", 240)
ar_log("T11866 preserver done, setup " .. tostring(scu:current_setup()))
ar_say_exit("dart1")
ar_dlg_done("dart1")
ar_wait_for_control()
-- (a line of nothing is the PS2 game's own: Dialog.save_onoff gives every table of the dialog a my_idx, and the PS2 moved impressed_line
-- and reply_line into dart1, so after the first dare they have 6 keys and pick_from_nonweighted_table gives nil one time in 6. ScummVM
-- asserted on it (the ticket); since 8959ac82e48 (#13736) the line is left out. The run getting here is the pass.)
ar_log("T11866 say_line calls without a line (the game's own): " .. T66_NIL)
ar_log("T11866 PASS")
