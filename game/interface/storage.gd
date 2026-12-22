extends RefCounted

# The settings of a warehouse, as in the Settlers II warehouse window
# (RttR ingameWindows/iwBaseWarehouse.cpp): pick one of three rules, then
# click the goods or the people it holds for.
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Houses=preload("../core/warehouses.gd")
const Trades=Houses.Trades
const Pen=preload("../view/brush.gd")
const RULES:=[
	["Collect",Houses.COLLECT,"Fetched here from every other store, one after another.","Called here from every other store, one after another."],
	["Send out",Houses.SEND,"Leaves this store for a building that needs it, or for another store.","Walks over to another store."],
	["Refuse",Houses.STOP,"Not brought here any more. What is here stays, unless you send it out.","Goes home to another store. Whoever lives here stays, unless you send them out."]
]
const COLUMNS:=6

var rule:int=Houses.COLLECT
var people:=false

static func open(town,cell:int) -> bool:
	return G.hub(town.s,cell) and not town.s.sites[cell].get("ruined",false)

# Helpers and soldiers first, then every trade by name.
static func trades() -> Array:
	var names:=Trades.KIT.keys().filter(func(trade):return trade not in [Trades.WATCH,Trades.BOW])
	names.sort()
	return [Houses.HELPER,Houses.SOLDIER]+names.map(func(trade):return Houses.JOB+trade)

func keys() -> Array:
	return trades() if people else Book.GOODS.keys()

func handle(game,action:String,arg:String) -> void:
	var sim=game.sim
	if not open(sim,game.selected):return
	if action=="stores":
		game.modal="stores"
		return
	if game.modal!="stores":return
	var reason:=""
	match action:
		"storepage":people=arg=="people"
		"storerule":
			for row in RULES:
				if str(row[1])==arg:rule=row[1]
		"storeall":reason=Houses.toggle_all(sim,game.selected,keys(),rule)
		"storekey":reason=Houses.toggle(sim,game.selected,arg,rule)
		"storenext":
			var hubs:=G.hubs(sim.s)
			game.act("inspect/"+str(hubs[posmod(hubs.find(game.selected)+int(arg),hubs.size())]))
			game.modal="stores"
	if reason:game.tell(reason)

# Green goes in, gold goes out, a red bar keeps it away.
static func mark(on,setting:int,at:Vector2) -> void:
	if setting==Houses.STOP:
		on.draw_circle(at,7,on.INK)
		on.draw_circle(at,6,Color("c04a35"))
		on.draw_rect(Rect2(at-Vector2(4,1),Vector2(8,2)),on.IVORY)
		return
	var tone:Color=on.MINT if setting==Houses.COLLECT else on.GOLD
	var way:=1. if setting==Houses.COLLECT else -1.
	for ring in [[8.,on.INK],[6.,tone]]:
		var r:float=ring[0]
		on.draw_colored_polygon(PackedVector2Array([at+Vector2(-r,-r*.35*way),at+Vector2(r,-r*.35*way),at+Vector2(0,r*.8*way)]),ring[1])
		on.draw_rect(Rect2(at+Vector2(-r*.35,minf(-r*.35*way,-r*way)),Vector2(r*.7,r*.65)),ring[1])

static func marks(on,state:int,right:Vector2) -> void:
	for row in RULES:
		if state&row[1]:
			mark(on,row[1],right)
			right.x-=17

