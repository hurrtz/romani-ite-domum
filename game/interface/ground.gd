extends "page.gd"

# The window for a place on the ground, as in Settlers II: the buildings
# that fit there, or what a flag or a road can do.

const Plans=preload("../core/blueprints.gd")
const Mettle=preload("../core/mettle.gd")
const Artifacts=preload("../core/artifacts.gd")
const PLOT:=Vector2(62,55)
const GAP:=4.
const ORDER:=["Village","Craft","Food","Harvest","Guilds","Metal","Arms","Watch","Civic"]
# The size looked at last, for the next plot.
static var tab:=1
var kinds:=[]
var why:={}
var ceiling:=0
var mountain:=false
var may_flag:=false
var state:=""
var version:=-1
var over:=""
var side:=0

func begin(words:Array) -> void:
	super(words)
	refresh()

func refresh() -> void:
	version=sim.revision
	var s:Dictionary=sim.s
	state="plot"
	if sim.sections.flags.has(cell):state="flag"
	elif s.roads.has(cell) or sim.Sea.channel(s,cell):state="road"
	may_flag=may_order() and state!="flag" and sim.flag_issue(cell).is_empty()
	ceiling=0
	kinds.clear()
	why.clear()
	if state!="plot" or not may_order() or not sim.open_land.has(cell):return
	mountain=sim.veins.has(cell)
	if sim.can_build(cell,"mine" if mountain else "well",false).is_empty():ceiling=1 if mountain else sim.capacity(cell)
	if ceiling:fill(clampi(tab,1,ceiling))

# More to a row where many fit, so the window stays low.
func columns() -> int:
	return 6 if kinds.size()<=18 else 9

func fill(size:int) -> void:
	if not mountain:tab=size
	over=""
	kinds.clear()
	why.clear()
	for group in ORDER:
		for kind in Book.GROUPS[group]:
			if (kind in sim.Geology.MINES)!=mountain or not mountain and Plans.size_of(kind)!=size:continue
			if kind in Book.CIVIC and Book.CIVIC[kind].shore!=sim.s.culture:continue
			if sim.Climate.idle(sim.s,kind) or sim.Research.idle(sim.s,kind):continue
			kinds.append(kind)
			why[kind]=sim.can_build(cell,kind,false).trim_prefix("Only a flag fits. ")

func gone() -> bool:
	if version!=sim.revision:refresh()
	return state=="plot" and not ceiling and not may_flag and not colony()

# With the cheat a Hall can be founded anywhere on a coast.
func colony() -> bool:
	return game.winter and not sim.landing(cell).is_empty()

func title() -> String:
	match state:
		"flag":return "Waterway" if sim.Sea.channel(sim.s,cell) and not sim.s.markers.has(cell) else "Flag"
		"road":return "Waterway" if sim.Sea.channel(sim.s,cell) else "Road"
	return "Mine" if mountain and ceiling else "Building site" if ceiling else "Flag"

func trip() -> Dictionary:
	if state!="road":return sim.s.get("patrols",{}).get(cell,{})
	return sim.Patrol.paver(sim.s,sim.Patrol.stretch(sim,cell)) if sim.s.has("patrols") and sim.s.roads.has(cell) else {}

func size(_on) -> Vector2:
	if state=="plot" and ceiling:
		return Vector2(columns()*(PLOT.x+GAP)-GAP,48+ceili(kinds.size()/float(columns()))*(PLOT.y+GAP)+48)
	return Vector2(maxf(144.,tools().size()*48.-8.),62. if trip() else 40.)

# → [[mark, command, hint], …]
func tools() -> Array:
	var c:=str(cell)
	var row:=[]
	if not may_order():return row
	if state=="flag" and sim.s.markers.has(cell):
		row=[["road","path/"+c,"Build a road from here"]]
		if sim.Sea.can_launch(sim,cell):row.append(["boat","water/"+c,"Open a waterway"])
		if trip():row.append(["door","recall/"+c,"Call them home"])
		else:
			row.append(["survey","trail/"+c+"/survey","Send a geologist"])
			row.append(["sandal","trail/"+c+"/scout","Send a scout"])
		if not sim.G.halls(sim.s).any(func(hall):return sim.front(hall)==cell):row.append(["unflag","unflag/"+c,"Pull the flag down"])
	else:
		if may_flag:row.append(["flag","flag/"+c,"Set a flag"])
		if state=="road":
			if trip():row.append(["door","recall/%d"%trip().line[0],"Call them home"])
			elif sim.Research.has(sim.s,"paving") and sim.s.roads.has(cell):
				var line:Array=sim.Patrol.stretch(sim,cell)
				if sim.Patrol.bare(sim.s,line):row.append(["","pave/"+c,"Pave the road for %d stone"%sim.Patrol.slabs(sim.s,line)])
			row.append(["dig","cut/"+c,"Remove the road"])
		if colony():row.append(["horn","foundhall/"+c,"Found a Hall"])
	return row

