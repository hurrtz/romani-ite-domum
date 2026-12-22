extends SceneTree

const FullTown = preload("full_town.gd")

# One people per file, so that the five can run side by side: each takes
# about ten minutes. The others extend this one.
func origin() -> int:
	return 0

func _init() -> void:
	var town:=FullTown.play(origin())
	assert(town!=null)
	print("PASS %s: charter, unification, banquet, nine caravans, a friendly match and every good from starting inventory"%town.Communities.NAMES[origin()])
	quit()
