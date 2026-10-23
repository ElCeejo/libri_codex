-- Page creation

local modpath = minetest.get_modpath(minetest.get_current_modname())

dofile(modpath .. "/unicode/unicode_text.lua")

local function escape_combine(tex)
	return (tex:gsub("[\\^:]", "\\%0"))
end

local function combine(w, h, x, y, tex)
	return string.format("[combine:%dx%d:%d,%d=%s", w, h, x, y, escape_combine(tex))
end

local unknown_image = "unknown_node.png"

local width = 256
local height = 320

local page = {}
page.__index = page

function page:create(spec)
	local new_page = {}

	new_page.width = width
	new_page.height = height
	new_page.base_texture = spec.base_texture
	new_page.elements = {}

	return setmetatable(new_page, page)
end

function page:add_image(texture, pos, scale)
	local element_def = {}
	element_def.type = "image"

	if scale then
		texture = texture .. string.format("^[resize:%dx%d", scale.x, scale.y)
	end

	element_def.texture = texture
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0,
	}

	table.insert(self.elements, element_def)
end

function page:add_item_grid(items, pos, size, columns)
	local element_def = {}
	element_def.type = "item_grid"

	element_def.items = table.copy(items)
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0
	}
	element_def.size = size or 16
	element_def.columns = columns or 3

	table.insert(self.elements, element_def)
end

function page:add_text(text, pos, size, color)
	local element_def = {}
	element_def.type = "image"

	local max_characters = math.floor((width - pos.x) / (8 * (size or 1)))
	local rendered_text, width, height = libri_codex.text_to_texture(text, color, max_characters)

	element_def.texture = rendered_text .. string.format(
		"^[resize:%dx%d",
		width * (size or 1),
		height * (size or 1)
	)
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0
	}
	element_def.width = width
	element_def.height = height

	table.insert(self.elements, element_def)
end

local function get_tile_name(tile) -- TODO: See if there's anything else I've missed somehow
	return type(tile) == "table" and (tile.name or tile.image) or tile
end

function page:render_element(index)
	local element = self.elements[index]

	if element.type == "image" then
		return combine(
			self.width, self.height,
			element.pos.x, element.pos.y,
			element.texture
		)
	elseif element.type == "item_grid" then
		local texture = ""
		local column, row = 0, 0
		local size = element.size or 16
		local spacing = element.spacing or math.floor(size * 0.25)
		local columns = element.columns or 3

		for _, item in ipairs(element.items or {}) do
			local x = element.pos.x + column * (size + spacing)
			local y = element.pos.y + row * (size + spacing)

			local item_def = core.registered_items[item]
			local node_def = core.registered_nodes[item]

			local image

			if node_def then
				local tiles = node_def.tiles or {}
				local top = get_tile_name(tiles[1]) or unknown_image
				local side = get_tile_name(tiles[3] or tiles[#tiles]) or unknown_image
				image = core.inventorycube(top, side, side)
			elseif item_def then
				image = item_def.inventory_image
			else
				image = core.inventorycube("unknown_node.png", "unknown_node.png", "unknown_node.png")
			end
			
			image = image .. string.format("^[resize:%dx%d", size, size)

			texture = texture .. "^" .. combine(
				self.width, self.height,
				x, y,
				image
			)

			column = column + 1
			if column >= columns then
				column = 0
				row = row + 1
			end
		end

		return texture
	end

	return ""
end

function page:render()
	local output = self.base_texture


	for i, element in ipairs(self.elements) do
		output = output .. "^" .. self:render_element(i)
	end

	return output
end

return page
