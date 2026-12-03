extends Node

var _cache: Dictionary = {}

# Compact 5x7 uppercase bitmap font for crystal-clear tile & card rendering
const FONT5X7: Dictionary = {
	"A": ["01110","10001","10001","11111","10001","10001","10001"],
	"B": ["11110","10001","10001","11110","10001","10001","11110"],
	"C": ["01111","10000","10000","10000","10000","10000","01111"],
	"D": ["11110","10001","10001","10001","10001","10001","11110"],
	"E": ["11111","10000","10000","11110","10000","10000","11111"],
	"F": ["11111","10000","10000","11110","10000","10000","10000"],
	"G": ["01111","10000","10000","10111","10001","10001","01110"],
	"H": ["10001","10001","10001","11111","10001","10001","10001"],
	"I": ["11111","00100","00100","00100","00100","00100","11111"],
	"J": ["00111","00010","00010","00010","10010","10010","01100"],
	"K": ["10001","10010","10100","11000","10100","10010","10001"],
	"L": ["10000","10000","10000","10000","10000","10000","11111"],
	"M": ["10001","11011","10101","10001","10001","10001","10001"],
	"N": ["10001","11001","10101","10011","10001","10001","10001"],
	"O": ["01110","10001","10001","10001","10001","10001","01110"],
	"P": ["11110","10001","10001","11110","10000","10000","10000"],
	"Q": ["01110","10001","10001","10001","10101","10010","01101"],
	"R": ["11110","10001","10001","11110","10100","10010","10001"],
	"S": ["01111","10000","10000","01110","00001","00001","11110"],
	"T": ["11111","00100","00100","00100","00100","00100","00100"],
	"U": ["10001","10001","10001","10001","10001","10001","01110"],
	"V": ["10001","10001","10001","10001","10001","01010","00100"],
	"W": ["10001","10001","10001","10001","10101","11011","10001"],
	"X": ["10001","10001","01010","00100","01010","10001","10001"],
	"Y": ["10001","10001","01010","00100","00100","00100","00100"],
	"Z": ["11111","00001","00010","00100","01000","10000","11111"],
	"0": ["01110","10011","10101","10101","11001","10001","01110"],
	"1": ["00100","01100","00100","00100","00100","00100","01110"],
	"2": ["01110","10001","00001","00110","01000","10000","11111"],
	"3": ["11110","00001","00001","01110","00001","00001","11110"],
	"4": ["00010","00110","01010","10010","11111","00010","00010"],
	"5": ["11111","10000","11110","00001","00001","10001","01110"],
	"6": ["01110","10000","11110","10001","10001","10001","01110"],
	"7": ["11111","00001","00010","00100","01000","01000","01000"],
	"8": ["01110","10001","10001","01110","10001","10001","01110"],
	"9": ["01110","10001","10001","01111","00001","00001","01110"],
	"-": ["00000","00000","00000","11111","00000","00000","00000"],
	".": ["00000","00000","00000","00000","00000","01100","01100"],
	"(": ["00010","00100","01000","01000","01000","00100","00010"],
	")": ["01000","00100","00010","00010","00010","00100","01000"],
	"&": ["01100","10010","10100","01000","10101","10010","01101"],
	"?": ["01110","10001","00010","00100","00100","00000","00100"],
	" ": ["00000","00000","00000","00000","00000","00000","00000"],
}

func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var rx0: int = clampi(x0, 0, iw)
	var ry0: int = clampi(y0, 0, ih)
	var rx1: int = clampi(x0 + w, 0, iw)
	var ry1: int = clampi(y0 + h, 0, ih)
	for y in range(ry0, ry1):
		for x in range(rx0, rx1):
			img.set_pixel(x, y, col)

