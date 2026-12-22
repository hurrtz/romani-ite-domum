extends RefCounted

# What the harbour and the shipyard add to their panels: expeditions
# (RttR ingameWindows/iwHarborBuilding.cpp) and the choice between boats
# and ships (iwBuilding of the shipyard).
const Book=preload("../core/catalog.gd")
const Ports=preload("../core/harbours.gd")
const Ships=preload("../core/ships.gd")
const TASKS:={"colony":["Expedition","Load %s and a building crew to found a harbour on another coast"],
	"explore":["Exploration","Three scouts sail along unknown coasts and come home"]}

static func handle(game,action:String,arg:String) -> void:
	var sim=game.sim
	var why:=""
	match action:
		"prepare":
			why=Ports.prepare(sim,game.selected,arg)
			if not why:why=TASKS[arg][0]+" in preparation"
		"standdown":
			why=Ports.cancel(sim,game.selected,arg)
			if not why:why=TASKS[arg][0]+" cancelled. Everything is back in store"
		"slipmode":
			why=Ships.set_mode(sim,game.selected,arg=="ships")
			if not why:why="The shipyard builds "+("ships" if arg=="ships" else "boats")
	game.tell(why)

static func details(sim,cell:int) -> String:
	var b:Dictionary=sim.s.sites[cell]
	for task in TASKS:
		if b.has(task):return TASKS[task][0]+"  ·  "+Ports.gathered(sim.s,cell,task)
	var piled:=0
	for goal in b.get("quay",{}):piled+=Ports.size(b.quay[goal])
	if piled:return "%d on the quay, waiting for a ship"%piled
	return fleet(sim) if sim.s.get("ships",[]) else "No ships yet  ·  Build them at a shipyard"

static func fleet(sim) -> String:
	var n:int=sim.s.get("ships",[]).size()
	return "no ships yet" if not n else "1 ship in the fleet" if n==1 else "%d ships in the fleet"%n

# The ship that waits for orders at this harbour point.
static func waiting(sim,cell:int) -> Dictionary:
	for ship in sim.s.get("ships",[]):
		if Ships.standing(sim,ship)==cell:return ship
	return {}

static func controls(on,cell:int,p:Vector2) -> void:
	var b:Dictionary=on.sim.s.sites[cell]
	var ship:=waiting(on.sim,cell)
	if ship:on.button(Rect2(p,Vector2(326,36)),"Give orders to "+Ships.title(on.sim.s,ship),"ship/"+str(ship.id),true,"The expedition is on board","",15)
	else:
		var i:=0
		for task in TASKS:
			var hint:String=TASKS[task][1]
			if task=="colony":hint=hint%Book.label(Ports.cargo_of(task))
			on.button(Rect2(p+Vector2(167*i,0),Vector2(159,36)),("Cancel " if b.has(task) else "")+TASKS[task][0].to_lower() if b.has(task) else TASKS[task][0],
				("standdown/" if b.has(task) else "prepare/")+task,b.has(task),"Put everything back into store" if b.has(task) else hint,"",15)
			i+=1
	on.button(Rect2(p+Vector2(0,43),Vector2(211,36)),"What comes and goes","stores",false,"Collect, send out or refuse goods and people","chest",15)
	on.button(Rect2(p+Vector2(217,43),Vector2(109,36)),"Destroy","retire",false,"Remove this building","",15)

static func slip(on,cell:int,p:Vector2) -> void:
	var b:Dictionary=on.sim.s.sites[cell]
	var ships:bool=b.has("ships")
	on.button(Rect2(p,Vector2(159,37)),"Boats","slipmode/boats",not ships,"Rowing boats for ferries, one plank each","board",15)
	on.button(Rect2(p+Vector2(167,0),Vector2(159,37)),"Ships","slipmode/ships",ships,"Ships for harbours, ten planks each","",15)

static func progress(sim,b:Dictionary) -> String:
	if b.has("skiff_for"):return "Light rowing boat  ·  2 logs and 4 planks"
	if b.has("ships"):return "One plank for each step  ·  "+fleet(sim)
	if sim.on_skylark(b):return "The Skylark  ·  %d / 3   %s"%[b.stage+1,Book.STAGES[b.stage].name]
	return "%d boats in store"%sim.total_stock().boat
