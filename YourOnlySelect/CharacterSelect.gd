extends "res://ui/CSS/CharacterSelect.gd"

# Your Only Select
# - Moves the roster into a column between the two fighters and
#   restyles the buttons the game creates (it never replaces them, so other
#   mods' buttons, the search box and Random keep working).
# - Each fighter's side: "P1"/"P2" on top, styles buttons at the bottom, and
#   the character's wordmark animating in under their art.
# - Local matches: click a fighter's side to deselect that pick.
# - Filter button: show everyone, favorites, base or modded characters.
# - Mod Options > Your Only Select: roster columns (2-4), portrait opacity.

const ST = preload("res://YourOnlySelect/Style.gd")
const TD = preload("res://YourOnlySelect/TileDecor.gd")
const Wordmark = preload("res://YourOnlySelect/Wordmark.gd")
const LateProcess = preload("res://YourOnlySelect/LateProcess.gd")

const TILE_HEIGHT = 34
# the center column, centred on the screen (x 196-444)
const COL_X = 196
const COL_W = 248
const GRID_WIDTH = COL_W - 7 # minus the scrollbar
const DEFAULT_COLUMNS = 4
const DEFAULT_OPACITY = 70
const FRAMING_FIT = 0     # Mod Options "Portrait framing" index
const FRAMING_LEGACY = 1
const OPTIONS_PAGE = "YourOnlySelect"
const FAVORITES_PATH = "user://your_only_select_favorites.json"
const STATE_PATH = "user://your_only_select_state.json"
# roster column heights: under the match rules (4 rows) or using the full
# height when the rules are minimised or not shown (8 rows); rows are 34 + 1
const GRID_BOTTOM = 313
const ROWS_SHORT = 4
const ROWS_TALL = 8
const READY_TEXT = "READY - CLICK A SIDE TO CHANGE"
# roster filter, in the order the button cycles; the keys are saved in STATE_PATH
const FILTERS = ["all", "favorites", "base", "modded"]
const FILTER_NAMES = {"all": "All", "favorites": "Favorites", "base": "Base", "modded": "Modded"}
const FILTER_EMPTY = {
	"all": "",
	"favorites": "No favorites yet\nRight-click a character to add one",
	"base": "No base characters",
	"modded": "No modded characters",
}
# each side's wordmark box, from the screen edge to just short of the column
const WORDMARK_BOX = Vector2(178, 40)
# centre of the ring in each fighter's select-art background once it has slid
# in (from SelectionArt.tscn: offset 70/570, panel tilted +/-15 deg, ring
# centred in border_portrait_bg_transparent.png), and its radius
const RING_CENTER = {1: Vector2(74, 166), 2: Vector2(567, 170)}
const RING_RADIUS = 119
const SPRITE_SIZE = Vector2(64, 64)
const LABEL_TILT = {1: 15.0, 2: -15.0}
# where each side's select art rests before it slides in (SelectionArt.tscn RESET)
const ART_HIDDEN_X = {1: -240.0, 2: 880.0}

var _cc_ready = false
var _layout_sig = ""
var _sides = {}      # player id -> invisible Button covering that fighter's side
var _marks = {}      # player id -> Wordmark
var _hints = {}      # player id -> "click to change" Label
var _tile = Vector2(41, 34) # current tile size
var _figures = {}    # character name (+ "|loaded") -> trimmed figure texture, or null
var _wordmarks = {}  # character name -> [Texture or null, keep its own colours]
var _player_font = null
var _rules_min = false      # match rules minimised (saved in STATE_PATH)
var _rules_pos = Vector2.ZERO  # where the rules sat before being minimised
var _rules_btn
var _filter = "all"         # one of FILTERS (saved in STATE_PATH)
var _filter_btn
var _empty_label            # shown when the filter has nobody to show
var _tall_applied = -1      # roster height last laid out (0 short, 1 tall)
var _favorites = {}       # character name -> true (right-click a tile)
var _favorites_loaded = false
var _order_counter = 0    # each tile's original place in the grid, for sorting
var _art_tween


func _ready():
	_cc_build()


# ---------- building ----------

