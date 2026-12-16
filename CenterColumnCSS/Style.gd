extends Reference

# Colours and style boxes shared by the center column, tiles and player cards.

const P1_COLOR = Color("a08cff")
const P2_COLOR = Color("ff5a6a")
const P1_DARK = Color("3a2e86")
const P2_DARK = Color("7c2431")
const PANEL_COLOR = Color(10 / 255.0, 10 / 255.0, 18 / 255.0, 0.93)
const BORDER_COLOR = Color("2d2d44")
const TILE_COLOR = Color("16161f")
const CARD_COLOR = Color("181826")
const READY_COLOR = Color("7dffb0")
const CLEAR = Color(0, 0, 0, 0)


static func flat(bg: Color, border: Color, border_px: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = border_px
	s.border_width_top = border_px
	s.border_width_right = border_px
	s.border_width_bottom = border_px
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	return s


static func player_color(p: int) -> Color:
	return P1_COLOR if p == 1 else P2_COLOR


static func player_dark(p: int) -> Color:
	return P1_DARK if p == 1 else P2_DARK


# Hide a button's text while keeping it (the search box filters by it).
static func hide_button_text(b: Button) -> void:
	for key in ["font_color", "font_color_hover", "font_color_pressed", "font_color_disabled", "font_color_focus", "font_color_hover_pressed", "font_color_shadow", "font_outline_modulate"]:
		b.add_color_override(key, CLEAR)
	# the game font has an outline that ignores text colour: draw the text with an empty font
	b.add_font_override("font", BitmapFont.new())
