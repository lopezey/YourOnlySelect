extends Node

# Runs after the game's search bar each frame. The search bar decides every
# tile's visibility in its own _process, so the roster filter has to come later.

func _ready():
	process_priority = 10


func _process(_delta):
	get_parent()._cc_filter_tiles()
