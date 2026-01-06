----------------------------
-- Registration functions --
----------------------------

local page_creator = libri_codex.page_creator
local session_manager = libri_codex.session_manager

local animated_book_form = {
	"formspec_version[3]",
	"size[32,22]",
	"no_prepend[]",
	"bgcolor[#FFFFFF0A;true]",
}

function libri_codex.get_open_animation(pl, pr)
	local left_page = pl or "libri_codex_parchment.png"
	local right_page = pr or "libri_codex_parchment.png^[transformFX"

	return string.format(
		"model[0,0;32,22;libri_animated_book;libri_codex_animated_book.b3d;libri_codex_animated_book.png,%s,%s,%s,%s;0,0;false;false;0,3000;10]",
		core.formspec_escape(left_page),
		core.formspec_escape(right_page),
		"transparency.png",
		"transparency.png"
	)
end

function libri_codex.get_next_page_animation(pl, pr, new_pl, new_pr)
	local old_left = pl or "libri_codex_parchment.png"
	local old_right = pr or "libri_codex_parchment.png^[transformFX"
	local new_left = new_pl or "libri_codex_parchment.png"
	local new_right = new_pr or "libri_codex_parchment.png^[transformFX"

	return string.format(
		"model[0,0;32,22;libri_animated_book;libri_codex_animated_book.b3d;libri_codex_animated_book.png,%s,%s,%s,%s;0,0;false;false;6001,9000;10]",
		core.formspec_escape(old_left),
		core.formspec_escape(new_right),
		core.formspec_escape(old_right),
		core.formspec_escape(new_left)

	)
end

function libri_codex.get_last_page_animation(pl, pr, new_pl, new_pr)
	local old_left = pl or "libri_codex_parchment.png"
	local old_right = pr or "libri_codex_parchment.png^[transformFX"
	local new_left = new_pl or "libri_codex_parchment.png"
	local new_right = new_pr or "libri_codex_parchment.png^[transformFX"

	return string.format(
		"model[0,0;32,22;libri_animated_book;libri_codex_animated_book.b3d;libri_codex_animated_book.png,%s,%s,%s,%s;0,0;false;false;3001,6000;10]",
		core.formspec_escape(old_left),
		core.formspec_escape(new_right),
		core.formspec_escape(old_right),
		core.formspec_escape(new_left)
	)
end

function libri_codex.register_libri(name, def)

	local button_last = "button[2,16;1,1;" .. name:split(":")[2] .. "_button_last;<-]"
	local button_next = "button[28,16;1,1;" .. name:split(":")[2] .. "_button_next;->]"

	def.initial_page = def.initial_page or "libri_codex:blank"

	local function on_open(itemstack, player, pointed)
		local pages = libri_codex.get_pages_from_book(itemstack)
		local initial_stack
		if #pages < 1 then
			initial_stack = libri_codex.add_page_to_book(itemstack, def.initial_page, 1)
		end

		if def.on_use then
			local on_use = def.on_use
			local new_stack = on_use(itemstack, player, pointed)
			if new_stack then
				return new_stack
			end
		end

		local player_name = player:get_player_name()

		local init_left_page, init_right_page = libri_codex.get_page(def.initial_page)
		local animation = table.copy(animated_book_form)
		table.insert(animation, libri_codex.get_open_animation(
				init_left_page,
				init_right_page
			)
		)
		table.insert(animation, button_last)
		table.insert(animation, button_next)

		local formname = name .. "_open"
		minetest.show_formspec(player_name, formname, table.concat(animation, ""))
		session_manager:start_session(player_name, formname, itemstack)

		return initial_stack
	end

	minetest.register_craftitem(name, {
		description = def.description or "Libri Dubius",
		inventory_image = "libri_codex_default.png",
		stack_max = 1,
		groups = {book = 1},

		on_place = on_open,
		on_secondary_use = on_open
	})

	minetest.register_on_player_receive_fields(function(player, formname, fields)
		local player_name = player and player:get_player_name()

		if not formname:match("^" .. name) then return end

		local current_session = libri_codex.players[player_name]
		local page_index = current_session.page_index
		local itemstack = current_session.itemstack

		if not itemstack
		or fields.quit
		or fields.key_enter then
			current_session:end_session()
			return
		end

		local pages = libri_codex.get_pages_from_book(itemstack)

		if fields[name:split(":")[2] .. "_button_last"]
		and page_index > 1 then
			local new_index = page_index - 1
			local old_page = pages[page_index]
			local new_page = pages[new_index]

			local old_left, old_right = libri_codex.get_page(old_page)
			local new_left, new_right = libri_codex.get_page(new_page)

			local animation = table.copy(animated_book_form)
			table.insert(animation, libri_codex.get_last_page_animation(
					new_left,
					new_right,
					old_left,
					old_right
				)
			)
			table.insert(animation, button_last)
			table.insert(animation, button_next)

			formname = name .. "_last"
			minetest.show_formspec(player_name, formname, table.concat(animation, ""))
			current_session:update({
				formname = formname,
				page_index = new_index,
				time_on_page = 0
			})
			return
		end

		if fields[name:split(":")[2] .. "_button_next"]
		and page_index < #pages then
			local new_index = page_index + 1
			local old_page = pages[page_index]
			local new_page = pages[new_index]

			local old_left, old_right = libri_codex.get_page(old_page)
			local new_left, new_right = libri_codex.get_page(new_page)


			local animation = table.copy(animated_book_form)
			table.insert(animation, libri_codex.get_next_page_animation(
					old_left,
					old_right,
					new_left,
					new_right
				)
			)
			table.insert(animation, button_last)
			table.insert(animation, button_next)

			formname = name .. "_next"
			minetest.show_formspec(player_name, formname, table.concat(animation, ""))
			current_session:update({
				formname = formname,
				page_index = new_index,
				time_on_page = 0
			})
			return
		end
	end)
end

-- BookStack API

function libri_codex.add_page_to_book(itemstack, name, index)
	if not itemstack
	or not itemstack:get_meta()
	or not libri_codex.registered_pages[name] then
		return itemstack
	end

	local current_pages = core.deserialize(itemstack:get_meta():get_string("libri_pages")) or {}

	table.insert(current_pages, (index or #current_pages + 1), name)

	itemstack:get_meta():set_string("libri_pages", core.serialize(current_pages))

	return itemstack
end

function libri_codex.get_pages_from_book(itemstack)
	if not itemstack
	or not itemstack:get_meta() then
		return {}
	end

	local current_pages = itemstack:get_meta():get_string("libri_pages")
	if current_pages == "" then return {} end -- error?

	return core.deserialize(current_pages) or {}
end

-- Pages

libri_codex.registered_pages = {}

function libri_codex.register_page(name, def)
	local new_page = def or {}

	new_page.left_base = new_page.left_base or "libri_codex_parchment.png"
	new_page.right_base = new_page.right_base or "libri_codex_parchment.png^[transformFX"

	new_page.draw = new_page.draw or function(left_page, right_page)

		return new_page.left_base, new_page.right_base
	end

	libri_codex.registered_pages[name] = new_page
end

function libri_codex.get_page(name)
	local def = libri_codex.registered_pages[name]
	if not def then return end

	if def.cached_render then
		return unpack(def.cached_render)
	end

	local left_page = page_creator:create({base_texture = def.left_base})
	local right_page = page_creator:create({base_texture = def.right_base})

	def.draw(left_page, right_page)

	left_page = left_page:render()
	right_page = right_page:render()

	def.cached_render = {left_page, right_page}
	return left_page, right_page
end

libri_codex.register_page("libri_codex:blank")
