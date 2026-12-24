extends RefCounted

const Lens=preload("lens.gd")
const Breeze=preload("breeze.gd")
const Climate=preload("../core/climate.gd")

const Pen = preload("brush.gd")
const ANCHORS = Pen.Measurements
const PLUMES = preload("../art/plumes_atlas.gd")
enum Kind { HEARTH, KITCHEN, FURNACE, STEAM }
# Smoke drifts downwind. A gust lays it over by this much of its height.
const BENT := .8
const FLUES := {
	"oven": Kind.KITCHEN, "inn": Kind.KITCHEN, "pantry": Kind.KITCHEN,
	"butcher": Kind.KITCHEN, "kitchen": Kind.KITCHEN, "cheese": Kind.KITCHEN,
	"kiln": Kind.FURNACE, "foundry": Kind.FURNACE, "smith": Kind.FURNACE,
	"glassworks": Kind.FURNACE, "potter": Kind.FURNACE, "fitter": Kind.FURNACE,
	"brew": Kind.STEAM, "bath": Kind.STEAM
}

static func heat(sim, cell: int) -> float:
	var b: Dictionary = sim.s.sites[cell]
	if not b.ready or b.paused or b.closing or not sim.connected(cell):
		return 0.0
	match b.kind:
		"hall":
			return .74
		"house":
			return .78 if b.served>sim.s.tick else 0.0
		"court","terrace":
			var meals := 0
			for deadline in b.meals:
				meals+=int(deadline>sim.s.tick)
			return float(meals)/b.meals.size()
		"inn":
			if sim.s.feast_until>sim.s.tick and b.output>0:
				return .54
		"lodge":
			return .54 if b.has("harvest") else 0.0
		"bath":
			return 1. if sim.air==Climate.Air.COLD and Climate.lit(sim.s,b) else 0.
		"forester":
			return .54 if b.has("tending") else 0.0
		"hunter":
			return .54 if b.has("hunt") else 0.0
	if not sim.Assignments.ready(b):return 0.0
	# The fire burns on while the good is on its way to the flag.
	if b.has("errand"):return 0.0 if sim.Doorstep.waiting(b) or sim.Doorstep.outdoors(b.kind) else (1.0 if FLUES.has(b.kind) else .56)
	if b.progress<=0.0:return 0.0
	if sim.Book.RECIPES.has(b.kind) and not sim.producing(cell):
		return 0.0
	return 1.0 if FLUES.has(b.kind) else .56

static func chimney(on, cell: int, p: Vector2, culture: int, kind: String) -> void:
	var side:int=Lens.side(on.model.s.sites.get(cell,{}).get("facing",0))
	var key := Pen.key(Pen.profile(culture,side),kind)
	if not ANCHORS.FLUES.has(key):
		return
	var level := .47 if kind=="outpost" else heat(on.model,cell)
	if level<=0:
		return
	var tone: int = FLUES.get(kind,Kind.HEARTH)
	var t: float = on.elapsed
	var way := signf(Breeze.heading().x)
	var gust := Breeze.force(on.model.s.seed,p,t)
	for flue in ANCHORS.FLUES[key]:
		var f := posmod(int(t*13.0)+cell*7+int(flue.x)*3,64)
		var strength := level*(.94+.06*sin(cell*.7+t*2.83))
		var mouth: Vector2 = (p+flue*Pen.direction(culture,kind,side)).round()
		Pen.Frames.matrix(on,Transform2D(Vector2(way,0),Vector2(-way*BENT*gust,1.-.25*gust),mouth))
		Pen.Frames.draw(on,PLUMES,tone*64+f,Vector2.ZERO,1.0,Color(1.0,1.0,1.0,strength))
	Pen.Frames.transform(on,Vector2.ZERO)
