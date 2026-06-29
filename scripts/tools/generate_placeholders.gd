@tool
extends EditorScript
## =================================================================
## Placeholder Sprite Generator — Hanjuku Hero Online
## =================================================================
##
## 実行方法:
##   1. Godot Editor でこのスクリプトを開く (scripts/tools/generate_placeholders.gd)
##   2. メニュー: Script > Run  (ショートカット: Ctrl+Shift+X)
##   3. Output パネルで進捗を確認
##   4. res://assets/ 以下に PNG 画像が生成される
##
## 生成物:
##   - assets/characters/{player,npc,generals,bosses}/*.png  (32x32 円形)
##   - assets/monsters/region1_pacifica/*.png                (32/48/64 四角)
##   - assets/ui/portraits/*.png                             (128x128)
##
## 参照: CLAUDE.md セクション5 (画像アセット仕様)
##       HANJUKU_HERO_ONLINE_SPEC セクション6
## =================================================================


# ─── 属性カラー (セクション5.3 / ユーザー指定) ─────────────────
const ELEMENT_COLORS := {
	"tech":  "#8B5CF6",
	"fire":  "#EF4444",
	"water": "#3B82F6",
	"earth": "#84CC16",
	"wind":  "#06B6D4",
	"light": "#FBBF24",
	"dark":  "#6B7280",
	"ice":   "#BAE6FD",
	"chaos": "#EC4899",
}

# ─── キャラクターデータ [id, 表示文字, HTMLカラー, サブフォルダ] ─────
# 陣営カラー:
#   主人公チーム  = #3B82F6 (青)
#   ネクサル地域1 = #EC4899 (ネオンピンク)
const CHARACTERS := [
	# 主人公チーム
	["rio",            "R", "#3B82F6", "player"],
	["nott",           "N", "#3B82F6", "npc"],
	# 地域1 ボス
	["boss_zenkai",    "Z", "#EC4899", "bosses"],
	# 地域1 幹部
	["off_kirisame",   "K", "#EC4899", "generals"],
	["off_haguruma",   "H", "#EC4899", "generals"],
	["off_yakihara",   "Y", "#EC4899", "generals"],
	["off_neongeisha", "G", "#EC4899", "generals"],
]

# ─── モンスターデータ [id, 属性, レアリティ, 表示文字] ──────────
# HANJUKU_HERO_ONLINE_SPEC セクション3.2 地域1
# レアリティ → サイズ: common/uncommon=32, rare=48, legendary=64
const MONSTERS := [
	["r1_neon_fox",     "tech",  "uncommon", "F"],
	["r1_drum_golem",   "earth", "common",   "G"],
	["r1_dragon_drone", "tech",  "rare",     "D"],
	["r1_mist_jelly",   "water", "common",   "J"],
	["r1_bamboo_blade", "wind",  "uncommon", "B"],
]

const RARITY_SIZES := {
	"common":    32,
	"uncommon":  32,
	"rare":      48,
	"legendary": 64,
}


# ─── 5x7 ピクセルフォント (A-Z, 0-9, _) ─────────────────────
# 各行は 5bit 幅: bit4=左端, bit0=右端
# 7 行で 1 グリフ
const FONT := {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0E],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"J": [0x07, 0x02, 0x02, 0x02, 0x02, 0x12, 0x0C],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x15, 0x13, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0E, 0x11, 0x10, 0x0E, 0x01, 0x11, 0x0E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x0A, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	"Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
	"3": [0x1F, 0x01, 0x02, 0x06, 0x01, 0x11, 0x0E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	"_": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F],
	" ": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
}


# =================================================================
# メイン
# =================================================================

func _run() -> void:
	print("========================================")
	print("  Placeholder Sprite Generator")
	print("========================================")

	_ensure_directories()

	var count := 0
	count += _generate_character_sprites()
	count += _generate_monster_sprites()
	count += _generate_portraits()

	print("----------------------------------------")
	print("  完了! %d 個の PNG を生成しました" % count)
	print("========================================")

	# エディタにファイルシステムの再スキャンを要求
	EditorInterface.get_resource_filesystem().scan()


func _ensure_directories() -> void:
	var dirs := [
		"res://assets/characters/player",
		"res://assets/characters/npc",
		"res://assets/characters/generals",
		"res://assets/characters/bosses",
		"res://assets/monsters/region1_pacifica",
		"res://assets/ui/portraits",
	]
	for d in dirs:
		DirAccess.make_dir_recursive_absolute(d)
	print("  ディレクトリ確認 OK")


# =================================================================
# 1. キャラクタースプライト (32x32 円形)
#    陣営色で塗りつぶした円 + 白文字の頭文字
# =================================================================