func _cc_build():
	_art_tween = Tween.new()
	add_child(_art_tween)

	var big_font = null
	var base_font = load("res://ui/default_font.tres")
	if base_font is DynamicFont:
		big_font = base_font.duplicate()
		big_font.size = base_font.size * 3
		_player_font = base_font.duplicate()
		_player_font.size = base_font.size * 2

	var art = get_node_or_null("SelectionArt")
	for p in [1, 2]:
		# clickable side, kept just above the art so every other control stays on top
		var side = Button.new()
		side.focus_mode = Control.FOCUS_NONE
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for key in ["normal", "hover", "pressed", "disabled", "focus"]:
			side.add_stylebox_override(key, StyleBoxEmpty.new())
		add_child(side)
		move_child(side, art.get_index() + 1 if art != null else 0)
		side.connect("pressed", self, "_deselect", [p])
		_sides[p] = side

		var mark = Wordmark.new()
		mark.align_right = p == 2
		mark.player_color = ST.player_color(p)
		mark.slide_from = -230.0 if p == 1 else 230.0
		mark.big_font = big_font
		add_child(mark)
		move_child(mark, side.get_index() + 1)
		_marks[p] = mark

		var hint = Label.new()
		hint.text = "click to change"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.align = Label.ALIGN_RIGHT if p == 2 else Label.ALIGN_LEFT
		hint.add_color_override("font_color", Color(0.95, 0.92, 0.85, 0.85))
		hint.hide()
		add_child(hint)
		move_child(hint, mark.get_index() + 1)
		_hints[p] = hint

	scroll_container.scroll_horizontal_enabled = false
	bttContainer.add_constant_override("hseparation", 1)
	bttContainer.add_constant_override("vseparation", 1)

	_rules_btn = Button.new()
	_rules_btn.focus_mode = Control.FOCUS_NONE
	add_child(_rules_btn)
	_rules_btn.connect("pressed", self, "_cc_toggle_rules")

	_filter_btn = Button.new()
	_filter_btn.focus_mode = Control.FOCUS_NONE
	add_child(_filter_btn)
	_filter_btn.connect("pressed", self, "_cc_next_filter")
	_empty_label = Label.new()
	_empty_label.align = Label.ALIGN_CENTER
	_empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_label.hide()
	add_child(_empty_label)
	add_child(LateProcess.new())

	_cc_load_state()
	_cc_show_filter_name()

	_cc_ready = true
	_apply_static_layout()


# ---------- layout ----------

func _place(c, x, y, w, h):
	c.set_anchor(MARGIN_LEFT, 0.0, false, false)
	c.set_anchor(MARGIN_TOP, 0.0, false, false)
	c.set_anchor(MARGIN_RIGHT, 0.0, false, false)
	c.set_anchor(MARGIN_BOTTOM, 0.0, false, false)
	c.margin_left = x
	c.margin_top = y
	c.margin_right = x + w
	c.margin_bottom = y + h


func _apply_layout():
	_apply_static_layout()
	_apply_tiles()


# Everything except the roster tiles: placed as soon as the screen exists, so
# the game's original layout never shows while mods are still loading.
func _apply_static_layout():
	# center column: no backing, like the original grid; kept clear of the
	# arena rows above (end at y 154) and of GO below (starts at y 334)
	# short: under the match rules; tall: rules minimised or not shown
	var tall = _cc_roster_tall()
	_tall_applied = 1 if tall else 0
	var rows = ROWS_TALL if tall else ROWS_SHORT
	var grid_h = rows * (TILE_HEIGHT + 1) - 1
	var grid_y = GRID_BOTTOM - grid_h
	var search_y = grid_y - 15
	var random_w = 58
	var filter_w = 58
	var search_w = COL_W - random_w - filter_w - 8
	_place(searchBar.line_edit, COL_X, search_y, search_w, 12)
	_place(searchBar.clear_button, COL_X + search_w - 42, search_y, 41, 12)
	_place(_filter_btn, COL_X + search_w + 4, search_y, filter_w, 12)
	_place(searchBar.random_button, COL_X + COL_W - random_w, search_y, random_w, 12)
	_place(searchBar.show_all_button, -200, search_y, 61, 12)
	_place(scroll_container, COL_X, grid_y, COL_W, grid_h)
	_place(_empty_label, COL_X, grid_y + 24, COL_W, 24)
	# minimise button: beside the rules when open, a bar over the roster when minimised
	_rules_btn.visible = game_settings_panel_container.visible
	if _rules_min:
		_rules_btn.text = "match rules  +"
		_place(_rules_btn, COL_X, search_y - 15, COL_W, 12)
	else:
		_rules_btn.text = "-"
		_cc_place_rules_button()
	_place(selecting_label, COL_X, 318, COL_W, 10)
	selecting_label.clip_text = true
	_place(go_button, 280, 334, 80, 22)
	_place(quit_button, 4, 339, 60, 17)

	# the game's loading / import-warning text: off the quit button
	if loadingLabel != null:
		loadingLabel.rect_position = Vector2(142, 344)
		loadingLabel.clip_text = true
		loadingLabel.rect_size = Vector2(136, loadingLabel.rect_size.y)
	if importWarningLabel != null:
		importWarningLabel.rect_min_size = Vector2(136, 0)
		importWarningLabel.rect_position = Vector2(142, 332)
		importWarningLabel.clip_text = true
		importWarningLabel.rect_size = Vector2(136, importWarningLabel.rect_size.y)

	# fighter sides
	_place(h_box_container, 0, 4, 640, 352)
	for p in [1, 2]:
		_layout_display($"%P1Display" if p == 1 else $"%P2Display", p)
	var right_x = COL_X + COL_W
	_place(_sides[1], 0, 0, COL_X - 2, 334)
	_place(_sides[2], right_x + 2, 0, 640 - right_x - 2, 334)
	_marks[1].place(12, 280, WORDMARK_BOX.x, WORDMARK_BOX.y)
	_marks[2].place(640 - 12 - WORDMARK_BOX.x, 280, WORDMARK_BOX.x, WORDMARK_BOX.y)
	_place(_hints[1], 12, 322, WORDMARK_BOX.x, 10)
	_place(_hints[2], 640 - 12 - WORDMARK_BOX.x, 322, WORDMARK_BOX.x, 10)


