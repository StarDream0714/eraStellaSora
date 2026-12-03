extends SceneTree

func _initialize() -> void:
	var script := load("res://src/core/data_registry.gd")
	var reg = script.new()
	var errors: Array = reg.validate_counts()
	var m: Dictionary = reg.manifest()
	print("DATA_COUNTS ", m.get("counts", {}))
	if errors.is_empty():
		print("DATA_IMPORT_PASS")
		quit(0)
	else:
		for e in errors:
			push_error(str(e))
		print("DATA_IMPORT_FAIL")
		quit(1)