func _fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var x0: int = maxi(0, int(cx - r - 1.0))
	var y0: int = maxi(0, int(cy - r - 1.0))
	var x1: int = mini(iw - 1, int(cx + r + 1.0))
	var y1: int = mini(ih - 1, int(cy + r + 1.0))
	var r2: float = r * r
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var d2: float = dx * dx + dy * dy
			if d2 <= r2:
				if col.a >= 0.99:
					img.set_pixel(x, y, col)
				else:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(col))

func _draw_ring(img: Image, cx: float, cy: float, r_out: float, r_in: float, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var x0: int = maxi(0, int(cx - r_out - 1.0))
	var y0: int = maxi(0, int(cy - r_out - 1.0))
	var x1: int = mini(iw - 1, int(cx + r_out + 1.0))
	var y1: int = mini(ih - 1, int(cy + r_out + 1.0))
	var ro2: float = r_out * r_out
	var ri2: float = r_in * r_in
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var d2: float = dx * dx + dy * dy
			if d2 <= ro2 and d2 >= ri2:
				img.set_pixel(x, y, col)

func _draw_text_centered(img: Image, txt: String, cy: int, scale_px: int, col: Color) -> void:
	var s: String = txt.to_upper()
	var char_w: int = 6 * scale_px
	var total_w: int = s.length() * char_w - scale_px
	var start_x: int = (img.get_width() - total_w) / 2
	var cur_x: int = start_x
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		var glyph: Array = FONT5X7.get(ch, FONT5X7[" "])
		for gy in range(7):
			var row: String = str(glyph[gy])
			for gx in range(5):
				if row.substr(gx, 1) == "1":
					_fill_rect(img, cur_x + gx * scale_px, cy + gy * scale_px, scale_px, scale_px, col)
		cur_x += char_w

func make_tile_texture(space: Dictionary, board_col: Color) -> ImageTexture:
	var idx: int = int(space["idx"])
	var is_corner: bool = (idx % 10 == 0)
	var w: int = 256 if is_corner else 176
	var h: int = 256
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("C2E0C5"))
	# Crisp black outer border
	var blk = Color("161A1E")
	_fill_rect(img, 0, 0, w, 5, blk)
	_fill_rect(img, 0, h - 5, w, 5, blk)
	_fill_rect(img, 0, 0, 5, h, blk)
	_fill_rect(img, w - 5, 0, 5, h, blk)

	var stype: String = str(space.get("type", ""))
	if stype == "street":
		var gcol: Color = WorldMaps.GROUP_COLORS.get(str(space.get("group", "")), Color("4488CC"))
		_fill_rect(img, 4, 4, w - 8, 52, gcol)
		_fill_rect(img, 4, 56, w - 8, 4, blk)
		var lines: PackedStringArray = str(space.get("name", "")).split("\n")
		var y_pos: int = 76
		for ln in lines:
			var sc: int = 2 if ln.length() <= 11 else 1
			_draw_text_centered(img, ln, y_pos, sc, blk)
			y_pos += 20
		_draw_text_centered(img, "M" + str(int(space.get("price", 100))), h - 34, 2, blk)
	elif stype == "station":
		var lines: PackedStringArray = str(space.get("name", "")).split("\n")
		var y_pos: int = 18
		for ln in lines:
			var sc: int = 2 if ln.length() <= 10 else 1
			_draw_text_centered(img, ln, y_pos, sc, blk)
			y_pos += 18
		# Crisp black locomotive silhouette
		_fill_rect(img, 46, 126, 84, 34, blk)
		_fill_rect(img, 92, 98, 36, 30, blk)
		_fill_rect(img, 54, 102, 16, 26, blk)
		_fill_rect(img, 48, 96, 28, 8, blk)
		_fill_circle(img, 62.0, 166.0, 14.0, blk)
		_fill_circle(img, 96.0, 166.0, 14.0, blk)
		_fill_circle(img, 122.0, 166.0, 11.0, blk)
		_fill_circle(img, 62.0, 166.0, 5.0, board_col)
		_fill_circle(img, 96.0, 166.0, 5.0, board_col)
		_draw_text_centered(img, "M200", h - 34, 2, blk)
	elif stype == "utility":
		var lines: PackedStringArray = str(space.get("name", "")).split("\n")
		var y_pos: int = 20
		for ln in lines:
			_draw_text_centered(img, ln, y_pos, 2, blk)
			y_pos += 20
		if idx == 12:
			# Electric bulb
			_fill_circle(img, w * 0.5, 134.0, 34.0, Color("FFF176"))
			_draw_ring(img, w * 0.5, 134.0, 34.0, 30.0, blk)
			_fill_rect(img, int(w * 0.5) - 14, 164, 28, 18, Color("90A4AE"))
			_fill_rect(img, int(w * 0.5) - 10, 182, 20, 6, blk)
		else:
			# Water faucet
			_fill_rect(img, 56, 126, 64, 16, Color("90A4AE"))
			_fill_rect(img, 108, 126, 16, 34, Color("78909C"))
			_fill_rect(img, 76, 102, 24, 10, Color("4FC3F7"))
			_fill_rect(img, 84, 110, 8, 18, blk)
			_fill_circle(img, 116.0, 174.0, 9.0, Color("29B6F6"))
		_draw_text_centered(img, "M150", h - 34, 2, blk)
	elif stype == "chance":
		_draw_text_centered(img, "CHANCE", 22, 2, blk)
		var qcol: Color = space.get("chance_col", Color("E5398D"))
		_draw_text_centered(img, "?", 86, 14, qcol)
	elif stype == "chest":
		_draw_text_centered(img, "COMMUNITY", 18, 2, blk)
		_draw_text_centered(img, "CHEST", 38, 2, blk)
		_fill_rect(img, 42, 110, 92, 54, Color("29B6F6"))
		_fill_rect(img, 42, 110, 92, 8, blk)
		_fill_rect(img, 42, 160, 92, 6, blk)
		_fill_rect(img, 78, 126, 20, 18, Color("FFD54F"))
		_fill_rect(img, 56, 94, 64, 16, Color("81D4FA"))
	elif stype == "tax":
		var lines: PackedStringArray = str(space.get("name", "")).split("\n")
		var y_pos: int = 22
		for ln in lines:
			_draw_text_centered(img, ln, y_pos, 2, blk)
			y_pos += 20
		if idx == 38:
			# Super tax diamond ring
			_draw_ring(img, w * 0.5, 142.0, 30.0, 22.0, Color("F5C428"))
			_fill_circle(img, w * 0.5, 108.0, 12.0, Color("81D4FA"))
		else:
			_fill_rect(img, int(w * 0.5) - 18, 120, 36, 36, blk)
			_fill_rect(img, int(w * 0.5) - 10, 128, 20, 20, board_col)
		_draw_text_centered(img, "PAY M" + str(int(space.get("price", 100))), h - 34, 2, blk)
	elif stype == "go":
		_draw_text_centered(img, "COLLECT", 26, 2, blk)
		_draw_text_centered(img, "M200 SALARY", 48, 2, blk)
		_draw_text_centered(img, "GO", 96, 8, Color("E51C24"))
		# Red arrow at bottom
		_fill_rect(img, 64, 198, 132, 18, Color("E51C24"))
		for k in range(22):
			_fill_rect(img, 36 + k, 207 - k, 2, k * 2, Color("E51C24"))
	elif stype == "jail":
		_fill_rect(img, 86, 4, 166, 166, Color("F58220"))
		_fill_rect(img, 86, 168, 166, 4, blk)
		_fill_rect(img, 86, 4, 4, 168, blk)
		_fill_rect(img, 106, 24, 126, 126, Color("FFFFFF"))
		for b in range(5):
			_fill_rect(img, 122 + b * 22, 24, 6, 126, blk)
		_draw_text_centered(img, "JUST VISITING", 206, 2, blk)
	elif stype == "parking":
		_draw_text_centered(img, "FREE", 24, 3, blk)
		_fill_rect(img, 68, 96, 120, 52, Color("E51C24"))
		_fill_rect(img, 88, 72, 80, 30, Color("E51C24"))
		_fill_rect(img, 98, 78, 60, 18, Color("B3E5FC"))
		_fill_circle(img, 96.0, 154.0, 16.0, blk)
		_fill_circle(img, 160.0, 154.0, 16.0, blk)
		_draw_text_centered(img, "PARKING", 196, 3, blk)
	elif stype == "go_jail":
		_draw_text_centered(img, "GO TO", 26, 3, blk)
		_fill_circle(img, 128.0, 124.0, 40.0, Color("1976D2"))
		_fill_rect(img, 98, 86, 60, 22, Color("0D47A1"))
		_fill_circle(img, 128.0, 128.0, 22.0, Color("FFE0B2"))
		_draw_text_centered(img, "JAIL", 196, 3, blk)

	return ImageTexture.create_from_image(img)

