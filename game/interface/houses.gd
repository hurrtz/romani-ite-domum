extends "page.gd"

# How many of each building stand, and how many are under way
# (RttR iwBuildings).
const ACROSS:=10
const PLACE:=Vector2(66,72)

func title() -> String:
	return "Buildings"

func kinds() -> Array:
	var list:=["hall"]
	for group in preload("ground.gd").ORDER:
		for kind in Book.GROUPS[group]:
			if sim.Climate.idle(sim.s,kind) or sim.Research.idle(sim.s,kind):continue
			if kind not in Book.CIVIC or Book.CIVIC[kind].shore==sim.s.culture or sim.count(kind,false):list.append(kind)
	return list

func size(_on) -> Vector2:
	return Vector2(ACROSS*PLACE.x-4,ceili(kinds().size()/float(ACROSS))*PLACE.y-4)

func draw(on) -> void:
	var up:={}
	var planned:={}
	for b in sim.s.sites.values():
		if b.closing or b.has("taken"):continue
		var tally:Dictionary=up if b.ready else planned
		tally[b.kind]=tally.get(b.kind,0)+1
	var list:=kinds()
	for i in list.size():
		var kind:String=list[i]
		var spot:=area(i%ACROSS*PLACE.x,floori(i/float(ACROSS))*PLACE.y,PLACE.x-4,PLACE.y-4)
		var some:bool=up.has(kind) or planned.has(kind)
		var hot:bool=on.register(spot,"open/help/"+kind if kind!="hall" else "block",Book.NAMES[kind])
		on.field(spot,false,hot)
		on.thumb(kind,Book.CIVIC[kind].shore if kind in Book.CIVIC else sim.s.culture,spot.position+Vector2(31,27),Color.WHITE if some else Color(1,1,1,.36))
		if some:on.write(str(up.get(kind,0))+(" + %d"%planned[kind] if planned.has(kind) else ""),spot.position.x,spot.end.y-4,14,on.INK,on.heavy,on.C,spot.size.x)
