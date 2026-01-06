-- Page creation

local modpath = minetest.get_modpath(minetest.get_current_modname())

dofile(modpath .. "/unicode/unicode_text.lua")

local width = 256
local height = 320

local page = {}
page.__index = page

function page:create(spec)
	local t = {}

	t.width = width
	t.height = height
	t.base_texture = spec.base_texture
	t.elements = {}

	return setmetatable(t, page)
end

function page:draw(element)
	if not self.output then self.output = self.base_texture end

	self.output = self.output .. "^" .. element:render(self.width, self.height)
end

function page:add_image(texture, pos, scale)
	local element_def = {}
	element_def.type = "image"

	if scale then
		texture = string.format(texture .. "\\^[resize\\:%dx%d", scale.x, scale.y)
	end

	element_def.texture = texture
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0,
		z = pos.z or 0
	}

	table.insert(self.elements, element_def)
end

function page:add_item_grid(items, pos, size, columns)
	local element_def = {}
	element_def.type = "item_grid"

	element_def.items = table.copy(items)
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0,
		z = pos.z or 0
	}
	element_def.size = size or 16
	element_def.columns = columns or 3

	table.insert(self.elements, element_def)
end

function page:add_text(text, pos, size, color)
	local element_def = {}
	element_def.type = "text"

	local rendered_text, width, height = libri_codex.text_to_texture(text, color)

	element_def.texture = string.format(
		rendered_text .. "\\^[resize\\:%dx%d",
		width * (size or 1),
		height * (size or 1)
	)
	element_def.pos = {
		x = pos.x or 0,
		y = pos.y or 0,
		z = pos.z or 0
	}
	element_def.width = width
	element_def.height = height

	table.insert(self.elements, element_def)
end

function page:render_element(index)
	local ele = self.elements[index]

	if ele.type == "text" then
		return string.format(
			"[combine:%dx%d:%d,%d=%s",
			self.width, self.height,
			ele.pos.x, ele.pos.y,
			ele.texture
		)
	elseif ele.type == "image" then
		return string.format(
			"[combine:%dx%d:%d,%d=%s",
			self.width, self.height,
			ele.pos.x, ele.pos.y,
			ele.texture
		)
	elseif ele.type == "item_grid" then
		local tex = ""
		local col, row = 0, 0
		local size = ele.size or 16
		local spacing = ele.spacing or math.floor(size * 0.25)
		local cols = ele.columns or 3

		for _, item in ipairs(ele.items or {}) do
			local x = ele.pos.x + col * (size + spacing)
			local y = ele.pos.y + row * (size + spacing)

			local item_def = minetest.registered_items[item]
			local node_def = minetest.registered_nodes[item]

			local image

			if node_def
			and not node_def.inventory_image then
				local def_tiles = table.copy(node_def.tiles or node_def.textures)
				for i, tile in ipairs(def_tiles) do
					if tile.name then
						def_tiles[i] = tile.name
					end
				end
				image = minetest.inventorycube(def_tiles[1], def_tiles[3], def_tiles[3])
			elseif item_def then
				image = item_def.inventory_image
			else
				image = minetest.inventorycube("unknown_node.png", "unknown_node.png", "unknown_node.png")
			end

			image = string.format(image .. "\\^[resize\\:%dx%d", size, size)

			tex = tex .. string.format(
				"^[combine:%dx%d:%d,%d=%s",
				self.width, self.height,
				x, y,
				image
			)

			col = col + 1
			if col >= cols then
				col = 0
				row = row + 1
			end
		end

		return tex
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
