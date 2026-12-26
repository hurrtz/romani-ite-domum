extends "../core/workplaces.gd"

# A single coordinate system for the workers, changing product and apparatus.
# The idle frame shows only the tools. Each row has sixteen measured poses.
const Pen=preload("brush.gd")
const ANIMALS := {
	"apiary":preload("../art/hives_atlas.gd"),
	"stable":preload("../art/paddock_atlas.gd"),
	"ranch":preload("../art/cows_atlas.gd"),
	"dairy":preload("../art/milkers_atlas.gd")
}
const HELD := {
	"saw":preload("../art/held_sawing_atlas.gd"),
	"shieldmaker":preload("../art/held_bucklers_atlas.gd"),
	"swordsmith":preload("../art/held_blades_atlas.gd"),
	"armourer":preload("../art/held_ringmail_atlas.gd"),
	"cordwainer":preload("../art/held_lasts_atlas.gd"),
	"bowyer":preload("../art/held_staves_atlas.gd"),
	"toolwright":preload("../art/held_handles_atlas.gd"),
	"glassworks":preload("../art/held_molten_atlas.gd"),
	"mint":preload("../art/held_minting_atlas.gd"),
	"pan":preload("../art/held_washing_atlas.gd"),
	"smith":preload("../art/held_toolkits_atlas.gd"),
	"foundry":preload("../art/held_ironbars_atlas.gd"),
	"mine":preload("../art/held_ironmine_atlas.gd"),
	"coalpit":preload("../art/held_coalmine_atlas.gd"),
	"goldpit":preload("../art/held_goldmine_atlas.gd"),
	"granitepit":preload("../art/held_granitemine_atlas.gd"),
	"kiln":preload("../art/held_charcoal_atlas.gd"),
	"saddler":preload("../art/held_saddles_atlas.gd"),
	"butcher":preload("../art/held_butchery_atlas.gd"),
	"joiner":preload("../art/held_chairs_atlas.gd"),
	"fitter":preload("../art/held_fittings_atlas.gd"),
	"inn":preload("../art/held_serving_atlas.gd"),
	"market":preload("../art/held_checking_atlas.gd"),
	"pantry":preload("../art/held_kippering_atlas.gd"),
	"apiary":preload("../art/held_nectar_atlas.gd"),
	"stable":preload("../art/held_training_atlas.gd"),
	"brew":preload("../art/held_brewing_atlas.gd"),
	"tanner":preload("../art/held_tanning_atlas.gd"),
	"claypit":preload("../art/held_delving_atlas.gd"),
	"potter":preload("../art/held_throwing_atlas.gd"),
	"saltern":preload("../art/held_salting_atlas.gd"),
	"cheese":preload("../art/held_curdling_atlas.gd"),
	"orchard":preload("../art/held_picking_atlas.gd"),
	"press":preload("../art/held_juicing_atlas.gd"),
	"kitchen":preload("../art/held_cooking_atlas.gd"),
	"fold":preload("../art/held_shearing_atlas.gd")
}
const BANQUET=preload("../art/banquets_atlas.gd")
const SERVED=preload("../art/held_banquets_atlas.gd")
# Houses that make the same thing in two ways, and how the second one looks at
# work and at rest.
const SECOND:={"inn":[BANQUET,SERVED],"pantry":[preload("../art/stockfish_atlas.gd"),preload("../art/held_stockfish_atlas.gd")]}
const Frames = preload("frames.gd")

# Guests finish the actual meal on the table. Switching the menu only
# changes the next service, even during the last deliveries of this one.
static func dining(s:Dictionary,b:Dictionary) -> bool:
	return b.kind=="inn" and b.output>0 and s.tick<s.feast_until and not b.closing

static func banquet(s:Dictionary,b:Dictionary) -> bool:
	if b.kind!="inn":return false
	return s.get("banquet_served",false) if dining(s,b) else b.get("banquet",false)

static func second(s:Dictionary,b:Dictionary) -> bool:
	return banquet(s,b) if b.kind=="inn" else b.kind=="pantry" and "meat" in b.get("instead",[])

# Donkeys and cattle move at eight pictures a real second, like the
# working yards.
static func graze(kind:String,nation:int,cell:int,seconds:float) -> int:
	var herd=ANIMALS[kind]
	var count:int=herd.PER_BANK
	return (nation%herd.TEXTURES.size())*count+posmod(floori(seconds*(6. if kind=="apiary" else 25.))+cell*7,count)

# Our own people work in a house taken from others, with their own tools. The
# rope of a well, the peel of an oven and the desk of a scholar reach into the
# building, so they are drawn for every pair of walls and people. In a drill
# hall soldiers of its builders are trained.
const GUESTS:={"well":preload("../art/drawing_guests_atlas.gd"),"oven":preload("../art/baking_guests_atlas.gd"),"academy":preload("../art/studying_guests_atlas.gd")}
# The bank of a pair among the guests, or the one of the builders at home.
static func row(nation:int,people:int) -> int:
	return nation if nation==people else nation*4+people-int(people>nation)

# → the sheet of a yard at work and the picture in it.
static func picture(s:Dictionary,cell:int,kind:String,phase:float,other:=false) -> Array:
	var nation:=walls(s,cell)
	if kind=="barracks":return [training(s.sites[cell]),source(kind,nation,phase)]
	if kind in GUESTS and nation!=s.culture:return [GUESTS[kind],source(kind,row(nation,s.culture),phase)]
	return [SECOND[kind][0] if other else YARDS[kind],source(kind,s.culture,phase)]

static func draw(on: Node2D, kind: String, base: Vector2, phase: float, side:int, held:=0., other:=false) -> void:
	var nation:=walls(on.model.s,on.staff.cell)
	var people:int=on.model.s.culture
	var made:=picture(on.model.s,on.staff.cell,kind,phase,other)
	var sheet=made[0]
	var index:int=made[1]
	var site:Dictionary=on.model.s.sites[on.staff.cell] if kind=="barracks" else {}
	var flip:=axis(kind,nation,side).x<0
	if phase>0:
		var crew:Dictionary=(sheet if kind=="barracks" or other else YARDS[kind]).CAST
		for role in crew:
			if crew[role][index%sheet.PER_BANK]==null:continue
			on.staff.place(role,base+station(kind,nation,side,role,index%sheet.PER_BANK,site))
	elif held>0. and kind in HELD:
		sheet=SECOND[kind][1] if other else HELD[kind]
		index=source(kind,people%sheet.TEXTURES.size(),held)
	elif kind in ANIMALS:
		sheet=ANIMALS[kind]
		index=graze(kind,people,on.staff.cell,on.elapsed)
	if flip:Pen.reflect(on,base)
	Frames.draw(on,sheet,index,base+pivot(kind,nation,side))
	if flip:Frames.transform(on,Vector2.ZERO)