func _apply_tiles():
	# roster tiles: 2-4 columns (Mod Options), filling the column's width
	var cols = _cc_columns()
	var tile = Vector2(floor((GRID_WIDTH - (cols - 1)) / cols), TILE_HEIGHT)
	bttContainer.columns = cols
	for b in bttContainer.get_children():
		if b is Button:
			b.rect_min_size = tile
			b.clip_text = true
			TD.old_style(b)
			var fit = _cc_framing() == FRAMING_FIT
			TD.layout_figure(b, _cc_figure(b, fit), tile, _cc_opacity() / 100.0, fit)
			TD.layout_name(b, tile)
			if not b.has_meta("cc_order"):
				b.set_meta("cc_order", _order_counter)
				_order_counter += 1
			if not b.is_connected("gui_input", self, "_cc_tile_input"):
				b.connect("gui_input", self, "_cc_tile_input", [b])
			TD.set_favorite(b, _cc_is_favorite(b))
	_tile = tile
	_cc_sort_tiles()


# "P1"/"P2" and the sprite are taken out of the display's stacked layout so
# they can sit on the ring; styles buttons are pushed to the bottom row.
func _layout_display(d, p):
	d.alignment = BoxContainer.ALIGN_BEGIN
	var center = d.get_node_or_null("CenterContainer")
	if center == null:
		return
	if not d.has_node("CCFree"):
		var free = Control.new()
		free.name = "CCFree"
		free.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.add_child(free)
		d.move_child(free, 0)
		# the game hides/shows a display's direct children (set_enabled): carry
		# the nodes' current visibility over to the holder, which is now the
		# direct child, and show the nodes themselves
		var label_node = d.get_node_or_null("PlayerLabel")
		if label_node != null:
			free.visible = label_node.visible
		for n in ["PlayerLabel", "CharacterPortrait"]:
			var node = d.get_node_or_null(n)
			if node == null:
				continue
			node.show()
			d.remove_child(node)
			free.add_child(node)
			# moving it drops it from the display's %unique names: register it again
			node.owner = d
			node.unique_name_in_owner = false
			node.unique_name_in_owner = true
		var label = free.get_node_or_null("PlayerLabel")
		if label != null:
			if _player_font != null:
				label.add_font_override("font", _player_font)
			label.add_color_override("font_color", ST.player_color(p))
			label.add_color_override("font_color_shadow", Color(0, 0, 0, 0.7))
			label.add_constant_override("shadow_offset_x", 2)
			label.add_constant_override("shadow_offset_y", 2)
			label.align = Label.ALIGN_CENTER
		var sprite = free.get_node_or_null("CharacterPortrait")
		if sprite != null:
			sprite.rect_size = SPRITE_SIZE
		# the styles / ? buttons now sit at the bottom of the screen: after the
		# game opens one of their menus, move it up above the button
		for pair in [["style_menu_button", "style_menu", "style_items"], ["random_menu_button", "random_menu", "random_items"]]:
			var btn = d.get(pair[0])
			if btn != null and not btn.is_connected("pressed", self, "_cc_menu_upward"):
				btn.connect("pressed", self, "_cc_menu_upward", [d, pair[1], pair[2], btn], CONNECT_DEFERRED)
	if not d.has_node("CCSpacer"):
		var spacer = Control.new()
		spacer.name = "CCSpacer"
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d.add_child(spacer)
		d.move_child(spacer, center.get_index())
	# P1's buttons sit centred under their side (next to quit), P2's at the
	# left edge of theirs so they stay clear of Options
	center.size_flags_horizontal = Control.SIZE_FILL if p == 1 else Control.SIZE_SHRINK_BEGIN


