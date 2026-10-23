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

local function utf8_len(str) return #str:gsub("[\128-\191]", "") end

local function wrap_text_by_chars(text, max_characters)
	local lines = {}
	local line = ""
	local line_len = 0

	for word in text:gmatch("%S+") do
		local word_len = utf8_len(word)

		if line_len == 0 then
			line, line_len = word, word_len
		elseif line_len + 1 + word_len <= max_characters then
			line, line_len = line .. " " .. word, line_len + 1 + word_len
		else
			table.insert(lines, line)
			line, line_len = word, word_len
		end
	end

	if line ~= "" then
		table.insert(lines, line)
	end

	return table.concat(lines, "\n")
end


function libri_codex.text_to_texture(text, hex_color, max_characters)
	local image = tga_encoder.image(
		font:render_text(wrap_text_by_chars(text, max_characters or 32))
	)
	image:encode({
		colormap = {},
		compression = "RLE",
		color_format = "B8G8R8A8",
	})
	local height = image.height
	local width = image.width
	local image_string = core.encode_base64(image.data)
	return "[png:" .. image_string .. "^[multiply:" .. (hex_color or "#000000"), width, height
end
