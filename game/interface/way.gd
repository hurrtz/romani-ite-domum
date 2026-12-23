extends "page.gd"

# At the end of an unfinished road (RttR iwRoadWindow): set the flag that
# completes it, or give the road up.

func title() -> String:
	return "Waterway" if game.boat_road else "Road"

func size(_on) -> Vector2:
	return Vector2(144,40)

func gone() -> bool:
	return not game.road_draft or game.road_draft.back()!=cell

func draw(on) -> void:
	var why:String=game.end_issue()
	on.token(at(28,0),"flag","endroad",why if why else "Finish the road here",false,why=="")
	on.token(at(76,0),"dig","dropway","Give the road up")