func init(singleplayer = true):
	_layout_sig = ""
	if _art_tween != null:
		_art_tween.remove_all()
	.init(singleplayer)
	_cc_relayout_now()


# The game rebuilds the roster here once modded characters are added.
func createButtons():
	.createButtons()
	_cc_relayout_now()


# Style freshly built tiles right away instead of on the next frame, so the
# game's plain buttons never flash on screen.
func _cc_relayout_now():
	if _cc_ready and loaded_mods:
		_apply_layout()
		# taken after: favourites may have reordered the tiles
		_layout_sig = _cc_layout_sig()
		_cc_filter_tiles()


func _process(delta):
	if not _cc_ready or not is_visible_in_tree():
		return
	_cc_apply_rules()
	if not _rules_min:
		_cc_place_rules_button()
	if (1 if _cc_roster_tall() else 0) != _tall_applied or _rules_btn.visible != game_settings_panel_container.visible:
		_apply_static_layout()
	if not loaded_mods:
		return
	if _cc_layout_sig() != _layout_sig:
		_apply_layout()
		_layout_sig = _cc_layout_sig()
	_refresh_tiles(delta)
	_refresh_sides()
	_refresh_status()


# ---------- minimisable match rules ----------

# Tall roster when the rules are minimised, or when the game doesn't show them
# (online guest, Steam lobbies, host after picking).
func _cc_roster_tall():
	return _rules_min or not game_settings_panel_container.visible


func _cc_toggle_rules():
	_rules_min = not _rules_min
	_cc_apply_rules()
	_apply_static_layout()
	_cc_save_state()


# Minimised = moved off screen, not hidden: the game shows and hides the rules
# itself (online), so their visibility stays the game's.
func _cc_apply_rules():
	var panel = game_settings_panel_container
	var off = panel.rect_position.y < -1000
	if _rules_min and not off:
		_rules_pos = panel.rect_position
		panel.rect_position = Vector2(panel.rect_position.x, -5000)
	elif not _rules_min and off:
		panel.rect_position = _rules_pos


# The "-" sits just right of the rules' top-right corner, wherever the game (or
# Arena Loader, which moves and widens them) put them.
func _cc_place_rules_button():
	var r = game_settings_panel_container.get_global_rect()
	var pos = Vector2(r.end.x + 2, r.position.y) - get_global_rect().position
	if _rules_btn.rect_position != pos:
		_place(_rules_btn, pos.x, pos.y, 14, 12)


func _cc_load_state():
	var f = File.new()
	if not f.file_exists(STATE_PATH) or f.open(STATE_PATH, File.READ) != OK:
		return
	var parsed = JSON.parse(f.get_as_text())
	f.close()
	if parsed.error == OK and parsed.result is Dictionary:
		var v = parsed.result.get("rules_minimised", false)
		_rules_min = typeof(v) == TYPE_BOOL and v
		var filter = parsed.result.get("filter", "all")
		if filter in FILTERS:
			_filter = filter


func _cc_save_state():
	var f = File.new()
	if f.open(STATE_PATH, File.WRITE) != OK:
		return
	f.store_string(JSON.print({"rules_minimised": _rules_min, "filter": _filter}, "  "))
	f.close()


# ---------- roster filter ----------

func _cc_next_filter():
	_filter = FILTERS[(FILTERS.find(_filter) + 1) % FILTERS.size()]
	_cc_show_filter_name()
	scroll_container.scroll_vertical = 0
	_cc_save_state()


# Gold while some characters are filtered out, so it's clear why they're missing.
func _cc_show_filter_name():
	_filter_btn.text = FILTER_NAMES[_filter]
	for key in ["font_color", "font_color_hover"]:
		if _filter == "all":
			_filter_btn.remove_color_override(key)
		else:
			_filter_btn.add_color_override(key, Color("ffd54a"))


func _cc_in_filter(button):
	match _filter:
		"favorites":
			return _cc_is_favorite(button)
		"base":
			return not isCustomChar(button.name)
		"modded":
			return isCustomChar(button.name)
	return true


# Called by LateProcess after the search bar has shown the tiles matching the
# search: hide the ones outside the filter too, so both apply together.
func _cc_filter_tiles():
	if not _cc_ready or not loaded_mods or not is_visible_in_tree():
		return
	var empty = _filter != "all"
	if empty:
		for b in bttContainer.get_children():
			if not (b is Button):
				continue
			if _cc_in_filter(b):
				empty = false
				continue
			b.hide()
			# online, the game only disables characters the opponent doesn't have
			# while their tile is visible: do it here, or Random could pick one
			if not _char_is_available_cached(b.name):
				b.disabled = true
	if _empty_label.visible != empty:
		_empty_label.visible = empty
	if empty:
		_empty_label.text = FILTER_EMPTY[_filter]


