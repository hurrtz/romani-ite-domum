extends RefCounted

# The card of one ship: what it carries, where it is bound and, when an
# expedition waits for orders, the six arrows of the Settlers II window
# (RttR ingameWindows/iwShip.cpp).
const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Ships=preload("../core/ships.gd")
const Ports=preload("../core/harbours.gd")
const Atlas=preload("../core/landmarks.gd")
const Lens=preload("../view/lens.gd")
const Shipping=preload("../view/shipping.gd")
const Pen=preload("../view/brush.gd")
const SLOTS:=[Vector2(0,-49),Vector2(107,-26),Vector2(107,26),Vector2(0,49),Vector2(-107,26),Vector2(-107,-26)]

var id:=-1
var following:=false

func clear() -> void:
	id=-1
	following=false

func ship(town) -> Dictionary:
	return Ships.find(town.s,id) if id>=0 else {}

func open(game,number:int) -> void:
	if not Ships.find(game.shown().s,number):return
	game.reset_tools()
	game.modal=""
	id=number
	following=true
	refresh(game,0.)
	game.center=spot(game)

func spot(game) -> Vector2:
	return Shipping.pose(game.shown(),ship(game.shown()),game.accumulator/game.Sim.STEP).pos+Vector2(60,-20)

func refresh(game,delta:float) -> void:
	if ship(game.shown()).is_empty():
		clear()
		return
	if following:game.center=game.center.lerp(spot(game),1.-exp(-8.*delta))

func handle(game,action:String,arg:String) -> void:
	var sim=game.sim
	if action=="ship":
		open(game,int(arg))
		return
	if action=="followship":
		following=not following
		return
	var vessel:=ship(sim)
	if vessel.is_empty():return
	var name:=Ships.title(sim.s,vessel)
	var here:=Ships.standing(sim,vessel)
	var why:=Ships.command(sim,id,{"course":"sail","colony":"found","homeward":"home"}[action],int(arg))
	if why:
		game.tell(why)
		return
	match action:
		"course":game.tell(name+" sets sail")
		"homeward":game.tell(name+" is unloading" if vessel.phase=="unloading" else name+" sails home")
		"colony":
			clear()
			game.act("inspect/"+str(here))
			game.tell("Harbour founded. The builders are at work")
	if action!="colony":following=true

static func place(s:Dictionary,cell:int) -> String:
	return "Harbour point" if not s.sites.has(cell) else Atlas.title(Atlas.origin(s,cell))

func draw(on) -> void:
	var sim=on.sim
	var s:Dictionary=sim.s
	var vessel:=ship(sim)
	if vessel.is_empty():return
	var orders:bool=vessel.phase=="ready" and not on.game.watching
	var box:=Rect2(on.size.x-376,226. if on.game.sim.rival else 100.,358,518. if orders else 372.)
	var x:=box.position.x
	var y:=box.position.y
	on.window(box,Ships.title(s,vessel))
	Pen.house(on,"skylark",Vector2(x+66,y+152),s.culture,.72)
	on.write(Ships.status(s,vessel),x+128,y+92,17,on.GOLD if orders else on.IVORY,on.heavy)
	var home:int=vessel.home
	on.write("From",x+128,y+118,14,on.FAINT)
	on.write(place(s,home) if home>=0 else "No harbour yet",x+168,y+118,14,on.IVORY,on.normal,on.L,172)
	if vessel.goal>=0:
		on.write("To",x+128,y+139,14,on.FAINT)
		on.write(place(s,vessel.goal),x+168,y+139,14,on.IVORY,on.normal,on.L,172)
	on.draw_line(Vector2(x+22,y+163),Vector2(x+336,y+163),on.LINE)
	hold(on,s,vessel,x+22,y+172)
	var foot:=box.end.y-61
	if orders:
		compass(on,sim,vessel,Vector2(x+179,y+341))
		var here:=Ships.standing(sim,vessel)
		var free:bool=here!=vessel.home and Ports.plot(sim,here)>=0
		if free:on.button(Rect2(x+22,foot,153,43),"Found colony","colony",true,"Build a harbour here with what is on board","home",15)
		else:
			on.plate(Rect2(x+22,foot,153,43),on.OCEAN)
			on.centered("Choose a course" if here==vessel.home else "Point is taken",Rect2(x+22,foot,153,43),15,on.FAINT)
		on.button(Rect2(x+183,foot,153,43),"Unload" if here==vessel.home else "Sail home","homeward",false,"Put everything back into the harbour" if here==vessel.home else "Take everything back","",15)
	else:
		on.button(Rect2(x+22,foot,153,43),"Stop following" if following else "Follow ship","followship",following,"","",15)
		on.button(Rect2(x+183,foot,153,43),"Close","close",false,"","",15)

func hold(on,s:Dictionary,vessel:Dictionary,x:float,y:float) -> void:
	var load:Dictionary=vessel.cargo
	on.write("On board",x,y+17,14,on.FAINT)
	on.write("%d of %d places"%[Ports.size(load),Ships.CAPACITY],x+157,y+17,14,on.FAINT,on.normal,on.R,157)
	var items:=[]
	for good in load.goods:items.append([good,load.goods[good],Book.GOODS.get(good,Book.name_of(good))])
	if load.people:items.append(["person",load.people.size(),"Builders" if vessel.task=="colony" else "Scouts" if vessel.task=="explore" else "People"])
	if load.guards:items.append(["shield",load.guards.size(),"Soldiers"])
	if items.is_empty():
		on.plate(Rect2(x,y+27,314,72),on.OCEAN)
		on.centered("The hold is empty",Rect2(x,y+27,314,72),15,on.FAINT)
		return
	for i in mini(items.size(),8):
		var slot:=Rect2(x+79*(i%4),y+27+37*floori(i/4.),76,34)
		on.register(slot,"block","%s  ·  %d"%[items[i][2],items[i][1]])
		on.plate(slot,on.OCEAN)
		Pen.icon(on,items[i][0],slot.position+Vector2(20,17),25)
		on.write(str(items[i][1]),slot.position.x+41,slot.position.y+23,16,on.IVORY,on.heavy)

# Arrows point the way the ship leaves on the screen. A dark one has no
# free harbour point.
func compass(on,sim,vessel:Dictionary,middle:Vector2) -> void:
	var to:=Ships.ways(sim,vessel,Lens.turn)
	on.centered("Choose a course",Rect2(middle-Vector2(157,87),Vector2(314,18)),14,on.FAINT)
	for i in SLOTS.size():
		var r:=Rect2(middle+SLOTS[i]-Vector2(50,22),Vector2(100,44))
		var dir:=Vector2.UP.rotated(i*PI/3.)
		var tone:Color=on.LINE
		if to.has(i):
			var hot:bool=on.register(r,"course/"+str(to[i]),"Sail %s to the next free harbour point"%Ships.WAYS[i])
			on.plate(r,on.GOLD if hot else on.LINE)
			on.plate(r.grow(-1),on.JADE)
			tone=on.GOLD
		else:on.plate(r,on.OCEAN)
		var p:=r.get_center()
		var side:=dir.orthogonal()
		on.draw_line(p-dir*12,p+dir*4,tone,4.)
		on.draw_colored_polygon(PackedVector2Array([p+dir*14,p+side*9+dir,p-side*9+dir]),tone)
	on.draw_circle(middle,3,on.FAINT)
