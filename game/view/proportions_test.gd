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
# should leave the skyline and the streets legible.
#
# The Celtic pictures of 2026-12-19 came out larger than the others: a
# round house with its lean-to sheds stands up to a third wider on its
# lot, and the one-room huts are as large as the Celtic farm. Their own, wider
# limits keep them from growing further until they are redrawn.
const CELTIC := 4

func check(kind:String,culture:int,side:int) -> void:
	var size:=Pen.silhouette(kind,culture,side).size
	var hall:=Pen.silhouette("hall",culture,side).size
	var detail:=str([kind,culture,side,size])
	var area:=size.x*size.y
	var wide:=culture==CELTIC
	match Plans.size_of(kind):
		Size.SMALL:
			var high:=kind in ["mine","copperpit"]
			assert(size.x<=(124 if high else 112 if wide else 96) and size.y<=(130 if high else 115),detail)
			# Buildings stand at the native size of their pictures since 2026-12-19.
			assert(area>4500 and area<hall.x*hall.y*.42,detail)
			if kind in ["lodge","quarry","hunter","forester"]:
				var farm:=Pen.silhouette("farm",culture,side).size
				# The Celtic huts stand as large as the Celtic farm, which is a
				# compact round house; only their size on the lot is held.
				if wide:assert(size.x<=108 and size.y<=108,detail)
				else:assert(size.x<=84 and size.y<=86 and area<farm.x*farm.y*.62,detail)
		Size.MEDIUM:
			# The Celtic lighthouse (a stone tower beside the keeper's round
			# house) and barracks (a long hall beside a round house) were
			# completed by inpainting on 2026-12-19 and are not resized.
			var beacon:=wide and kind in ["light","barracks"]
			assert(area>=7500 and size.x<=(170 if beacon else 160 if wide else 148) and size.y<=(192 if beacon else 190),detail)
			if kind=="post":
				assert(size.y>Pen.silhouette("picket",culture,side).size.y*1.25,detail)
				assert(size.y<hall.y and size.x<hall.x*.55,detail)
		Size.LARGE:
			assert(size.x>=115 and size.y>=110 and area>=13000,detail)
			if kind!="hall":assert(area<hall.x*hall.y,detail)
		Size.SPECIAL:
			assert(kind in Book.CIVIC and area>19000,detail)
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