# Changes whenever the tiles need laying out again.
func _cc_layout_sig():
	var count = bttContainer.get_child_count()
	var last_id = bttContainer.get_child(count - 1).get_instance_id() if count > 0 else 0
	return "%d|%d|%d|%d|%d|%d" % [count, last_id, _cc_columns(), _cc_opacity(), _cc_framing(), loadedChars.size()]


# A number from this mod's Mod Options page, or the default if it isn't there.
func _cc_setting(key, default):
	var mo = get_tree().get_root().get_node_or_null("Main/ModOptions")
	if mo == null or mo.menu == null or not mo.menu.menus.has(OPTIONS_PAGE):
		return default
	var values = mo.menu.menus[OPTIONS_PAGE].current_values
	if not values.has(key):
		return default
	var v = values[key]
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_REAL:
		return default
	return v


func _cc_columns():
	return int(clamp(round(_cc_setting("columns", DEFAULT_COLUMNS)), 2, 4))


func _cc_framing():
	return int(clamp(round(_cc_setting("portrait_framing", FRAMING_FIT)), 0, 1))


func _cc_opacity():
	return int(clamp(round(_cc_setting("portrait_opacity", DEFAULT_OPACITY)), 0, 100))


# ---------- picks ----------

func _has_pick(p):
	return typeof(selected_characters.get(p)) == TYPE_DICTIONARY


func _pick_name(p):
	if not _has_pick(p):
		return ""
	return str(selected_characters[p].get("name", ""))


func _both_picked():
	return _has_pick(1) and _has_pick(2)


# Online, the opponent's pick reaches this screen before the match locks in:
# never reveal it.
func _visible_pick_name(p):
	if not singleplayer and p != current_player:
		return ""
	return _pick_name(p)


func _pick_button(p):
	var n = _visible_pick_name(p)
	if n == "":
		return null
	return bttContainer.get_node_or_null(n)


# ---------- tiles ----------

# The tile figure, looked up once per character and framing (and again once
# a modded character has loaded).
# Legacy: the portrait as its author made it.
# Fit: the author's own tile image if they ship one (<Scene>_tile.png or
# tile.png next to the character scene), otherwise the portrait trimmed to
# its non-transparent part so every figure fills the tile the same way.
func _cc_figure(button, fit):
	var loaded = button.name in loadedChars
	var key = button.name + ("|loaded" if loaded else "") + ("|fit" if fit else "|legacy")
	if _figures.has(key):
		return _figures[key]
	var fig = null
	if fit:
		fig = _cc_author_tile(button)
	if fig == null:
		var t = get_display_data(button).get("portrait")
		if not (t is Texture):
			t = null
		fig = t
		var base = t
		var region = null
		if t is AtlasTexture:
			base = t.atlas
			region = t.region
		elif t != null and isCustomChar(button.name) and not loaded:
			# Before a modded character loads, the game only has the whole image
			# its portrait is cut from (when it's a cut-out of a sheet): cut it
			region = _cc_portrait_region(button)
			if typeof(region) == TYPE_RECT2:
				fig = _cc_atlas(t, region)
		if fit and base != null and not (base is AnimatedTexture):
			fig = _cc_trimmed(base, region, fig)
	_figures[key] = fig
	return fig


# base (or its region) cut down to its non-transparent part; fallback if the
# image can't be read.
func _cc_trimmed(base, region, fallback):
	var r = region if typeof(region) == TYPE_RECT2 else Rect2(Vector2.ZERO, base.get_size())
	if r.size.x < 1 or r.size.y < 1: # a 0-size region means "the whole texture"
		r = Rect2(Vector2.ZERO, base.get_size())
	var img = base.get_data()
	if img == null or img.get_width() <= 0 or img.get_height() <= 0:
		return fallback
	if img.is_compressed():
		img.decompress()
	# the image can be smaller than the texture (texture cap): scale rects
	var k = img.get_size() / base.get_size()
	if r.size.x * k.x < 1 or r.size.y * k.y < 1:
		return fallback
	var used = img.get_rect(Rect2(r.position * k, r.size * k)).get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return fallback
	return _cc_atlas(base, Rect2(r.position + used.position / k, used.size / k))