func make_menu_backdrop() -> ImageTexture:
	if _cache.has("menu_bg"):
		return _cache["menu_bg"]
	# Bright silver-blue frosted geometric low-poly triangle backdrop matching Marmalade UI
	var w: int = 320
	var h: int = 180
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var top_l = Color("B8D3EB")
	var top_r = Color("D5E6F6")
	var bot_l = Color("DAE8F5")
	var bot_r = Color("F2F7FC")
	for y in range(h):
		var ty: float = float(y) / float(h)
		for x in range(w):
			var tx: float = float(x) / float(w)
			var base: Color = top_l.lerp(top_r, tx).lerp(bot_l.lerp(bot_r, tx), ty)
			# Subtle geometric triangle facets
			var cell_x: int = x / 28
			var cell_y: int = y / 28
			var lx: int = x % 28
			var ly: int = y % 28
			var tri: int = 1 if (lx + ly) > 28 else 0
			var hash_v: float = fmod(sin(float(cell_x * 17 + cell_y * 31 + tri * 7)) * 43758.5, 1.0)
			var delta: float = (abs(hash_v) - 0.5) * 0.065
			img.set_pixel(x, y, Color(clampf(base.r + delta, 0.0, 1.0), clampf(base.g + delta, 0.0, 1.0), clampf(base.b + delta, 0.0, 1.0), 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache["menu_bg"] = tex
	return tex

func get_hud_icon(icon_name: String) -> Texture2D:
	if icon_name == "mr_monopoly":
		var real_mm: Texture2D = load_asset_texture("res://assets/ui/mr_monopoly.png")
		if real_mm != null:
			return real_mm
	var key: String = "icon_" + icon_name
	if _cache.has(key):
		return _cache[key]
	var sz: int = 96
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var red = Color("E51C24")
	var wht = Color("FFFFFF")
	var dark = Color("2A2F36")
	match icon_name:
		"gear":
			_fill_circle(img, 48.0, 48.0, 26.0, wht)
			for a in range(8):
				var ang: float = float(a) * TAU / 8.0
				_fill_circle(img, 48.0 + cos(ang) * 28.0, 48.0 + sin(ang) * 28.0, 8.0, wht)
			_fill_circle(img, 48.0, 48.0, 12.0, dark)
		"back":
			_fill_rect(img, 36, 40, 34, 16, wht)
			for k in range(22):
				_fill_rect(img, 20 + k, 48 - k, 2, k * 2, wht)
		"trade":
			_fill_rect(img, 20, 38, 30, 18, red)
			_fill_rect(img, 46, 42, 30, 18, red)
			_fill_circle(img, 48.0, 48.0, 14.0, red)
			_fill_rect(img, 38, 45, 20, 4, wht)
		"mortgage":
			_fill_rect(img, 24, 28, 28, 38, red)
			_fill_rect(img, 28, 34, 20, 26, wht)
			_fill_rect(img, 46, 36, 28, 38, red)
			_draw_text_centered(img, "M", 48, 2, wht)
		"buy_house":
			for k in range(22):
				_fill_rect(img, 48 - k, 24 + k, k * 2, 2, red)
			_fill_rect(img, 30, 46, 36, 28, red)
			_fill_rect(img, 45, 52, 6, 16, wht)
			_fill_rect(img, 40, 57, 16, 6, wht)
		"sell_house":
			for k in range(22):
				_fill_rect(img, 48 - k, 24 + k, k * 2, 2, red)
			_fill_rect(img, 30, 46, 36, 28, red)
			_fill_rect(img, 40, 57, 16, 6, wht)
		"chat":
			_fill_circle(img, 48.0, 44.0, 24.0, red)
			_fill_rect(img, 34, 38, 28, 5, wht)
			_fill_rect(img, 34, 48, 18, 5, wht)
		"mr_monopoly":
			# Stylized cheerful Mr. Monopoly mascot (top hat, mustache, tuxedo, bowtie)
			_fill_rect(img, 30, 8, 36, 22, dark)
			_fill_rect(img, 20, 28, 56, 6, dark)
			_fill_circle(img, 48.0, 48.0, 18.0, Color("FFE0B2"))
			_fill_circle(img, 42.0, 44.0, 3.0, dark)
			_fill_circle(img, 54.0, 44.0, 3.0, dark)
			_fill_rect(img, 34, 52, 28, 7, wht)
			_fill_rect(img, 28, 66, 40, 24, dark)
			_fill_rect(img, 42, 66, 12, 16, wht)
			_fill_rect(img, 40, 68, 16, 6, red)
		"banknote":
			_fill_rect(img, 10, 26, 76, 44, Color("F3E6C0"))
			_fill_rect(img, 14, 30, 68, 36, Color("FAF4DC"))
			_draw_ring(img, 48.0, 48.0, 14.0, 11.0, Color("5A4A28"))
			_draw_text_centered(img, "100", 42, 2, Color("3A3018"))
		"trophy":
			_fill_rect(img, 30, 22, 36, 28, Color("F5C428"))
			_fill_circle(img, 48.0, 48.0, 18.0, Color("F5C428"))
			_fill_rect(img, 44, 60, 8, 14, Color("D49E18"))
			_fill_rect(img, 32, 74, 32, 8, Color("5A3A22"))
	var tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

func make_dice_face_texture(val: int, skin: Dictionary) -> ImageTexture:
	var key: String = "die2_" + str(skin["id"]) + "_" + str(val)
	if _cache.has(key):
		return _cache[key]
	var sz: int = 256
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var body: Color = skin["body"]
	var pip: Color = skin["pip"]
	var rim: Color = skin["rim"]
	var sid: String = str(skin["id"])
	var style: String = str(skin.get("style", "pips"))

	# Rich shaded base gradient (holographic rainbow, marble veins, or glossy beveled tint)
	for y in range(sz):
		var fy: float = float(y) / float(sz)
		for x in range(sz):
			var fx: float = float(x) / float(sz)
			var dx: float = abs(fx - 0.5) * 2.0
			var dy: float = abs(fy - 0.5) * 2.0
			var edge_d: float = maxf(dx, dy)
			var c: Color = body
			if sid == "holo":
				c = Color.from_hsv(fmod(fx * 0.65 + fy * 0.45 + 0.52, 1.0), 0.45, 0.96)
			elif sid == "bat_marble" or sid == "emerald_gem":
				var vein: float = sin(fx * 14.0 + sin(fy * 10.0) * 2.2) * 0.08
				c = Color(clampf(body.r + vein, 0.0, 1.0), clampf(body.g + vein * 1.1, 0.0, 1.0), clampf(body.b + vein * 1.2, 0.0, 1.0), 1.0)
			if edge_d > 0.84:
				c = c.lerp(rim, clampf((edge_d - 0.84) / 0.16, 0.0, 0.88))
			else:
				# Subtle center specular dome shading
				var dome: float = clampf(1.0 - (dx * dx + dy * dy) * 0.18, 0.82, 1.04)
				c = Color(clampf(c.r * dome, 0.0, 1.0), clampf(c.g * dome, 0.0, 1.0), clampf(c.b * dome, 0.0, 1.0), 1.0)
			img.set_pixel(x, y, c)

	# Ornate inner border / Art-Deco geometric gold / Kintsugi cracks
	if sid == "art_deco":
		for k in range(28, sz - 28, 32):
			_fill_rect(img, k, 24, 3, sz - 48, rim)
			_fill_rect(img, 24, k, sz - 48, 3, rim)
		_fill_rect(img, 36, 36, sz - 72, sz - 72, body)
		_draw_ring(img, 128.0, 128.0, 86.0, 80.0, rim)
	elif sid == "clockwork":
		_draw_ring(img, 128.0, 128.0, 98.0, 90.0, rim)
		_draw_ring(img, 128.0, 128.0, 84.0, 80.0, rim)
		for t in range(12):
			var a: float = float(t) * TAU / 12.0
			_fill_circle(img, 128.0 + cos(a) * 92.0, 128.0 + sin(a) * 92.0, 5.0, rim)
	elif sid == "porcelain":
		# Blue Sketch corner flourishes matching reference 46947.jpg!
		_draw_ring(img, 40.0, 40.0, 22.0, 16.0, pip)
		_draw_ring(img, 216.0, 40.0, 22.0, 16.0, pip)
		_draw_ring(img, 40.0, 216.0, 22.0, 16.0, pip)
		_draw_ring(img, 216.0, 216.0, 22.0, 16.0, pip)
	elif style == "kintsugi":
		for k in range(20, sz - 20):
			var ky: int = int(128.0 + sin(float(k) * 0.045) * 44.0)
			_fill_rect(img, k, ky, 4, 4, rim)

	if style == "numbers":
		_draw_text_centered(img, str(val), 74, 18, pip)
	elif style == "bat" and val == 1:
		# Iconic Bat Marble golden moon & dark bat silhouette!
		_fill_circle(img, 128.0, 128.0, 62.0, pip)
		_draw_ring(img, 128.0, 128.0, 66.0, 60.0, rim)
		_fill_circle(img, 128.0, 130.0, 20.0, body)
		_fill_rect(img, 76, 114, 104, 18, body)
		_fill_circle(img, 98.0, 140.0, 16.0, pip)
		_fill_circle(img, 158.0, 140.0, 16.0, pip)
	else:
		# Carved 3D-shaded glossy pips with dark bevel shadow & top-left specular dot
		var p_map: Dictionary = {
			1: [[128, 128]],
			2: [[68, 68], [188, 188]],
			3: [[64, 64], [128, 128], [192, 192]],
			4: [[68, 68], [188, 68], [68, 188], [188, 188]],
			5: [[64, 64], [192, 64], [128, 128], [64, 192], [192, 192]],
			6: [[68, 56], [188, 56], [68, 128], [188, 128], [68, 200], [188, 200]],
		}
		var pts: Array = p_map.get(val, [[128, 128]])
		var rad: float = 28.0 if val == 1 else 22.0
		var shadow_c: Color = body.darkened(0.45)
		var hi_c: Color = pip.lightened(0.42)
		for pt in pts:
			var px: float = float(pt[0])
			var py: float = float(pt[1])
			_fill_circle(img, px + 3.0, py + 3.0, rad + 3.0, shadow_c)
			_fill_circle(img, px, py, rad, pip)
			_fill_circle(img, px - rad * 0.28, py - rad * 0.28, rad * 0.28, hi_c)

	var tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

func make_wood_texture(base: Color) -> ImageTexture:
	var key: String = "wood_" + base.to_html()
	if _cache.has(key):
		return _cache[key]
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var g: float = sin(float(y) * 0.25 + sin(float(x) * 0.06) * 2.5) * 0.06
			img.set_pixel(x, y, Color(clampf(base.r + g, 0.0, 1.0), clampf(base.g + g * 0.8, 0.0, 1.0), clampf(base.b + g * 0.6, 0.0, 1.0), 1.0))
	var tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

func make_highway_texture() -> ImageTexture:
	if _cache.has("highway"):
		return _cache["highway"]
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("3B4048"))
	_fill_rect(img, 0, 0, 8, 128, Color("8A929A"))
	_fill_rect(img, 120, 0, 8, 128, Color("8A929A"))
	_fill_rect(img, 60, 0, 8, 128, Color("E5B62A"))
	for y in range(0, 128, 32):
		_fill_rect(img, 32, y + 6, 4, 16, Color("EEF2F6"))
		_fill_rect(img, 92, y + 6, 4, 16, Color("EEF2F6"))
	var tex = ImageTexture.create_from_image(img)
	_cache["highway"] = tex
	return tex

func load_asset_texture(res_path: String) -> Texture2D:
	var key: String = "asset_" + res_path
	if _cache.has(key):
		return _cache[key]
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is Texture2D:
			_cache[key] = loaded
			return loaded
	return null

func get_hero_art(kind: String) -> Texture2D:
	if kind == "dice":
		return load_asset_texture("res://assets/ui/hero_dice.jpg")
	return load_asset_texture("res://assets/ui/hero_city.jpg")

func get_pbr_tex(filename: String) -> Texture2D:
	return load_asset_texture("res://assets/pbr/" + filename)

func make_city_plaza_texture() -> ImageTexture:
	if _cache.has("city_plaza"):
		return _cache["city_plaza"]
	var sz: int = 512
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	# Rich dark urban asphalt base
	img.fill(Color("323840"))
	# Sidewalk city blocks (warm slate-concrete)
	var sw = Color("5C646E")
	var pad = Color("4A525B")
	var blocks: Array = [
		[18, 18, 140, 140], [186, 18, 140, 140], [354, 18, 140, 140],
		[18, 186, 140, 140], [354, 186, 140, 140],
		[18, 354, 140, 140], [186, 354, 140, 140], [354, 354, 140, 140],
	]
	for b in blocks:
		_fill_rect(img, b[0], b[1], b[2], b[3], sw)
		_fill_rect(img, b[0] + 6, b[1] + 6, b[2] - 12, b[3] - 12, pad)
	# Central lush park block
	_fill_rect(img, 182, 182, 148, 148, Color("4A7C3A"))
	_fill_rect(img, 192, 192, 128, 128, Color("589242"))
	# Park stone walkways
	_fill_rect(img, 248, 184, 16, 144, Color("C2B9A5"))
	_fill_rect(img, 184, 248, 144, 16, Color("C2B9A5"))
	_fill_circle(img, 256.0, 256.0, 26.0, Color("C2B9A5"))
	# White dashed road centerlines & crosswalk stripes
	var wht = Color("D8E0E8")
	for k in range(0, sz, 24):
		_fill_rect(img, 171, k + 4, 2, 12, wht)
		_fill_rect(img, 339, k + 4, 2, 12, wht)
		_fill_rect(img, k + 4, 171, 12, 2, wht)
		_fill_rect(img, k + 4, 339, 12, 2, wht)
	var tex = ImageTexture.create_from_image(img)
	_cache["city_plaza"] = tex
	return tex

func make_rail_track_texture() -> ImageTexture:
	if _cache.has("rail_track"):
		return _cache["rail_track"]
	var img = Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("685543"))
	for y in range(0, 128, 16):
		_fill_rect(img, 8, y + 3, 48, 7, Color("4A3828"))
	_fill_rect(img, 14, 0, 5, 128, Color("AEB8C2"))
	_fill_rect(img, 45, 0, 5, 128, Color("AEB8C2"))
	var tex = ImageTexture.create_from_image(img)
	_cache["rail_track"] = tex
	return tex
