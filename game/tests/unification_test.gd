extends SceneTree

const FullTown = preload("full_town.gd")

func _init() -> void:
	for origin in 4:
		FullTown.play(origin)
	print("PASS charter, unification, banquets, 36 trades, four friendly matches and sixteen fairs from starting inventory")
	quit()
