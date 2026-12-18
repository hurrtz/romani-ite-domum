extends RefCounted

const Surface=preload("../view/surface.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")
const Life = preload("../view/life.gd")
const Carrier = preload("carrier.gd")
const Store = preload("../core/flag_store.gd")

# The order keeps its identity while sections, carriers and mules change.
# The camera belongs to the player. No part of it is required to deliver.
var key := -1
var target := -1
var good := ""
var runner := -1
var spot := Vector2.ZERO

func clear() -> void:
	key = -1
	runner = -1
	target = -1
	good = ""

func open(game,id: int) -> void:
	var freight: Dictionary = game.shown().s.freight
	if not freight.has(id):
		game.tell("That delivery has arrived")
		return
	game.reset_tools()
	game.modal = ""
	key = id
	target = freight[id].to
	good = freight[id].good
	game.sound.narrator.speak("relay")
	refresh(game,0)
	game.center = spot

# The supply page offers the longest remaining journey of this good.
func choose(town, kind: String) -> int:
	var longest := 0
	var choice := -1
	for id in town.s.freight:
		var q: Dictionary = town.s.freight[id]
		var remaining: int = q.path.size()-q.cursor
		if q.good==kind and remaining>longest:
			choice = id
			longest = remaining
	return choice

func refresh(game, delta: float) -> void:
	var town = game.shown()
	if not town.s.freight.has(key):
		if town.s.sites.has(target):
			game.selected = target
			game.center = G.pos(target)
			game.tell(Book.GOODS[good]+" delivered to "+Book.NAMES[town.s.sites[target].kind])
		clear()
		return
	var q: Dictionary = town.s.freight[key]
	runner = q.runner
	var position := G.pos(q.path[q.cursor])
	spot = position
	if q.has("slot"):
		spot=Life.queue_spot(q.path[q.cursor],q.slot)
	elif runner>=0:
		var p: Dictionary = town.s.carriers[runner]
		var person := Life.person_pos(p,town,game.accumulator/town.STEP)
		# An empty worker is still on the way to collect the parcel.
		spot = person if p.loaded else position.lerp(person,.36)
		if p.mule and p.loaded:
			spot=person.lerp(Life.stance(p,town,game.accumulator/town.STEP).animal,.5)
	elif town.sections.flags.has(q.path[q.cursor]):
		spot += Pen.FLAG_OFFSET
	var aim := spot+Vector2(45,-18)
	if game.speed==0 or game.capture:
		game.center = aim
	else:
		game.center = game.center.lerp(aim,1.0-exp(-10*delta))

func mark(on: Node2D, town) -> void:
	var q: Dictionary = town.s.freight.get(key,{})
	if q.is_empty():
		return
	for i in range(q.cursor+1,q.path.size()):
		var b:=Surface.Relief.pos(town.s,q.path[i])
		Surface.line(on,town.s,q.path[i-1],q.path[i],Color("ffe07c"),2,5,Color("43252d94"),4)
		if town.sections.flags.has(q.path[i]) or q.path[i]==target:
			on.draw_circle(b,6,Color("402827"))
			on.draw_circle(b,4,Color("ffdf77"))
	if runner<0 and not q.has("slot"):
		on.draw_set_transform(Surface.Relief.lift(town.s,spot),0,Vector2(1,.48))
		on.draw_arc(Vector2.ZERO,18,0,TAU,32,Color("ffde74"),3,true)
		on.draw_set_transform(Vector2.ZERO)

static func progress(town, q: Dictionary, alpha: float) -> float:
	var distance: float = q.cursor
	if q.runner>=0:
		var p: Dictionary = town.s.carriers[q.runner]
		if p.loaded:
			var start: float = Store.track(p).find(q.path[q.cursor])
			var along: float = p.position-(1.0-alpha)*p.velocity
			# The runner can be walking to collect when the order is
			# allocated, so only add forward distance once carrying.
			if not p.wait:
				distance += (along-start)*(1 if p.forward else -1)
	return clampf(distance/(q.path.size()-1),0,1)

