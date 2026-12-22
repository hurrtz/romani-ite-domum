extends RefCounted

const SIGNS=preload("../art/sites.png")
const Sheet=preload("../art/sites_atlas.gd")
const Plan=preload("../core/blueprints.gd")
const Geology=preload("../core/geology.gd")
# The badges in the order of the sheet: a flag, the four plot sizes and
# a mine for a point on the mountain, as in Settlers II.
const MINE:=5
const LABELS:=["Flag only","Small","Medium","Large","Special","Mine"]

static func category(kind:String) -> int:
	return MINE if kind in Geology.MINES else Plan.size_of(kind)

# Two marker texels fill one screen unit, like the town at its regular
# zoom. A close view doubles them so they keep their weight beside the
# enlarged buildings.
static func grain(zoom:float,card:=false) -> float:
	return .5 if card else (1. if zoom>=2. else .5)/zoom

static func rect(pos:Vector2,category:int,zoom:float,card:=false) -> Rect2:
	var size:Vector2=Sheet.BOXES[category].size*grain(zoom,card)
	var centre:=pos if card else pos-Vector2(0,size.y*.5+2.5/zoom)
	return Rect2((centre-size*.5).round(),size)

static func draw(on:CanvasItem,pos:Vector2,category:int,zoom:float,card:=false) -> void:
	var box:=rect(pos,category,zoom,card)
	if not card:
		on.draw_set_transform(pos,0.,Vector2(1.,.32))
		on.draw_circle(Vector2.ZERO,box.size.x*.47,Color("1324339c"))
		on.draw_circle(Vector2.ZERO,box.size.x*.24,Color("fff0bcaa"))
		on.draw_set_transform(Vector2.ZERO)
	var cell:Rect2=Sheet.BOXES[category]
	on.draw_texture_rect_region(SIGNS,box,Rect2(cell.position+Vector2(category*Sheet.CELL,0),cell.size))