func _generate_character_sprites() -> int:
	print("\n[1/3] キャラクタースプライト (32x32)...")
	var generated := 0
	for data in CHARACTERS:
		var id: String       = data[0]
		var letter: String   = data[1]
		var color_hex: String = data[2]
		var subfolder: String = data[3]

		var color := Color(color_hex)
		var img := _make_circle_sprite(32, color, letter, 2)
		var path := "res://assets/characters/%s/%s.png" % [subfolder, id]
		var err := img.save_png(path)
		if err == OK:
			print("    OK  %s" % path)
			generated += 1
		else:
			push_warning("    FAIL %s (error %d)" % [path, err])
	return generated


func _make_circle_sprite(size: int, fill: Color, letter: String, font_scale: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	# 透明初期化 (RGBA8 のデフォルトは Color(0,0,0,0))

	var cx := size / 2.0
	var cy := size / 2.0
	var radius := size / 2.0 - 1.0
	var inner_r := radius - 1.5
	var outline_col := fill.darkened(0.3)

	for y in range(size):
		for x in range(size):
			var dx := float(x) + 0.5 - cx
			var dy := float(y) + 0.5 - cy
			var dist := sqrt(dx * dx + dy * dy)
			if dist <= inner_r:
				img.set_pixel(x, y, fill)
			elif dist <= radius:
				img.set_pixel(x, y, outline_col)

	# 中央に白い頭文字
	_draw_glyph_centered(img, letter, Color.WHITE, font_scale)

	# ハイライト (左上に小さな光沢)
	var hl_color := fill.lightened(0.4)
	for dy in range(3):
		for dx in range(3):
			var hx := int(cx) - 5 + dx
			var hy := int(cy) - 5 + dy
			var ddx := float(hx) + 0.5 - cx
			var ddy := float(hy) + 0.5 - cy
			if sqrt(ddx * ddx + ddy * ddy) < inner_r and hx >= 0 and hy >= 0:
				img.set_pixel(hx, hy, hl_color)

	return img


# =================================================================
# 2. モンスタースプライト (属性色の四角, レアリティ別サイズ)
#    common/uncommon = 32x32, rare = 48x48, legendary = 64x64
# =================================================================

func _generate_monster_sprites() -> int:
	print("\n[2/3] モンスタースプライト...")
	var generated := 0
	for data in MONSTERS:
		var id: String      = data[0]
		var element: String = data[1]
		var rarity: String  = data[2]
		var letter: String  = data[3]

		var size: int = RARITY_SIZES.get(rarity, 32)
		var color_hex: String = ELEMENT_COLORS.get(element, "#808080")
		var color := Color(color_hex)

		var font_scale := _font_scale_for_size(size)
		var img := _make_monster_sprite(size, color, letter, font_scale, rarity)
		var path := "res://assets/monsters/region1_pacifica/%s.png" % id
		var err := img.save_png(path)
		if err == OK:
			print("    OK  %s  (%dx%d, %s, %s)" % [path, size, size, rarity, element])
			generated += 1
		else:
			push_warning("    FAIL %s (error %d)" % [path, err])
	return generated


func _make_monster_sprite(size: int, fill: Color, letter: String, font_scale: int, rarity: String) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(fill)

	# 枠線
	var bw := 2 if size >= 48 else 1
	var border_col := fill.darkened(0.4)
	for y in range(size):
		for x in range(size):
			if x < bw or x >= size - bw or y < bw or y >= size - bw:
				img.set_pixel(x, y, border_col)

	# 内側グラデーション (上が明るく下が暗い)
	for y in range(bw, size - bw):
		var t := float(y - bw) / float(size - bw * 2)
		var row_col := fill.lightened(0.15 * (1.0 - t)).darkened(0.1 * t)
		for x in range(bw, size - bw):
			img.set_pixel(x, y, row_col)

	# レアリティインジケータ (右上の星)
	if rarity == "rare" or rarity == "legendary":
		var star_col := Color("#FBBF24") if rarity == "rare" else Color("#F59E0B")
		_draw_star(img, size - bw - 4, bw + 1, star_col, rarity)

	# 中央に白い文字
	_draw_glyph_centered(img, letter, Color.WHITE, font_scale)

	return img


func _draw_star(img: Image, cx: int, cy: int, color: Color, rarity: String) -> void:
	# rare: 小さい星マーク, legendary: 大きい星マーク
	var s := 3 if rarity == "rare" else 5
	var iw := img.get_width()
	var ih := img.get_height()
	# ダイヤモンド形状
	for dy in range(-s, s + 1):
		for dx in range(-s, s + 1):
			if abs(dx) + abs(dy) <= s:
				var px := cx + dx
				var py := cy + dy
				if px >= 0 and px < iw and py >= 0 and py < ih:
					img.set_pixel(px, py, color)


# =================================================================
# 3. ポートレート (128x128)
#    グラデーション背景 + 大きな頭文字 + 下部にID文字列
# =================================================================

func _generate_portraits() -> int:
	print("\n[3/3] ポートレート (128x128)...")
	var generated := 0
	for data in CHARACTERS:
		var id: String       = data[0]
		var letter: String   = data[1]
		var color_hex: String = data[2]

		var color := Color(color_hex)
		var img := _make_portrait(128, color, letter, id)
		var path := "res://assets/ui/portraits/%s_portrait.png" % id
		var err := img.save_png(path)
		if err == OK:
			print("    OK  %s" % path)
			generated += 1
		else:
			push_warning("    FAIL %s (error %d)" % [path, err])
	return generated


func _make_portrait(size: int, fill: Color, letter: String, id: String) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)

	# グラデーション背景 (上=明るい, 下=暗い)
	for y in range(size):
		var t := float(y) / float(size)
		var row_col := fill.lightened(0.1 * (1.0 - t)).darkened(0.4 * t)
		for x in range(size):
			img.set_pixel(x, y, row_col)

	# 枠線 (3px, 明るい色)
	var bw := 3
	var border_col := fill.lightened(0.3)
	for y in range(size):
		for x in range(size):
			if x < bw or x >= size - bw or y < bw or y >= size - bw:
				img.set_pixel(x, y, border_col)

	# 内枠線 (1px, 暗い色)
	var inner_border := fill.darkened(0.2)
	for y in range(bw, size - bw):
		for x in range(bw, size - bw):
			if x == bw or x == size - bw - 1 or y == bw or y == size - bw - 1:
				img.set_pixel(x, y, inner_border)

	# 大きな頭文字 (中央上寄り, scale=4 → 20x28px)
	var glyph_w := 5 * 4
	var glyph_h := 7 * 4
	var letter_x := (size - glyph_w) / 2
	var letter_y := (size - glyph_h) / 2 - 12
	_draw_glyph_at(img, letter.to_upper(), letter_x, letter_y, Color.WHITE, 4)

	# 文字の影 (1px offset)
	_draw_glyph_at(img, letter.to_upper(), letter_x + 1, letter_y + 1, Color(0, 0, 0, 0.3), 4)
	# 文字本体を上書き
	_draw_glyph_at(img, letter.to_upper(), letter_x, letter_y, Color.WHITE, 4)

	# 下部に ID テキスト (scale=1, 半透明白)
	var text := id.to_upper()
	var char_w := 6  # 5px glyph + 1px gap
	var text_total_w := text.length() * char_w - 1
	var text_x := (size - text_total_w) / 2
	var text_y := size - 18
	_draw_text(img, text, text_x, text_y, Color(1.0, 1.0, 1.0, 0.7), 1)

	# テキスト背景帯 (半透明黒)
	var band_y := text_y - 3
	var band_h := 7 + 6  # font height + padding
	for y in range(band_y, mini(band_y + band_h, size - bw)):
		for x in range(bw + 1, size - bw - 1):
			var existing := img.get_pixel(x, y)
			var blended := existing.blend(Color(0, 0, 0, 0.35))
			img.set_pixel(x, y, blended)

	# テキストを帯の上に再描画
	_draw_text(img, text, text_x, text_y, Color(1.0, 1.0, 1.0, 0.8), 1)

	return img