# Report the same obstacles that prevent the next pickup. A runner
# walking empty has already reserved a place and can still collect.
static func delay(town, id: int) -> Dictionary:
	var s: Dictionary=town.s
	var q: Dictionary=s.freight[id]
	if q.runner>=0: return {}
	var p: Dictionary=s.carriers[town.Relay.owner(q,town.sections)]
	var dest:=Store.destination(p.line,town.Relay.forward(q,p.line),q)
	if s.markers.has(dest):
		var store:=Store.new(s)
		if not store.open(s,dest,id):
			var count: int=store.waiting.get(dest,[]).size()
			var title:="Flag full" if count==Store.CAPACITY else ("Places reserved" if store.count(dest)==Store.CAPACITY else "Roads congested")
			var detail:="%d here  ·  %d due"%[count,store.arriving.get(dest,[]).size()]
			return {"title":title,"detail":detail,"cell":dest,"action":"Inspect flag"}
	# The road whose crew carries this load, or lends hands to its door.
	var need: int=town.Posts.need(town,p,q)
	var post: Dictionary=town.Posts.host(s,town.sections,p,q,need)
	var base: int=town.Posts.station(post) if post.line.size()>2 else p.line.front()
	if post.quota>=0 and post.quota<need and not town.Roadworks.affected(town.closing,q):
		var crew:="a handler" if p.mule else ("a carrier" if need==1 else "%d carriers"%need)
		var detail:="Road set to %d"%post.quota
		return {"title":"Needs "+crew,"detail":detail,"cell":base,"action":"Staff road"}
	if p.has("staff") or p.wait: return {}
	var ready: int=town.Posts.waiting(s,post).size()
	if ready<need:
		var info:="%d of %d ready"%[ready,need]
		return {"title":"Waiting for crew","detail":info,"cell":base,"action":"Inspect road"}
	return {}

func draw(on) -> void:
	var s: Dictionary = on.sim.s
	var q: Dictionary = s.freight.get(key,{})
	if q.is_empty():
		return
	var box := Rect2(on.size.x-376,226 if on.game.sim.rival else 100,358,354)
	var x := box.position.x
	var y := box.position.y
	on.window(box,Book.GOODS[q.good]+" in transit")
	Pen.icon(on,q.good,Vector2(x+59,y+110),56)
	var stage := "At the workshop" if not q.aboard else "Waiting at a flag"
	var description := "Awaiting a carrier"
	var stop:=delay(on.sim,key)
	if stop:
		stage=stop.title
		description=stop.detail
	elif runner>=0:
		var p: Dictionary = s.carriers[runner]
		description = on.person_name(p.staff[0])
		stage = Carrier.status(s,p)
		if p.loaded and p.mule and p.extra>=0:
			stage = "Two on a mule"
	on.write(stage,x+112,y+103,19,on.IVORY,on.heavy)
	on.write(description,x+112,y+131,16,on.GOLD,on.heavy)
	on.draw_line(Vector2(x+22,y+155),Vector2(x+336,y+155),on.LINE)
	for i in 2:
		var site: Dictionary = s.sites[q.from if i==0 else q.to]
		on.write("Origin" if i==0 else "Final stop",x+22,y+183+29*i,15,on.FAINT)
		on.write(Book.NAMES[site.kind],x+129,y+183+29*i,16,on.IVORY,on.heavy)
	var remaining := 0
	for i in range(q.cursor+1,q.path.size()):
		if on.sim.sections.flags.has(q.path[i]):
			remaining += 1
	var leg := "Final section" if remaining==0 else ("1 flag ahead" if remaining==1 else "%d flags ahead"%remaining)
	on.write(leg,x+22,y+250,16,on.MINT,on.heavy)
	on.write("Following goods",x+157,y+250,15,on.FAINT,on.normal,on.R,177)
	on.progress_bar(Rect2(x+22,y+263,314,6),progress(on.sim,q,on.game.accumulator/on.sim.STEP),on.MINT)
	if stop:
		on.button(Rect2(x+22,y+289,153,43),"Stop following","close",false,"","",15)
		on.button(Rect2(x+183,y+289,153,43),"Inspect "+stop.action.get_slice(" ",1) if on.game.watching else stop.action,"inspect/"+str(stop.cell),true,"Visit the stop holding up this delivery","",15)
	else:
		on.button(Rect2(x+22,y+289,314,43),"Stop following","close",true)