# A tile image the character's author ships for Fit framing, or null.
func _cc_author_tile(button):
	if not name_to_index.has(button.name):
		return null
	var path = str(charList[name_to_index[button.name]][1])
	var dir = path.get_base_dir()
	var scene = path.get_file().get_basename()
	var f = File.new()
	for c in [dir + "/" + scene + "_tile.png", dir + "/tile.png"]:
		if f.file_exists(c) or ResourceLoader.exists(c):
			var t = textureGet(c)
			if t is Texture:
				return t
	return null


func _cc_atlas(tex, region):
	var a = AtlasTexture.new()
	a.atlas = tex
	a.region = region
	return a


# "character_portrait = SubResource( N )" pointing at an AtlasTexture in the
# character's .tscn: return its region, or null.
func _cc_portrait_region(button):
	if not name_to_index.has(button.name):
		return null
	var f = File.new()
	if f.open(str(charList[name_to_index[button.name]][1]), File.READ) != OK:
		return null
	var content = f.get_as_text()
	f.close()
	var rx = RegEx.new()
	rx.compile("character_portrait = SubResource\\(\\s*(\\d+)\\s*\\)")
	var m = rx.search(content)
	if m == null:
		return null
	var block_rx = RegEx.new()
	block_rx.compile("\\[sub_resource type=\"AtlasTexture\" id=" + m.get_string(1) + "\\]([\\s\\S]*?)(\\n\\[|$)")
	var b = block_rx.search(content)
	if b == null:
		return null
	var region_rx = RegEx.new()
	region_rx.compile("region = Rect2\\(\\s*([-0-9.]+)\\s*,\\s*([-0-9.]+)\\s*,\\s*([-0-9.]+)\\s*,\\s*([-0-9.]+)\\s*\\)")
	var r = region_rx.search(b.get_string(1))
	if r == null:
		return null
	var rect = Rect2(float(r.get_string(1)), float(r.get_string(2)), float(r.get_string(3)), float(r.get_string(4)))
	if rect.size.x <= 0 or rect.size.y <= 0:
		return null
	return rect


func _refresh_tiles(delta):
	var p1 = _visible_pick_name(1)
	var p2 = _visible_pick_name(2)
	for b in bttContainer.get_children():
		if b is Button:
			TD.set_pick(b, p1 != "" and b.name == p1, p2 != "" and b.name == p2)
			TD.tick_name(b, _tile, delta)


# A new pick for a side starts here. Some character mods (Gyre) hide the
# game's art on that side and put their own portrait on it, and only clean it
# up when character select closes: clear it now so it can't stay behind or
# replay when someone else is picked. Their own button handler runs after
# this one and adds it again if they're picked again.
func _select_character(button):
	_stop_art_slide(current_player)
	_clear_side_art(current_player)
	._select_character(button)


func _clear_side_art(p):
	var art = get_node_or_null("SelectionArt")
	if art == null:
		return
	var rect = art.get_node_or_null("%CharacterLeft" if p == 1 else "%CharacterRight")
	if rect != null:
		rect.self_modulate.a = 1.0
		for c in rect.get_children():
			c.queue_free()
	var anim = art.get_node_or_null("%LeftLoadingAnimPlayer" if p == 1 else "%RightLoadingAnimPlayer")
	if anim != null:
		for conn in anim.get_signal_connection_list("animation_started"):
			anim.disconnect("animation_started", conn["target"], conn["method"])


func _on_button_mouse_entered(button):
	# once both have picked, hovering the roster shouldn't swap the fighters shown
	if singleplayer and _both_picked():
		return
	._on_button_mouse_entered(button)


# ---------- fighter sides ----------

func _refresh_sides():
	for p in [1, 2]:
		var b = _pick_button(p)
		var mark = _marks[p]
		if b == null:
			mark.show_mark("", null, "", false)
		else:
			var wm = _cc_wordmark(b)
			mark.show_mark(b.name, wm[0], _cc_display_name(b), wm[1])

		# The side always takes the mouse (clicks do nothing when it can't be
		# deselected): switching it to ignore while hovered meant the game never
		# saw the mouse leave, so the hint stuck on after the next pick.
		var clickable = singleplayer and _has_pick(p) and not currentlyLoading
		var side = _sides[p]
		if side.mouse_filter != Control.MOUSE_FILTER_STOP:
			side.mouse_filter = Control.MOUSE_FILTER_STOP
		var hovered = clickable and side.is_hovered()
		mark.set_state(hovered, false)
		if _hints[p].visible != hovered:
			_hints[p].visible = hovered

		_place_on_ring(p)

		# the small name under the sprite is replaced by the wordmark; keep it
		# only when Char Loader uses it to show a loading error
		var d = $"%P1Display" if p == 1 else $"%P2Display"
		var label = d.get_node_or_null("CharacterLabel")
		if label != null:
			var want = label.align == Label.ALIGN_LEFT and label.text != ""
			if label.visible != want:
				label.visible = want


