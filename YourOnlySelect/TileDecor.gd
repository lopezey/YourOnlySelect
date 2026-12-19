extends Reference

# Gives every character button the game's original look at tile size: the
# theme's button, the name in the middle and a faint figure on the left (also
# for modded characters, instead of CharPortraitButton's bright portrait),
# plus small 1P / 2P tags so picks show in the grid.

const ST = preload("res://YourOnlySelect/Style.gd")

const NAME_PAD = 2.0        # space kept free at each side of the name
const SCROLL_SPEED = 30.0   # px per second when a hovered name scrolls
const SCROLL_PAUSE = 0.6    # seconds held at each end of the scroll


# The figure (portrait trimmed to the figure itself, see
# CharacterSelect._cc_figure) is set and placed by layout_figure().
static func old_style(button: Button) -> void:
	if button.has_node("CCTag1"):
		return
	for old in ["ClipContents", "CharacterPortrait"]:
		var c = button.get_node_or_null(old)
		if c != null:
			c.hide()
	# the game reloads the whole character each time its tile is shown, only to
	# refresh the portrait hidden above: searching and filtering show tiles a lot
	if button.is_connected("visibility_changed", button, "on_visibility_changed"):
		button.disconnect("visibility_changed", button, "on_visibility_changed")
	# CharPortraitButton swaps in its own see-through style: use the theme's again
	button.add_stylebox_override("normal", null)

	var clip = Control.new()
	clip.name = "CCFigureClip"
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.rect_clip_content = true
	clip.anchor_right = 1.0
	clip.anchor_bottom = 1.0
	button.add_child(clip)
	var fig = TextureRect.new()
	fig.name = "Figure"
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fig.expand = true
	clip.add_child(fig)

	# the button draws its own text under its children, so the figure would
	# cover it: hide that text (search still reads it) and draw the name on top
	ST.hide_button_text(button)
	var name_clip = Control.new()
	name_clip.name = "CCNameClip"
	name_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_clip.rect_clip_content = true
	name_clip.anchor_right = 1.0
	name_clip.anchor_bottom = 1.0
	button.add_child(name_clip)
	var name_label = Label.new()
	name_label.name = "CCName"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = button.text
	name_clip.add_child(name_label)
	button.set_meta("cc_dim", false)
	button.set_meta("cc_short", button.text)
	button.set_meta("cc_trunc", false)
	button.set_meta("cc_scroll", -1.0)

	button.add_child(_star())
	button.add_child(_tag("CCTag1", "1P", ST.P1_COLOR, false))
	button.add_child(_tag("CCTag2", "2P", ST.P2_COLOR, true))


# Place the figure in a square on the left of the tile, like the game's old
# wide buttons (every column count since the column was widened; a nearly
# square tile would get the whole tile). alpha is the Mod Options opacity.
# fit: scaled to fill that slot (Fit framing); otherwise drawn at its real
# pixel size as its author framed it, cropped by the tile (Legacy framing).
static func layout_figure(button: Button, figure: Texture, tile: Vector2, alpha: float, fit: bool) -> void:
	var fig = button.get_node_or_null("CCFigureClip/Figure")
	if fig == null:
		return
	if fig.texture != figure:
		fig.texture = figure
	var slot = tile if tile.x <= tile.y * 1.3 else Vector2(tile.y, tile.y)
	if fit:
		var pad = 2.0
		fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fig.rect_position = Vector2(pad, pad)
		fig.rect_size = slot - Vector2(pad, pad) * 2
	else:
		fig.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		fig.rect_position = Vector2.ZERO
		fig.rect_size = slot
	fig.self_modulate = Color(1, 1, 1, alpha)


# Fit the name to the tile: centred if it fits, otherwise trimmed from the end
# with ".." so its start stays readable (hovering scrolls the full name).
static func layout_name(button: Button, tile: Vector2) -> void:
	var label = button.get_node_or_null("CCNameClip/CCName")
	if label == null:
		return
	var font = label.get_font("font")
	var full = button.text
	var room = tile.x - NAME_PAD * 2
	var short = full
	if font != null and font.get_string_size(full).x > room:
		while short.length() > 1 and font.get_string_size(short + "..").x > room:
			short = short.substr(0, short.length() - 1)
		short += ".."
	button.set_meta("cc_short", short)
	button.set_meta("cc_trunc", short != full)
	button.set_meta("cc_scroll", -1.0)
	_show_name(button, label, short, tile)


