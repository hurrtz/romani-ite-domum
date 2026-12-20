extends RefCounted

const G = preload("../core/grid.gd")
const Frames = preload("frames.gd")
const Trees = preload("../art/crowns.gd")
const YOUNG=preload("../art/saplings_atlas.gd")
const STANDING = preload("../art/grove_atlas.gd")
const FALL = preload("../art/timber_atlas.gd")
const TYPES := Trees.COUNT
const MODELS := Trees.MODELS
const FORMS := MODELS/TYPES

# Weighted by habitat. Neither a season change nor a new road may turn
# a willow into another tree. Replant at the original or marked plot.
const HABITATS := [
	[1,0,2,5,7],    # oak, ash, beech, birch, rowan
	[4,3,6,8,5],    # spruce, fir, larch, mountain pine, birch
	[9,10,11,12],   # thorn, palm, baobab, flame tree
	[13,14,15,16],  # willow, alder, cypress, cherry
	[17,18,19,8]    # sheltered pine, rocky headlands, cork oak
]

# Choose a family of neighbouring species once per island. Rotate the
# rarer two together so all the regional trees can occur across seeds.
static func family(s:Dictionary) -> Array:
	var pool:Array=HABITATS[s.options.get("landscape",0)]
	var n:=posmod(hash(Vector2i(s.seed,62)),pool.size()-1)
	return [pool[0],pool[1+n],pool[1+(n+1)%(pool.size()-1)]]

static func stand(s:Dictionary,cell:int) -> int:
	var p:=G.offset(cell)
	var base:=(p/5.).floor()
	var best:=INF
	var key:=0
	for dy in range(-1,2):
		for dx in range(-1,2):
			var grid:=base+Vector2(dx,dy)
			var sample:=hash(Vector3i(int(grid.x),int(grid.y),s.seed))
			var centre:=grid*5.+Vector2(1.+(sample&255)/85.,1.+((sample>>8)&255)/85.)
			var d:=centre.distance_squared_to(p)
			if d<best:
				best=d
				key=sample>>16
	return key

static func species(s: Dictionary, cell: int) -> int:
	var choices:=family(s)
	var patch:=stand(s,cell)%8
	var individual:=posmod(hash(Vector2i(G.seed_key(cell),s.seed)),31)
	# A few seedlings from neighbouring stands can take root here.
	if individual<3:return choices[individual]
	return choices[0 if patch<4 else (1 if patch<7 else 2)]

static func label(s: Dictionary, cell: int) -> String:
	return Trees.NAMES[species(s,cell)]

static func form(s: Dictionary, cell: int) -> int:
	var other := posmod(hash(Vector2i(s.seed,G.seed_key(cell))),FORMS)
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
	var pose := id%TYPES*FALL.PER_BANK+32*(id/TYPES)+(16 if side<0.0 else 0)+frame
	# Finish at the length of one freight log whatever the crown size.
	factor = lerpf(factor,1.0,smoothstep(11,15,frame))
	Frames.transform(on,pos.round(),0.0,Vector2(factor*side,factor))
	if snow<1.0:
		Frames.draw(on,FALL,pose,Vector2.ZERO,1.0,colour(id,season))
	if snow>0.0:
		Frames.draw(on,FALL,pose+FALL.PER_BANK/2,Vector2.ZERO,1.0,Color(1,1,1,snow))
	Frames.transform(on,Vector2.ZERO)