func draw(on) -> void:
	var sim=on.sim
	var cell:int=on.game.selected
	if not open(sim,cell):return
	var box:=Rect2(on.size/2-Vector2(631,343),Vector2(1262,686))
	var x:=box.position.x
	var y:=box.position.y
	on.window(box,Book.NAMES[sim.s.sites[cell].kind]+"   ·   What comes and goes")
	on.button(Rect2(x+28,y+76,118,38),"Goods","storepage/goods",not people,"","chest",15)
	on.button(Rect2(x+152,y+76,118,38),"People","storepage/people",people,"","person",15)
	var text:=""
	for i in RULES.size():
		var row:Array=RULES[i]
		var r:=Rect2(x+548+232*i,y+76,226,38)
		on.button(r,row[0],"storerule/"+str(row[1]),rule==row[1],row[3 if people else 2],"",16)
		mark(on,row[1],Vector2(r.position.x+24,r.get_center().y))
		if rule==row[1]:text=row[3 if people else 2]
	if people:crowd(on,sim,cell,x,y+126)
	else:shelves(on,sim,cell,x,y+126)
	on.draw_line(Vector2(x+22,y+598),Vector2(box.end.x-22,y+598),on.LINE)
	on.write(text,x+28,y+630,16,on.IVORY)
	on.write("Click "+("a trade" if people else "a good")+" to set or clear this rule.",x+28,y+655,15,on.FAINT)
	on.button(Rect2(x+740,y+617,170,44),"All "+("people" if people else "goods"),"storeall",false,"Set this rule everywhere, or clear it if it is set everywhere","",15)
	if G.hubs(sim.s).size()>1:
		on.button(Rect2(x+918,y+617,190,44),"Next store","storenext/1",false,"Go to the next Hall or storehouse","",15)
	on.button(Rect2(x+1116,y+617,121,44),"Close","close")

func shelves(on,sim,cell:int,x:float,y:float) -> void:
	var height:=minf(92,floorf(462.0/Book.SHELVES.size()))
	var line:=0
	for group in Book.SHELVES:
		var top:=y+height*line
		on.write(group,x+29,top+height*.5,17,on.GOLD,on.heavy)
		var goods:Array=Book.SHELVES[group]
		for i in goods.size():
			var good:String=goods[i]
			var card:=Rect2(x+129+123*i,top,117,height-8)
			var n:=Houses.count(sim,cell,good)
			var hot:bool=on.register(card,"storekey/"+good,"%s  ·  %d here  ·  %d on the island"%[Book.GOODS[good],n,on.totals[good]])
			var state:=Houses.rule(sim.s,cell,good)
			on.plate(card,on.GOLD if hot else on.LINE)
			on.plate(card.grow(-1),on.JADE if state else on.OCEAN)
			var first:=card.size.y-26
			Pen.icon(on,good,card.position+Vector2(26,first*.5+3),minf(first-1,34))
			on.centered(on.shelf_count(n),Rect2(card.position+Vector2(42,4),Vector2(40,first-4)),17,on.MINT if n else on.FAINT)
			on.centered(Book.GOODS[good],Rect2(card.position+Vector2(0,first),Vector2(117,22)),14,on.IVORY)
			marks(on,state,card.position+Vector2(104,first*.5+3))
		line+=1

func crowd(on,sim,cell:int,x:float,y:float) -> void:
	var names:=trades()
	var here:=Houses.tally(sim.s,cell)
	var rows:=ceili(names.size()/float(COLUMNS))
	var height:=minf(36,floorf(462.0/rows))
	for i in names.size():
		var key:String=names[i]
		var card:=Rect2(x+28+202*floori(i/float(rows)),y+height*(i%rows),197,height-3)
		var n:int=here.get(key,0)
		var state:=Houses.rule(sim.s,cell,key)
		var hot:bool=on.register(card,"storekey/"+key,"%s  ·  %d here"%[Houses.title(key),n])
		on.plate(card,on.GOLD if hot else on.LINE,3)
		on.plate(card.grow(-1),on.JADE if state else on.OCEAN,3)
		var middle:=card.get_center().y
		var tool:String="person" if key==Houses.HELPER else "shield" if key==Houses.SOLDIER else "kit/"+Trades.KIT[Houses.title(key)]
		Pen.icon(on,tool,Vector2(card.position.x+14,middle),minf(height-5,24))
		on.write(Houses.title(key),card.position.x+29,middle+5,14,on.IVORY)
		on.write(str(n),card.end.x-42,middle+5,14,on.MINT if n else on.FAINT,on.heavy,on.R,20)
		marks(on,state,Vector2(card.end.x-10,middle))