static func _show_name(button, label, text, tile):
	label.text = text
	var size = _text_size(label, text)
	label.rect_size = size
	label.rect_position = Vector2(round((tile.x - size.x) / 2), round((tile.y - size.y) / 2))


# Measured with the font: right after a text change the label's own minimum
# size can still be the old text's, which would misplace it.
static func _text_size(label, text):
	var font = label.get_font("font")
	if font == null:
		return label.get_combined_minimum_size()
	return Vector2(ceil(font.get_string_size(text).x), ceil(font.get_height()))


# Called every frame: scrolls a trimmed name while its tile is hovered.
static func tick_name(button: Button, tile: Vector2, delta: float) -> void:
	if not button.has_meta("cc_trunc") or not button.get_meta("cc_trunc"):
		return
	var label = button.get_node_or_null("CCNameClip/CCName")
	if label == null:
		return
	var t = button.get_meta("cc_scroll")
	if button.is_hovered():
		if t < 0:
			label.text = button.text
			label.rect_size = _text_size(label, button.text)
			t = 0.0
		t += delta
		button.set_meta("cc_scroll", t)
		var overflow = label.rect_size.x - (tile.x - NAME_PAD * 2)
		var period = overflow / SCROLL_SPEED + SCROLL_PAUSE * 2
		var tt = fmod(t, period)
		var x = NAME_PAD - clamp((tt - SCROLL_PAUSE) * SCROLL_SPEED, 0.0, overflow)
		label.rect_position.x = round(x)
	elif t >= 0:
		button.set_meta("cc_scroll", -1.0)
		_show_name(button, label, button.get_meta("cc_short"), tile)


# Cheap to call every frame: only touches the tags when they change.
static func set_pick(button: Button, p1: bool, p2: bool) -> void:
	var t1 = button.get_node_or_null("CCTag1")
	var t2 = button.get_node_or_null("CCTag2")
	if t1 == null or t2 == null:
		return
	# greyed out like the game's own buttons when disabled
	if button.get_meta("cc_dim") != button.disabled:
		button.set_meta("cc_dim", button.disabled)
		var m = Color(1, 1, 1, 0.4) if button.disabled else Color.white
		button.get_node("CCNameClip").modulate = m
		button.get_node("CCFigureClip").modulate = m
	if t1.visible != p1:
		t1.visible = p1
	if t2.visible != p2:
		t2.visible = p2


# Gold star in the bottom-right corner of a favourite tile.
static func set_favorite(button: Button, on: bool) -> void:
	var star = button.get_node_or_null("CCStar")
	if star != null and star.visible != on:
		star.visible = on


static func _star() -> Control:
	var holder = Control.new()
	holder.name = "CCStar"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.anchor_left = 1.0
	holder.anchor_top = 1.0
	holder.anchor_right = 1.0
	holder.anchor_bottom = 1.0
	holder.margin_left = -9
	holder.margin_top = -9
	holder.add_child(_star_shape(4.5, 2.2, Color(0, 0, 0, 0.8)))
	holder.add_child(_star_shape(3.5, 1.6, Color("ffd54a")))
	holder.hide()
	return holder


static func _star_shape(outer: float, inner: float, color: Color) -> Polygon2D:
	var poly = Polygon2D.new()
	var points = PoolVector2Array()
	for i in range(10):
		var r = outer if i % 2 == 0 else inner
		var a = -PI / 2 + i * PI / 5
		points.append(Vector2(4.5, 4.5) + Vector2(cos(a), sin(a)) * r)
	poly.polygon = points
	poly.color = color
	return poly


static func _tag(node_name: String, text: String, color: Color, right: bool) -> Label:
	var t = Label.new()
	t.name = node_name
	t.text = text
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = ST.flat(color, color, 0)
	box.content_margin_left = 1
	box.content_margin_right = 1
	t.add_stylebox_override("normal", box)
	# white: the game font draws a black outline, so black text turns into a blob
	t.add_color_override("font_color", Color.white)
	if right:
		t.anchor_left = 1.0
		t.anchor_right = 1.0
		t.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	t.hide()
	return t