# =================================================================
# フォント描画ヘルパー
# =================================================================

func _draw_glyph_centered(img: Image, letter: String, color: Color, scale: int) -> void:
	var ch := letter.to_upper()
	if not FONT.has(ch):
		return
	var gw := 5 * scale
	var gh := 7 * scale
	var ox := (img.get_width() - gw) / 2
	var oy := (img.get_height() - gh) / 2
	_draw_glyph_at(img, ch, ox, oy, color, scale)


func _draw_glyph_at(img: Image, ch: String, ox: int, oy: int, color: Color, scale: int) -> void:
	if not FONT.has(ch):
		return
	var rows: Array = FONT[ch]
	var iw := img.get_width()
	var ih := img.get_height()

	for row_i in range(7):
		var bits: int = rows[row_i]
		for col_i in range(5):
			if bits & (1 << (4 - col_i)):
				for sy in range(scale):
					for sx in range(scale):
						var px := ox + col_i * scale + sx
						var py := oy + row_i * scale + sy
						if px >= 0 and px < iw and py >= 0 and py < ih:
							if color.a < 1.0:
								var existing := img.get_pixel(px, py)
								img.set_pixel(px, py, existing.blend(color))
							else:
								img.set_pixel(px, py, color)


func _draw_text(img: Image, text: String, x: int, y: int, color: Color, scale: int) -> void:
	var char_w := (5 + 1) * scale  # glyph width + 1px gap, scaled
	for i in range(text.length()):
		var ch := text[i]
		if FONT.has(ch):
			_draw_glyph_at(img, ch, x + i * char_w, y, color, scale)


func _font_scale_for_size(size: int) -> int:
	if size >= 64:
		return 4
	if size >= 48:
		return 3
	return 2
