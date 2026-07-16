@tool
extends SceneTree


func _initialize() -> void:
	var target := OS.get_environment("DENSETSU_DEPENDENCY_TARGET")
	if target.is_empty():
		push_error("DENSETSU_DEPENDENCY_TARGET is not set.")
		quit(1)
		return

	var dependencies := ResourceLoader.get_dependencies(target)
	print("TARGET :: %s" % target)
	for dependency in dependencies:
		print("DEP :: %s" % dependency)
	quit(0)
