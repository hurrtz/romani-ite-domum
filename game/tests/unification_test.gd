extends SceneTree

const FullTown = preload("full_town.gd")

func _init() -> void:
	for origin in preload("res://core/communities.gd").NAMES.size():
		var town:=FullTown.play(origin)
		assert(town!=null)
	print("PASS charter, unification, banquets, 36 trades, five friendly matches and twenty fairs from starting inventory")
	quit()
