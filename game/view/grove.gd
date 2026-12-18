extends RefCounted

const G = preload("../core/grid.gd")
const Frames = preload("frames.gd")
const Trees = preload("../art/crowns.gd")
const YOUNG=preload("../art/saplings_atlas.gd")
const STANDING = preload("../art/grove_atlas.gd")
const FALL = preload("../art/timber_atlas.gd")
const TYPES := Trees.COUNT
const MODELS := Trees.MODELS

# Weighted by habitat. Neither a season change nor a new road may turn
# a willow into another tree. Replant at the original or marked plot.
const HABITATS := [
	[0,0,1,1,2,3,3,4,5,0,5,7],
	[4,4,3,6,6,4,8,3,5,7,8,3],
	[9,9,10,9,11,12,9,10,11,12,9,10],
	[13,14,13,15,14,13,16,5,15,13,14,16],
	[17,17,18,19,17,18,8,19,17,5,18,2]
]

static func species(s: Dictionary, cell: int) -> int:
	var choices: Array = HABITATS[s.options.get("landscape",0)]
	return choices[posmod(hash(Vector2i(G.seed_key(cell),s.seed)),choices.size())]

static func label(s: Dictionary, cell: int) -> String:
	return Trees.NAMES[species(s,cell)]

static func form(s: Dictionary, cell: int) -> int:
	var other := posmod(hash(Vector2i(s.seed,G.seed_key(cell))),2)
	return species(s,cell)+other*TYPES

static func colour(model: int, season: int) -> Color:
	if season!=2 or model>=MODELS:return Color.WHITE
	var id := model%TYPES
	if id in [5,6,7,14]:return Color(1.49,.79,.48)
	if id in [0,1,13,15,19]:return Color(1.31,.86,.75)
	return Color.WHITE

static func paint(on: CanvasItem, id: int, pos: Vector2, factor: float, season: int, snow: float, tint := Color.WHITE) -> void:
	if snow<1.0:
		Frames.draw(on,STANDING,id,pos,factor,colour(id,season)*tint)
	if snow>0.0:
		Frames.draw(on,STANDING,id+2*MODELS,pos,factor,tint*Color(1,1,1,snow))

static func falling(on: CanvasItem, id: int, pos: Vector2, factor: float, season: int, snow: float, side: float, frame: int) -> void:
	var pose := id%TYPES*FALL.PER_BANK+(32 if id>=TYPES else 0)+(16 if side<0.0 else 0)+frame
	# Finish at the length of one freight log whatever the crown size.
	factor = lerpf(factor,1.0,smoothstep(11,15,frame))
	Frames.transform(on,pos.round(),0.0,Vector2(factor*side,factor))
	if snow<1.0:
		Frames.draw(on,FALL,pose,Vector2.ZERO,1.0,colour(id,season))
	if snow>0.0:
		Frames.draw(on,FALL,pose+64,Vector2.ZERO,1.0,Color(1,1,1,snow))
	Frames.transform(on,Vector2.ZERO)
