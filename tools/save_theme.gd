extends SceneTree
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/themes")
	var th := UITheme.build_theme()
	var err := ResourceSaver.save(th, "res://assets/themes/stella_dark.tres")
	print("THEME_SAVE ", err)
	quit(0 if err == OK else 1)
