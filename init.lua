libri_codex = {
	left_page = "libri_codex_parchment.png",
	right_page = "libri_codex_parchment.png^[transformFX"
}
libri_codex.players = {}

local modpath = minetest.get_modpath(minetest.get_current_modname())

libri_codex.page_creator = dofile(modpath .. "/subclasses/page_creator.lua")
libri_codex.session_manager = dofile(modpath .. "/subclasses/session_manager.lua")
dofile(modpath .. "/register.lua")

-- Pages

core.register_globalstep(function(dtime)
	for player_name, current_session in pairs(libri_codex.players) do
		if current_session then
			local time = current_session.time_on_page
			time = time + dtime

			if time > 300 then
				current_session:end_session()
			else
				current_session.time_on_page = time
			end
		end
	end
end)

core.register_on_leaveplayer(function(player)
	libri_codex.players[player:get_player_name()] = nil
end)