extends Control

# A fighter's wordmark under their art. show_mark() swaps it with a short
# animation: the old one slides back out toward its side of the screen, the
# new one slides in from that side, like the select art does.
# Uses the mod author's wordmark image when there is one, otherwise the
# character's name in a big version of the game font.

const SHADOW = Color(0, 0, 0, 0.6)

var align_right = false
var player_color = Color.white
var slide_from = -230.0 # x offset the wordmark slides in from (P1 left, P2 right)
var big_font = null

var _key = ""
var _pending = [] # [key, texture, text, colored] waiting to be shown, or empty
var _busy = false
var _base_x = 0.0
var _content = null
var _tween
var _highlight = false
var _dimmed = false


func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	_tween = Tween.new()
	add_child(_tween)


func place(x, y, w, h):
	rect_position = Vector2(x, y)
	rect_size = Vector2(w, h)
	_base_x = x


# key "" hides the wordmark. texture may be null (then the name is drawn).
func show_mark(key, texture, text, colored):
	if _pending.empty() and key == _key:
		return
	if not _pending.empty() and _pending[0] == key:
		return
	_pending = [key, texture, text, colored]
	if _busy:
		return
	if _content == null:
		_swap_in()
	else:
		_go_out()


# hovered side: a little brighter. changing pick: dimmed.
func set_state(highlight, dimmed):
	if highlight == _highlight and dimmed == _dimmed:
		return
	_highlight = highlight
	_dimmed = dimmed
	_apply_tint()


func _apply_tint():
	if _content == null:
		return
	var k = 1.0
	if _dimmed:
		k = 0.45
	elif _highlight:
		k = 1.25
	_content.modulate = Color(k, k, k, 1.0)


func _go_out():
	_busy = true
	_tween.interpolate_property(self, "modulate:a", modulate.a, 0.0, 0.15)
	_tween.interpolate_property(self, "rect_position:x", rect_position.x, _base_x + slide_from * 0.4, 0.15, Tween.TRANS_QUAD, Tween.EASE_IN)
	_tween.start()
	yield(_tween, "tween_all_completed")
	_swap_in()


func _swap_in():
	var p = _pending
	_pending = []
	if _content != null:
		_content.queue_free()
		_content = null
	_key = p[0]
	if _key == "":
		_busy = false
		modulate.a = 0.0
		rect_position.x = _base_x
		return
	_content = _build(p[1], p[2], p[3])
	add_child(_content)
	_apply_tint()
	_busy = true
	modulate.a = 0.0
	rect_position.x = _base_x + slide_from
	_tween.interpolate_property(self, "modulate:a", 0.0, 1.0, 0.2, Tween.TRANS_QUAD, Tween.EASE_OUT)
	_tween.interpolate_property(self, "rect_position:x", _base_x + slide_from, _base_x, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
	_tween.start()
	yield(_tween, "tween_all_completed")
	_busy = false
	if not _pending.empty():
		_go_out()


func _build(texture, text, colored):
	var holder = Control.new()
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.rect_size = rect_size
	if texture != null:
		var size = texture.get_size()
		var s = min(rect_size.x / max(size.x, 1.0), rect_size.y / max(size.y, 1.0))
		var w = size.x * s
		var h = size.y * s
		var x = rect_size.x - w if align_right else 0.0
		var y = rect_size.y - h
		holder.add_child(_image(texture, Vector2(x + 2, y + 2), Vector2(w, h), SHADOW))
		holder.add_child(_image(texture, Vector2(x, y), Vector2(w, h), Color.white if colored else player_color))
	else:
		var l = Label.new()
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.text = text.to_upper()
		if big_font != null:
			l.add_font_override("font", big_font)
		l.add_color_override("font_color", player_color)
		l.add_color_override("font_color_shadow", SHADOW)
		l.add_constant_override("shadow_offset_x", 2)
		l.add_constant_override("shadow_offset_y", 2)
		holder.add_child(l)
		var size = l.get_minimum_size()
		var s = min(1.0, rect_size.x / max(size.x, 1.0))
		l.rect_scale = Vector2(s, s)
		var x = rect_size.x - size.x * s if align_right else 0.0
		l.rect_position = Vector2(x, rect_size.y - size.y * s)
	return holder


func _image(texture, pos, size, color):
	var t = TextureRect.new()
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.texture = texture
	t.expand = true
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.rect_position = pos
	t.rect_size = size
	t.modulate = color
	return t
