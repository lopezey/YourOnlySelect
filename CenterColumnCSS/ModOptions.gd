extends "res://SoupModOptions/ModOptions.gd"

# Adds a "Center Column CSS" page to the game's Mod Options menu.
# CharacterSelect.gd reads the values from menu.menus["CenterColumnCSS"].

const MENU_NAME = "CenterColumnCSS"


func _ready():
	var m = generate_menu(MENU_NAME, "Center Column CSS")
	m.add_label("cc_lbl", "Character select")
	m.add_number_spinbox("columns", "Roster columns", 4, {"min_value": 2, "max_value": 4})
	m.add_number_slider("portrait_opacity", "Portrait opacity (%)", 70, {"min_value": 0, "max_value": 100})
	# value is the item index: 0 = Fit, 1 = Legacy
	var framing = m.add_dropdown_menu("portrait_framing", "Portrait framing", 0)
	framing.add_item("Fit to tile")
	framing.add_item("Legacy")
	add_menu(m)
	# Mod Options hides the open page when its window closes but never shows it
	# again when the window reopens (the tab stays lit over an empty page):
	# show it again. Fixes it for every mod's page, not just this one.
	if menu != null and not menu.is_connected("visibility_changed", self, "_cc_window_visibility"):
		menu.connect("visibility_changed", self, "_cc_window_visibility")


func _cc_window_visibility():
	if menu.visible and menu.cur_menu != null and not menu.cur_menu.visible:
		menu.cur_menu.show()


# Mod Options connects these for every page; nothing to do on ours.
func _CenterColumnCSS_opened(_node):
	pass


func _CenterColumnCSS_closed(_node):
	pass


func _CenterColumnCSS_late_init(_node):
	pass
