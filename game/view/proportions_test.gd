extends SceneTree

const Plans=preload("../core/blueprints.gd")
const Book=Plans.Book
const Pen=preload("brush.gd")
const Size=Plans.Size

# Measure what the player sees, including flags and rotating sails. A
# headframe needs clearance over a small mine, and a mine or copper pit
# shows its hillside and spoil beside the house. Buildings are drawn at
# the Hall's pixel size and never resized, so the bounds leave room for a
# picture's own proportions. Towers can be tall on a medium lot but
# should leave the skyline and the streets legible. Every shore keeps
# the same bounds.

# Plots follow the Settlers II sizes since 2026-12-21, but the pictures
# were drawn for the earlier volume classes (three sections medium, six
# large; the tall or costly towers and halls medium). Check each picture
# against the class it was drawn for.
const DRAWN_MEDIUM:=["light","yard","pavilion","chartroom","fort"]
static func drawn(kind:String) -> int:
	if kind=="hall" or kind in Book.CIVIC:return Size.SPECIAL
	if kind in ["house","mine","coalpit","goldpit","granitepit","copperpit","post"] or not Plans.PLANS.has(kind):return Size.SMALL
	if kind in DRAWN_MEDIUM:return Size.MEDIUM
	var volume:int=Plans.PLANS[kind][0]
	return Size.LARGE if volume>=6 else (Size.MEDIUM if volume>=3 else Size.SMALL)

func check(kind:String,culture:int,side:int) -> void:
	var size:=Pen.silhouette(kind,culture,side).size
	var hall:=Pen.silhouette("hall",culture,side).size
	var detail:=str([kind,culture,side,size])
	var area:=size.x*size.y
	if kind=="catapult":
		# A walled yard without a roof; the engine is drawn on top of it.
		assert(size.x<=124 and size.y>=45 and size.y<=80,detail)
		return
	match drawn(kind):
		Size.SMALL:
			var high:=kind in ["mine","coalpit","goldpit","granitepit","copperpit"]
			assert(size.x<=(124 if high else 96) and size.y<=(130 if high else 115),detail)
			# Buildings stand at the native size of their pictures since 2026-12-19.
			assert(area>4500 and area<hall.x*hall.y*.42,detail)
			if kind in ["lodge","quarry","hunter","forester"]:
				var farm:=Pen.silhouette("farm",culture,side).size
				assert(size.x<=84 and size.y<=86 and area<farm.x*farm.y*.64,detail)
		Size.MEDIUM:
			assert(area>=7500 and size.x<=148 and size.y<=190,detail)
			if kind=="fort":
				assert(size.y>Pen.silhouette("post",culture,side).size.y*1.25,detail)
				assert(size.y<hall.y and size.x<hall.x*.55,detail)
		Size.LARGE:
			assert(size.x>=115 and size.y>=110 and area>=13000,detail)
			if kind!="hall":assert(area<hall.x*hall.y,detail)
		Size.SPECIAL:
			assert((kind=="hall" or kind in Book.CIVIC) and area>19000,detail)
		_:assert(false,detail)

func _init() -> void:
	var designs:=0
	for kind in Book.NAMES:
		for culture in Pen.HOUSES.size():
			if kind in Book.CIVIC and Book.CIVIC[kind].shore!=culture:continue
			for side in [1,-1]:check(kind,culture,side)
			designs+=1
	print("PASS %d buildings, %d shore designs, front and rear at street scale"%[Book.NAMES.size(),designs])
	quit()
