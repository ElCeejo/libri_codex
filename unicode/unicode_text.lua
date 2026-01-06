-- Unicode to Texture rendering
-- Huge thanks to erlehmann!

local modpath = minetest.get_modpath(minetest.get_current_modname())

local font = unicode_text.hexfont({
	background_color = { 0, 0, 0, 0 },
	foreground_color = { 255, 255, 255, 255 },
	kerning = true,
   }
)

font:load_glyphs(
   io.lines(modpath .. "/unicode/unifont.hex")
)
font:load_glyphs(
   io.lines(modpath .. "/unicode/unifont_upper.hex")
)
font:load_glyphs(
   io.lines(modpath .. "/unicode/plane00csur.hex")
)
font:load_glyphs(
   io.lines(modpath .. "/unicode/plane0Fcsur.hex")
)

local function wrap_text_by_chars(text, max_chars)
	local lines = {}
	local line = ""

	for word in text:gmatch("%S+") do
		if #line == 0 then
			line = word
		elseif #line + 1 + #word <= max_chars then
			line = line .. " " .. word
		else
			table.insert(lines, line)
			line = word
		end
	end

	if line ~= "" then
		table.insert(lines, line)
	end

	return table.concat(lines, "\n")
end


function libri_codex.text_to_texture(text, hex_color)
	local image = tga_encoder.image(font:render_text(wrap_text_by_chars(text, 32)))
	image:encode({
		colormap = {},
		compression = "RLE",
		color_format = "B8G8R8A8",
	})
	local height = image.height
	local width = image.width
	local image_string = core.encode_base64(image.data)
	return "\\[png\\:" .. image_string .. "\\^\\[multiply\\:" .. (hex_color or "#000000"), width, height
end