# The character's name as its mod registered it. The button's node name can't
# be used: Godot strips characters like "." from node names (Mr.Red -> MrRed).
func _cc_display_name(button):
	if name_to_index.has(button.name):
		return str(charList[name_to_index[button.name]][0])
	return getCharName(button.name)


# Wordmark image shipped by the character's author, looked up once:
# next to the character scene, <Scene>_wordmark[_color].png, then wordmark[_color].png.
func _cc_wordmark(button):
	if _wordmarks.has(button.name):
		return _wordmarks[button.name]
	var result = [null, false]
	if name_to_index.has(button.name):
		var path = str(charList[name_to_index[button.name]][1])
		var dir = path.get_base_dir()
		var scene = path.get_file().get_basename()
		var candidates = [
			[dir + "/" + scene + "_wordmark_color.png", true],
			[dir + "/" + scene + "_wordmark.png", false],
			[dir + "/wordmark_color.png", true],
			[dir + "/wordmark.png", false],
		]
		var f = File.new()
		for c in candidates:
			if f.file_exists(c[0]) or ResourceLoader.exists(c[0]):
				var t = textureGet(c[0])
				if t is Texture:
					result = [t, c[1]]
					break
	_wordmarks[button.name] = result
	return result


func _refresh_status():
	if singleplayer and _both_picked():
		if selecting_label.text != READY_TEXT:
			selecting_label.text = READY_TEXT
		selecting_label.modulate = ST.READY_COLOR
	if not selecting_label.visible:
		selecting_label.show()


# Local matches only: clicking a fighter's side clears that player's pick.
# Their art and wordmark slide away; picks then fill P1 first, then P2.
func _deselect(p):
	if not singleplayer or currentlyLoading or not _has_pick(p):
		return
	selected_characters[p] = null
	_slide_art_away(p)
	for b in buttons:
		b.disabled = false
	go_button.disabled = true
	_set_picker(1 if not _has_pick(1) else 2)


func _set_picker(p):
	current_player = p
	# same wording and colours as the game's own prompt
	selecting_label.text = "P%d SELECT YOUR CHARACTER" % p
	selecting_label.modulate = Color.dodgerblue if p == 1 else Color.red


func buffer_select(button):
	.buffer_select(button)
	if not singleplayer:
		return
	# the game assumes P1 always picks before P2; after a deselect that isn't
	# true, so settle whose turn it is (or that both are done) ourselves
	if _both_picked():
		current_player = 2
		for b in buttons:
			b.disabled = true
		go_button.disabled = false
	else:
		_set_picker(1 if not _has_pick(1) else 2)


# "P1"/"P2" above the ring, tilted like the art panel; the little in-game
# sprite in the middle of the ring, only when the character has no select art.
func _place_on_ring(p):
	var d = $"%P1Display" if p == 1 else $"%P2Display"
	var free = d.get_node_or_null("CCFree")
	if free == null:
		return
	var c = RING_CENTER[p]
	var label = free.get_node_or_null("PlayerLabel")
	if label != null:
		var size = label.get_combined_minimum_size()
		if label.rect_size != size:
			label.rect_size = size
		label.rect_pivot_offset = size / 2
		label.rect_rotation = LABEL_TILT[p]
		var pos = c + Vector2(0, -RING_RADIUS - 12) - size / 2
		if label.rect_global_position != pos:
			label.rect_global_position = pos
	var sprite = free.get_node_or_null("CharacterPortrait")
	if sprite != null:
		var spos = c - SPRITE_SIZE / 2
		if sprite.rect_global_position != spos:
			sprite.rect_global_position = spos
		# online, the opponent's pick is stored early: _visible_pick_name hides it
		var want = not _has_select_art(p) and (_visible_pick_name(p) != "" or current_player == p)
		if sprite.visible != want:
			sprite.visible = want


func _has_select_art(p):
	var art = get_node_or_null("SelectionArt")
	if art == null or not art.visible:
		return false
	var offset = art.get_node_or_null("LeftOffset" if p == 1 else "RightOffset")
	if offset == null:
		return false
	# the art only counts once it has slid on screen
	var revealed = offset.rect_position.x > -100 if p == 1 else offset.rect_position.x < 740
	var rect = art.get_node_or_null("%CharacterLeft" if p == 1 else "%CharacterRight")
	return revealed and rect != null and rect.texture != null


# ---------- select art ----------

