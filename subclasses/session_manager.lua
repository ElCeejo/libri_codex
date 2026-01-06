-- Player management

local session_manager = {}
session_manager.__index = session_manager

-- Start new session
function session_manager:start_session(player_name, formname, itemstack)
	local new_session = spec or {
		player_name = player_name,
		formname = formname,
		page_index = 1,
		itemstack = itemstack,
		time_on_page = 0
	}

	libri_codex.players[player_name] = setmetatable(new_session, session_manager)

	return libri_codex.players[player_name]
end

-- Update session
function session_manager:update(changes)
	if not changes then return end

	for key, value in pairs(changes) do
		if self[key] then
			self[key] = value
		end
	end
end

-- End current session

function session_manager:end_session()
	core.close_formspec(self.player_name, self.formname)
	
	libri_codex.players[self.player_name] = nil
	self = nil
end

return session_manager
