extends "page.gd"

# A village, a buried treasure or the old gate.
const Atlas:=preload("../core/landmarks.gd")
const Allies:=preload("../core/allies.gd")
const Party:=preload("../core/expedition.gd")
const Exchange:=Party.Exchange
const Gateway:=preload("../view/gateway.gd")
const Gate:=Gateway.Gate
const WIDTH:=320.

func e() -> Dictionary:
	return sim.s.landmarks.get(cell,{})

func gate() -> bool:
	return Gate.covers(sim.s,cell)

func village() -> bool:
	return e().get("id",0)>=Atlas.CULTURE

func gone() -> bool:
	return not gate() and e().get("found",-1)<0

func title() -> String:
	return "The old gate" if gate() else Atlas.NAMES[e().id]

func words() -> String:
	if gate():
		var gap:int=Gate.gap(sim)
		if Gate.awake(sim.s):return Gate.INSCRIPTION+"\nThe gate is open."
		return Gate.INSCRIPTION+"\nIt sleeps until the land around it is yours. "+("One more point." if gap==1 else "%d more points."%gap)
	if sim.s.mission.get("cell")==cell:return Party.progress(sim.s)
	if e().resolved>=0:return Allies.status(sim,cell) if village() else "The treasure is yours."
	return "%s\n%s"%[Atlas.RELICS[e().id],Atlas.description(e().id)]

# → [[caption, command, what it costs, what it brings, possible], …]
func offers() -> Array:
	var list:=[]
	if gate():
		if Gate.awake(sim.s):list.append(["Step through","open/arrival",{},{},true])
		return list
	if not may_order():return list
	var m:Dictionary=sim.s.mission
	if m:
		if m.cell==cell:
			if m.stage=="packing":list.append(["Call it off",".recall",{},{},true])
			else:list.append(["Follow them","journey",{},{},true])
		return list
	if not village():
		if e().resolved<0:list.append(["Fetch the chest",".send/search",{},Atlas.REWARDS[e().id],true])
		return list
	var near:bool=not Atlas.posts(sim,cell).is_empty()
	if e().resolved<0:
		list.append(["Send gifts",".send/offer",Party.cost(e().id,"offer",0),{},near])
		list.append(["Attack","open/attack/%d"%cell,{},{},Party.army(sim,cell).limit>0])
	else:
		list.append(["Trade",".send/caravan",Exchange.packs(e(),false),Exchange.deal(e()).bring,near])
		var crew:=team()
		list.append(["Games",".send/games",Party.cost(e().id,"games",maxi(1,crew.size())),{},near and crew.size()>0])
	return list

# Whoever the nearest garrison can spare for the games.
func team() -> Array:
	var posts:Array=Atlas.posts(sim,cell)
	if not posts:return []
	var ready:Array=Party.muster(sim.s,posts[0])
	return ready.slice(0,ready.size()-1)

func note() -> String:
	if gate() or not village() or sim.s.mission or not may_order():return ""
	return "" if offers().any(func(row):return row[4]) else "No garrison of yours reaches this village."

func size(on) -> Vector2:
	var height:float=136.+on.height_of(words(),WIDTH,16)+8+offers().size()*38
	if note():height+=24
	return Vector2(WIDTH,height+48)

func draw(on) -> void:
	on.field(area(0,0,WIDTH,128))
	if gate():Gateway.draw(on,at(WIDTH*.5,112),Gateway.moment(),1. if Gate.awake(sim.s) else 0.,.8)
	elif village():Pen.miniature(on,"outpost",e().id-Atlas.CULTURE,area(20,6,200,116),1.)
	else:Pen.cache(on,e().id,9 if e().resolved>=0 else 0,at(120,84),1.)
	if not gate():
		Pen.relic(on,e().id,at(WIDTH-52,64),50.)
		on.register(area(WIDTH-84,34,64,60),"block",Atlas.RELICS[e().id]+"\n"+Atlas.description(e().id))
	var y:float=on.lines(words(),at(0,0).x,at(0,150).y,WIDTH,16,on.INK,0.,on.C)-box.position.y-8
	for row in offers():
		on.button(area(0,y,120,32),row[0],row[1],row[0]=="Attack","",row[4])
		var x:=136.
		for side in [row[2],row[3]]:
			if side==row[3] and row[3] and row[2]:
				on.sign_at("right",at(x+4,y+16),on.INK)
				x+=22
			for good in side:
				on.write(str(side[good]),at(x,0).x,at(0,y+22).y,16,on.INK,on.heavy)
				on.good(good,at(x+22,y+16))
				on.register(area(x-4,y+2,42,28),"block",Book.GOODS[good])
				x+=42
		y+=38
	if note():on.centered(note(),area(0,y,WIDTH,20),15,on.DIM,on.normal)
	on.token(at(WIDTH*.5-20,box.size.y-40),"hand","go/%d"%cell,"Go there")

func act(parts:Array) -> void:
	var why:=""
	match parts[0]:
		".recall":why=Party.cancel(sim)
		".send":
			var choice:String=parts[1]
			var posts:Array=Atlas.posts(sim,cell)
			var post:int=posts[0] if posts else G.HOME
			var crew:=team() if choice=="games" else []
			why=Party.begin(sim,cell,post,choice,crew.size(),crew)
	if why:game.tell(why)
	else:game.sound.cue("place")