func _art_offset(p):
	var art = get_node_or_null("SelectionArt")
	if art == null:
		return null
	return art.get_node_or_null("LeftOffset" if p == 1 else "RightOffset")


# Slide a side's art back off screen (the reverse of the game's reveal).
func _slide_art_away(p):
	var offset = _art_offset(p)
	if offset == null or not $SelectionArt.visible:
		return
	var player = $SelectionArt.get_node_or_null("%LeftAnimPlayer" if p == 1 else "%RightAnimPlayer")
	if player != null and player.is_playing():
		player.stop(true) # so the next reveal plays from its start
	BorderManager.set_border_color(p, BorderManager.menu_color)
	_art_tween.remove(offset, "rect_position:x")
	_art_tween.interpolate_property(offset, "rect_position:x", offset.rect_position.x, ART_HIDDEN_X[p], 0.25, Tween.TRANS_BACK, Tween.EASE_IN)
	_art_tween.start()


# A new reveal is about to play: don't let a running slide-away fight it.
func _stop_art_slide(p):
	var offset = _art_offset(p)
	if offset != null:
		_art_tween.remove(offset, "rect_position:x")


# ---------- styles menus ----------

func _cc_menu_upward(d, menu_prop, items_prop, button):
	var menu = d.get(menu_prop)
	var items = d.get(items_prop)
	if menu == null or items == null or not menu.visible:
		return
	if not d.has_method("_menu_item_height") or not d.has_method("_menu_width"):
		return
	# same sizing as the game's CharacterDisplay._place_menu, but measured
	# against the space above the button: the game measured the (nearly empty)
	# space below, shrank the items for a scrollbar the list doesn't need, and
	# left a gap on the right
	var screen = d.get_viewport().get_visible_rect().size
	var width = d._menu_width(items, screen)
	var h = d._menu_item_height()
	var count = items.get_child_count()
	var content_height = count * (h + 2)
	var above = button.rect_global_position.y - 2
	var max_height = max(h + 2, above - 10.0)
	var item_width = width - 6.0
	if content_height > max_height:
		item_width -= 10.0
	var scroll = items.get_parent()
	scroll.rect_min_size = Vector2(width - 2.0, min(content_height, max_height))
	items.rect_min_size = Vector2(item_width, content_height)
	menu.rect_size = Vector2.ZERO
	menu.rect_size = menu.get_combined_minimum_size()
	for i in range(count):
		var item = items.get_child(i)
		item.rect_size = Vector2(item_width, h)
		item.rect_position = Vector2(2.0, i * (h + 2))
	var layer = menu.get_parent()
	menu.rect_position.y = above - menu.rect_size.y - layer.rect_global_position.y

# ---------- favourites ----------

func _cc_is_favorite(button):
	_cc_load_favorites()
	return _favorites.has(_cc_display_name(button))


# Right-click a tile: favourite / unfavourite it. Favourites sit at the top.
func _cc_tile_input(event, button):
	if not (event is InputEventMouseButton) or not event.pressed or event.button_index != BUTTON_RIGHT:
		return
	_cc_load_favorites()
	var key = _cc_display_name(button)
	if _favorites.has(key):
		_favorites.erase(key)
	else:
		_favorites[key] = true
	_cc_save_favorites()
	TD.set_favorite(button, _favorites.has(key))
	_cc_sort_tiles()
	button.accept_event()


# Favourites first, then everyone else, each group in the game's own order.
func _cc_sort_tiles():
	var tiles = []
	for b in bttContainer.get_children():
		if b is Button and b.has_meta("cc_order"):
			tiles.append(b)
	tiles.sort_custom(self, "_cc_tile_before")
	for i in range(tiles.size()):
		if tiles[i].get_index() != i:
			bttContainer.move_child(tiles[i], i)


func _cc_tile_before(a, b):
	var fa = _cc_is_favorite(a)
	var fb = _cc_is_favorite(b)
	if fa != fb:
		return fa
	return a.get_meta("cc_order") < b.get_meta("cc_order")


func _cc_load_favorites():
	if _favorites_loaded:
		return
	_favorites_loaded = true
	var f = File.new()
	if not f.file_exists(FAVORITES_PATH) or f.open(FAVORITES_PATH, File.READ) != OK:
		return
	var parsed = JSON.parse(f.get_as_text())
	f.close()
	if parsed.error == OK and parsed.result is Array:
		for n in parsed.result:
			_favorites[str(n)] = true


func _cc_save_favorites():
	var f = File.new()
	if f.open(FAVORITES_PATH, File.WRITE) != OK:
		return
	var names = _favorites.keys()
	names.sort()
	f.store_string(JSON.print(names, "  "))
	f.close()