func draw(on) -> void:
	if state=="plot" and ceiling:
		plot(on)
		return
	var row:=tools()
	var x:=roundf((box.size.x-row.size()*48+8)*.5)
	for i in row.size():
		if row[i][0]:
			on.token(at(x+i*48,0),row[i][0],row[i][1],row[i][2])
			continue
		# What costs stone shows a stone.
		var spot:=area(x+i*48,0,40,40)
		on.raised(spot,false,on.register(spot,row[i][1],row[i][2]))
		on.good("stone",spot.get_center())
	if trip():on.centered(sim.Patrol.status(trip()),area(0,44,box.size.x,20),15,on.INK,on.normal)

func plot(on) -> void:
	if not mountain:
		for i in ceiling:
			on.button(area(i*84,6,80,28),Plans.SIZES[i+1],".tab/%d"%(i+1),tab==i+1)
	elif Artifacts.has(sim.s,Artifacts.SPOON):seam(on)
	var row:=tools()
	for i in row.size():on.token(at(box.size.x-40-i*48,0),row[i][0],row[i][1],row[i][2])
	over=""
	for i in kinds.size():
		var kind:String=kinds[i]
		var cell_box:=area(i%columns()*(PLOT.x+GAP),48+floori(i/float(columns()))*(PLOT.y+GAP),PLOT.x,PLOT.y)
		var free:bool=why[kind]==""
		var hot:bool=on.register(cell_box,"build/%d/%s/%d"%[cell,kind,side] if free else "block")
		if hot:over=kind
		on.field(cell_box,false,hot)
		on.thumb(kind,sim.s.culture,cell_box.get_center(),Color.WHITE if free else Color(1,1,1,.32))
	var low:=box.size.y-44
	if not over:
		on.lines("Choose a building. R turns its entrance.",at(2,low+16).x,at(2,low+16).y,box.size.x,15,on.DIM)
		return
	on.write(Book.NAMES[over],at(2,0).x,at(0,low+15).y,17,on.INK,on.heavy)
	var x:=box.size.x-10
	var cost:Dictionary=sim.Research.price(sim.s,over)
	for good in cost.keys():
		on.write(str(cost[good]),at(x-32,0).x,at(0,low+15).y,15,on.INK,on.heavy,on.R,30)
		on.good(good,at(x-42,low+10))
		x-=58
	var words:String=why[over] if why[over] else Book.DESCRIPTIONS[over]
	var tone:Color=on.WARN if why[over] else on.DIM
	# For a garrison it matters more on what ground it would stand.
	var ground:=Mettle.post(sim.s,cell,sim.s.culture) if over in Book.GARRISONS and not why[over] else ""
	if ground:
		words=ground
		tone=on.WARN if Mettle.weak(sim.s,cell,sim.s.culture) else on.GOOD
	on.write(words,at(2,0).x,at(0,low+37).y,14 if on.length_of(words,15)>box.size.x-4 else 15,tone)

# What a mine here would find, read from the south-pointing spoon.
func seam(on) -> void:
	var x:=0.
	for kind in sim.Geology.MINES:
		var left:int=sim.Geology.left(sim.s,cell,kind)
		if not left:continue
		on.good(Book.RECIPES[kind].out,at(x+12,20))
		on.write(str(left),at(x+27,0).x,at(0,26).y,16,on.INK,on.heavy)
		on.register(area(x,4,56,32),"block","%s\n%d loads within reach"%[sim.Geology.LABEL[kind],left])
		x+=60.
	if not x:on.write("No ore within reach",at(2,0).x,at(0,26).y,16,on.DIM)

func act(words:Array) -> void:
	match words[0]:
		".tab":fill(clampi(int(words[1]),1,ceiling))
		".turn":
			var step:=int(words[1])
			side=sim.Entrances.turn(side if side else front(),step)

# The entrance the site would get on its own.
func front() -> int:
	var way:Array=sim.Entrances.plan(sim,cell,false,sim.Entrances.AUTO,over if over else "well")
	return way[1]-cell if way else sim.G.SIDE

# What the island shows while the pointer rests on a building.
func ghost() -> Dictionary:
	return {"cell":cell,"kind":over,"side":side} if over else {}
