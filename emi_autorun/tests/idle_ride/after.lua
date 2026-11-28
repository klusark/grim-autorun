-- From the lava field across the map to Monkey Town, as act3_06 begins: out of the lava field (lav.exit, which calls flume:exit) and the
-- walk on the map, whose keys the idle handler passes on (RUN) when it is in front
-- (without the fix the ride kept the idle handler: "1")
ar_log("IR after the weeds: flume.savehandler is the idle handler: " .. tostring(flume and flume.savehandler == idle_buttonHandler))
-- (Jojo Jr. talks as Monkey Town is entered: his lines as act3_06 picks them)
a3_dialog_lines("jj1", { 80, 310, 500, 510 })
a3_goto("monkey town")
a3_dlg_done("jj1")
ar_wait_for_control()
ar_log("IR in " .. tostring(system.currentSet and system.currentSet.setFile) .. ": handler " .. IR_NAME(system.buttonHandler) .. ", idle_save_handler " .. IR_NAME(idle_save_handler))
ar_check(system.currentSet == mon, "Monkey Town reached")
ar_check(system.buttonHandler ~= idle_buttonHandler or idle_save_handler ~= nil, "the idle handler has a handler behind it")
ar_log("IR end")
