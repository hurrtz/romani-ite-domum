extends RefCounted

const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Invitations = preload("invitations.gd")
const Selling = preload("selling.gd")
const Roster = preload("crewbook.gd")
const Workers = preload("../view/workers.gd")
const Watch = preload("../core/garrison.gd")
const Storage = preload("storage.gd")
const Quay = preload("quay.gd")
const Pen = preload("../view/brush.gd")

static func grove(sim, cell: int) -> Dictionary:
	var trees:Array=sim.Forester.clearings(sim,cell)
	for path in sim.gathering_routes(cell,"lodge"):
		trees.append(path.back())
	return sim.Forester.coverage(sim,trees)

static func foresters(on, sim, cell: int, p: Vector2) -> void:
	var service := grove(sim,cell)
	var hut: int = service.hut
	if hut<0:
		on.button(Rect2(p+Vector2(0,68),Vector2(326,36)),"Build a forester’s hut","choose/forester",false,"Plant saplings within six points","sapling")
		on.write("Only a forester plants new trees.",p.x+3,p.y+139,15,on.FAINT)
		return
	var title := "Replanting covers %d of %d plots."%[service.active,service.total]
	if not service.active:
		var b: Dictionary = sim.s.sites[hut]
		title = "The forester needs a road."
		if not b.ready:
			title = "Forester’s hut under construction."
		elif b.paused:
			title = "The forester is paused."
	on.button(Rect2(p+Vector2(0,68),Vector2(184,36)),"Visit forester","inspect/"+str(hut),false,"Inspect the hut serving this grove","sapling",15)
	on.button(Rect2(p+Vector2(191,68),Vector2(135,36)),"New hut","choose/forester",false,"Extend replanting with another forester","",15)
	on.write(title,p.x+3,p.y+139,15,on.MINT if service.active==service.total else on.GOLD)

static func status(sim, cell: int) -> String:
	var b: Dictionary = sim.s.sites[cell]
	if G.hub(sim.s,cell):
		var idle:int=sim.Residents.helpers(sim.s,cell)
		return "%d %s  ·  %d goods on the move" % [idle,"helper" if idle==1 else "helpers",sim.s.freight.size()]
	if sim.Blueprint.grading(b) or sim.Assignments.status(b)!="" :
		return sim.status(cell)
	if b.ready and (b.kind=="catapult" or b.kind in Book.RECIPES and sim.rack_full(cell)):
		return sim.status(cell)
	if b.kind=="inn" and b.ready and sim.s.feast_until>sim.s.tick and not b.closing:
		return sim.status(cell)
	if not b.paused and not b.closing and sim.connected(cell) and not sim.missing(cell,true).is_empty():
		if cell == sim.s.mission.get("post"):
			return "Packing for the journey"
		return sim.Emergency.HOLD if sim.Emergency.holds(sim,cell) else "Waiting for supplies"
	return sim.status(cell)

static func details(sim, cell: int) -> String:
	var b: Dictionary = sim.s.sites[cell]
	if b.has("captor"):return "Win a battle or sign a treaty to regain control."
	if b.closing:
		return sim.Fire.status(sim.s,cell) if sim.s.get("burns",{}).has(cell) else "Everybody is leaving."
	if not b.ready:
		var left := ceili(sim.work_seconds(b)-b.progress)
		if b.has("crew") and not sim.Blueprint.grading(b):
			return "%d / %d builders here   ·   %d s of work" % [sim.Assignments.count(b),sim.Blueprint.crew(b.kind),left]
		if sim.Blueprint.grading(b):
			return "Groundwork %d s   ·   Assembly %d s" % [ceili(sim.Blueprint.grade(b.kind)-b.progress),sim.Blueprint.assembly(b.kind)]
		return "%d builders   ·   %d s of work left" % [sim.Blueprint.crew(b.kind),left]
	if b.kind in Book.CIVIC:return "Civic landmark   ·   One per settlement"
	if b.kind=="barracks":
		return "Town guards   %d      ·      In reserve   %d" % [sim.s.guards.size(),Watch.standby(sim,cell).size()]
	if b.has("crew") and not sim.Assignments.ready(b):
		var present: int=sim.Assignments.count(b)
		var traveling: int=b.crew.size()-present
		return "%d / %d here   ·   %d on the way" % [present,b.crew.size(),traveling]
	if b.kind in Book.GARRISONS:
		return "Requested %d   ·   %d in reserve" % [b.beds,Watch.standby(sim,cell).size()]
	match b.kind:
		"pavilion":
			var f:Dictionary=sim.Fair.active(sim.s,cell)
			return sim.Fair.EVENTS[f.guest].name+"   ·   Iron" if f else "Fairs held here   ·   %d"%b.output
		"stall":
			return "%d goods traded"%[sim.Surplus.LOT*b.output]
		"factor":
			if b.order<0:
				return "Orders fulfilled here   ·   %d" % b.output
			var order: Dictionary = sim.paying(Book.COMMISSIONS[b.order])
			return "%s   ·   %s   ·   %s" % [order.name,Book.label(order.bring),"Repeat" if b.repeat else "Once"]
		"market": return sim.contract().name + "   ·   "+Book.label(sim.contract().bring)
		"inn": return "Order   ·   %s for %d s   ·   %d served" % [sim.menu(b).name,sim.menu(b).seconds,b.output]
		"wharf": return sim.order().name + "   ·   "+Book.label(sim.order().bring)
		"yard":return Quay.progress(sim,b)
		"harbour":return Quay.details(sim,cell)
		"hall": return "%d residents   ·   %d deliveries" % [sim.population(),sim.s.deliveries]
		"store":
			var goods:=0
			for n in b.stock.values():goods+=n
			return "%d residents   ·   %d goods in store" % [b.get("family",[]).size(),goods]
		"house","court","terrace":
			var family:Array=b.get("family",[])
			var idle: int=family.filter(func(id):return sim.s.people[id].phase=="idle").size()
			return "%d at home   ·   %d away   ·   Supper every 42 s"%[idle,family.size()-idle]
		"hunter":
			if b.has("hunt"):
				var animal: Dictionary = sim.s.wildlife[b.hunt.animal]
				return "%s   ·   %d cuts brought home" % [sim.Wildlife.NAMES[animal.kind],b.output]
			return "%d cuts brought home" % b.output
		"mine","copperpit","coalpit","goldpit","granitepit":
			var what:String={"coalpit":"coal","goldpit":"gold","granitepit":"granite"}.get(b.kind,"ore")
			return "%d %s left   ·   %d extracted here"%[sim.Geology.left(sim.s,cell),what,b.output]
		"quarry":
			var stone:=0
			for way in sim.gathering_routes(cell,"quarry"):
				stone+=sim.Granite.left(sim.s,way.back())
			return "%d cut   ·   %d blocks in reach"%[b.output,stone]
		"forester": return "%d saplings planted" % b.output
		"farm": return "%d sheaves   ·   %d fields within two points" % [b.output,sim.Fields.count(sim,cell)]
		"pier": return "%d fish caught" % b.output
		"catapult": return "Reach %d points   ·   %d stones thrown"%[sim.Catapult.REACH,b.output]
		"lookout": return "Reveals the coast and hills beyond your border."
		"light": return "Ships follow the light home at night."
	if b.has("making"):
		return "Making a "+Book.name_of("kit/"+b.making).to_lower()+" for the Hall"
	var r: Dictionary = Book.RECIPES[b.kind]
	if r.has("tool"):return "Automatic tool orders   ·   %d made"%b.output
	return Book.quantity(r.out,r.units) + " in %.1f s   ·   %d made" % [sim.work_seconds(b)/sim.rate(b.kind), b.output]

static func progress(sim, b: Dictionary) -> float:
	if b.closing:
		return -1.0
	if not b.ready:
		return b.progress / sim.work_seconds(b)
	if b.has("crew") and not sim.Assignments.ready(b):
		return float(sim.Assignments.count(b))/b.crew.size()
	if b.kind in Book.CIVIC:return -1.
	if b.kind in Book.GARRISONS:
		return Watch.lesson(sim.s,b) if b.has("promotion") else -1.0
	match b.kind:
		"pavilion":
			var f:Dictionary=sim.s.get("fair",{})
			if not f or not is_same(sim.s.sites[f.site],b):return -1.
			if f.stage=="open":return b.progress/sim.work_seconds(b)
			if f.stage=="supply":return -1.
			return (sim.s.tick-f.since)/float(sim.Fair.duration(f))
		"stall": return b.progress/sim.work_seconds(b) if b.sale.pair else -1.0
		"factor": return b.progress/sim.work_seconds(b) if b.order>=0 else -1.0
		"court","terrace": return float(sim.servings(b,sim.s.tick))/Book.HOMES[b.kind]
		"house": return maxf(0,float(b.served - sim.s.tick) / sim.SUPPER)
		"yard":
			if b.has("ships"):return sim.Ships.built(b)
		"inn":
			if sim.s.feast_until > sim.s.tick:
				return (sim.s.feast_until-sim.s.tick) / float(sim.served().seconds*sim.HZ)
		"hall","store","harbour": return float(sim.Residents.helpers(sim.s,sim.s.sites.find_key(b)))/sim.Residents.HELPER_CAP
		"catapult":
			return 1.-b.engine.left/float(sim.Catapult.RELOAD) if b.has("engine") and b.engine.phase=="wait" else -1.
		"lookout": return 1.0 if sim.Assignments.ready(b) else -1.
		"light": return 1.0
	return b.progress / sim.work_seconds(b)

# Assigned includes goods waiting for pickup or a handoff. A reserve going
# back to the Hall is already spoken for and cannot feed the next expedition.
static func materials(sim, cell: int) -> Array:
	var b: Dictionary = sim.s.sites[cell]
	var rows := []
	if b.closing:
		return rows
	var inputs: Dictionary = sim.needs(b)
	var any: bool = b.ready and inputs and Book.RECIPES.get(b.kind,{}).has("any")
	if any:
		inputs = Book.MINER_FOOD
	var waiting: bool = any and sim.missing(cell,true)
	if b.kind in Book.HOMES and b.ready:
		inputs = {}
		for food in Book.SUPPER:
			inputs[food] = 0
	for good in inputs:
		var have: int = sim.input_count(cell,good)
		var booked: int = sim.incoming(cell,good)
		var row := {"good":good,"need":inputs[good],"here":have,"due":booked,"short":maxi(0,inputs[good]-have-booked)}
		if any:
			row.any = true
			row.short = int(waiting)
		if b.kind in Book.HOMES and b.ready:
			row.fed=0
			row.left=0
			for i in Book.HOMES[b.kind]:
				if sim.dish(b,i)==good:
					var duration: int = sim.next_meal(b,i)-sim.s.tick
					var rest := ceili(duration/float(sim.HZ))
					row.left=min(row.left,rest) if row.fed else rest
					row.fed+=1
		rows.append(row)
	return rows

static func draw(on, cell: int) -> void:
	var sim = on.sim
	var b: Dictionary = sim.s.sites[cell]
	var x: float = on.size.x - 388
	var y := 226.0 if on.game.sim.rival else 100.0
	var box := Rect2(x,y,370,566)
	if b.get("ruined",false):
		on.window(box,"Ruined Hall")
		on.draw_texture_rect(preload("../art/ruins.png"),Rect2(x+16,y+72,109,77),false)
		on.lines("The ship has collected the stores." if b.has("cleared") else "Goods and relics await the winning scout.",x+131,y+91,218,15,on.FAINT,19)
	else:
		on.window(box,Book.NAMES[b.kind])
		Pen.miniature(on,b.kind,sim.s.culture,Rect2(x+16,y+67,109,95),.89)
		on.lines(Book.DESCRIPTIONS[b.kind],x+131,y+91,218,15,on.FAINT,19)
	if Roster.available(b):
		var team:=Workers.SHOP if b.ready else Workers.BUILD
		var jobs:=[]
		for i in Roster.slots(b.kind,team):
			jobs.append(Roster.job(b.kind,i,team))
		var present: int=sim.Assignments.count(b)
		var label:="Meet crew   %d / %d" % [present,jobs.size()]
		on.button(Rect2(x+131,y+134,210,28),label,"workforce",false,"  ·  ".join(jobs)+"   ·   J","person",14)
	elif b.kind=="hall":
		on.button(Rect2(x+131,y+134,102,28),"Census","census",false,"All residents   ·   N","person",14)
		on.button(Rect2(x+239,y+134,102,28),"Tools","equipment",false,"Order and inspect equipment","kit/hammer",14)
	elif b.has("family"):
		on.button(Rect2(x+131,y+134,210,28),"%d residents"%b.family.size(),"census/"+str(cell),false,"Meet this household","person",14)
	on.draw_line(Vector2(x+22,y+166),Vector2(x+348,y+166),on.LINE)
	var working: bool = b.ready and (not Roster.available(b) or sim.Assignments.ready(b)) and not b.paused and not b.closing and sim.connected(cell) and sim.missing(cell).is_empty()
	if b.ready and (b.kind=="stall" and not b.sale.pair or b.kind in Book.RECIPES and sim.rack_full(cell)):
		working=false
	var tone: Color = on.MINT if working else on.GOLD
	var title:="Ruins" if b.get("ruined",false) else status(sim,cell)
	if b.has("lacking"): title="Needs "+Roster.Trades.LABELS[b.lacking].to_lower()
	var size:=17
	if b.has("lacking") or (not b.closing and not sim.missing(cell).is_empty()):
		if b.has("lacking"):
			on.button(Rect2(x+228,y+171,120,29),"Tool chest","equipment/"+b.lacking,false,"View the missing tool","kit/hammer",14)
		else:
			on.button(Rect2(x+228,y+171,120,29),"Trace supplies","inquiry",false,"Follow the delay through suppliers   ·   K","",14)
		while size>13 and on.length_of(title,size,on.heavy)>200:
			size-=1
	on.write(title,x+23,y+192,size,tone,on.heavy)
	var filled := -1. if b.has("ruined") else progress(sim,b)
	if filled >= 0:
		on.progress_bar(Rect2(x+22,y+205,326,7),filled,tone)
	on.write(details(sim,cell),x+23,y+237,15,on.IVORY)
	var mark := Vector2(x+22,y+252)
	if G.hub(sim.s,cell):
		stores(on,mark,cell)
	else:
		local(on,cell,mark)
	controls(on,cell,Vector2(x+22,y+424))

static func stores(on, p: Vector2,cell:int) -> void:
	var shelf: String = on.game.shelf
	var tabs:=Book.SHELVES.keys()
	for i in tabs.size():
		var tab:String=tabs[i]
		var width:=82.5
		var rect:=Rect2(p+Vector2(roundf(width*(i%4)),0 if i<4 else 29),Vector2(width-4,26))
		on.button(rect,tab,"shelf/"+tab,not on.game.hall_relics and shelf==tab,"","",13)
	if G.hall(on.sim.s,cell):on.button(Rect2(p+Vector2(248,29),Vector2(78,26)),"Relics","hallrelics",on.game.hall_relics,"Treasures held in this Hall","",13)
	if on.game.hall_relics and G.hall(on.sim.s,cell):
		relics(on,p+Vector2(0,59),cell)
		return
	var list: Array = Book.SHELVES[shelf]
	for i in list.size():
		var good: String = list[i]
		var count: int = on.sim.amount(cell,good)
		var rect := Rect2(p+Vector2((i%3)*110,59+floori(i/3.0)*36),Vector2(106,33))
		var tooltip := "%d %s in store   ·   %d assigned" % [count,Book.GOODS[good].to_lower(),count-on.sim.available(cell,good)]
		var hot: bool = on.register(rect,"stock/"+good,tooltip)
		on.plate(rect,on.JADE if hot else on.OCEAN)
		Pen.icon(on,good,rect.position+Vector2(21,19),25)
		on.write(on.shelf_count(count),rect.position.x+43,rect.position.y+25,16,on.IVORY,on.heavy)
		Storage.marks(on,Storage.Houses.rule(on.sim.s,cell,good),rect.position+Vector2(96,17))

static func relics(on,p:Vector2,hall:int) -> void:
	var s:Dictionary=on.sim.s
	var found:=[]
	for cell in s.landmarks:
		var e:Dictionary=s.landmarks[cell]
		if s.sites[hall].has("cleared"):continue
		if (e.resolved>=0 and e.get("hall",G.HOME)==hall) or (hall==G.HOME and e.id in s.get("spoils",[])):found.append(cell)
	if not found:
		on.plate(Rect2(p,Vector2(326,104)),on.OCEAN)
		Pen.icon(on,"chest",p+Vector2(38,51),42)
		var text:="No treasures here yet. Send a carrier from Council to recover a chest."
		if s.mission.get("choice")=="search":text=on.sim.Expedition.progress(s)
		if s.sites[hall].has("ruined"):text="No treasures in these ruins."
		on.lines(text,p.x+76,p.y+31,236,14,on.IVORY,20)
		return
	for i in found.size():
		var cell:int=found[i]
		var id:int=s.landmarks[cell].id
		var title:String=on.sim.Landmarks.RELICS[id]
		var e:Dictionary=s.landmarks[cell]
		if hall==G.HOME and id in s.get("spoils",[]) and e.resolved>=0 and e.get("hall",G.HOME)==hall:title+=" ×2"
		var box:=Rect2(p+Vector2(i%2*165,floori(i/2.)*36),Vector2(161,33))
		var hot:bool=on.register(box,"block" if on.game.watching else "relic/"+str(cell),on.sim.Landmarks.description(id))
		on.plate(box,on.JADE if hot else on.OCEAN)
		Pen.relic(on,id,box.position+Vector2(18,16),32)
		on.write(title,box.position.x+37,box.position.y+22,13,on.IVORY,on.heavy,on.L,122)

static func training(on,b:Dictionary,p:Vector2,rows:Array) -> void:
	var arm:String=b.get("weapon","sword")
	var chosen:String=b.get("next_weapon",arm)
	var caption:String="Next class" if b.has("next_weapon") else "Recruit"
	on.write(caption,p.x+2,p.y+23,14,on.GOLD,on.heavy)
	for i in 2:
		var weapon:String=Book.WEAPONS.keys()[i]
		var rect:=Rect2(p+Vector2(83+123*i,0),Vector2(120,33))
		on.button(rect,Book.WEAPONS[weapon],"block" if on.game.watching else "weapon/"+weapon,chosen==weapon,"A class already under way will finish first.",weapon,13)
	for i in rows.size():
		var row:Dictionary=rows[i]
		var name:String=Book.GOODS[row.good]
		var label:="Here" if row.here else ("Due" if row.due else "Need")
		var slot:=Rect2(p+Vector2((i%4)*82,39+floori(i/4.)*41),Vector2(79,38))
		var hot:bool=on.register(slot,"stock/"+row.good,"%s   ·   %d here   ·   %d on the way   ·   Need 1"%[name,row.here,row.due])
		on.plate(slot,on.JADE if hot else on.OCEAN)
		Pen.icon(on,row.good,slot.position+Vector2(17,19),25)
		on.write(label,slot.position.x+33,slot.position.y+24,13,on.MINT if row.here else (on.GOLD if row.due else on.ORANGE),on.heavy)
	if rows.is_empty():on.lines("All guard places are filled. Build another home to resume training.",p.x+3,p.y+66,316,15,on.FAINT,21)
	on.write("Trained here   %d"%b.output,p.x+4,p.y+150,15,on.IVORY,on.heavy)
	if not on.game.watching:
		on.button(Rect2(p+Vector2(151,126),Vector2(175,36)),"Expand borders","palette/Watch",false,"Staff a barracks, guardhouse, watchtower or fortress near your border","shield",15)

static func local(on, cell: int, p: Vector2) -> void:
	var sim = on.sim
	var b: Dictionary = sim.s.sites[cell]
	var rows := materials(sim,cell)
	if b.ready and not b.closing and b.kind=="barracks":
		training(on,b,p,rows)
		return
	var meal: bool = b.kind in Book.HOMES and b.ready
	if rows:
		var headers := ["Supper" if meal else "Supply","Here","Due","Fed" if meal else "Need","Left" if meal else "Short"]
		for i in headers.size():
			heading(on,p,i,headers[i],on.FAINT,13)
		for i in rows.size():
			var row: Dictionary = rows[i]
			var good: String = row.good
			var compact: bool = b.kind in ["factor","armourer"] or (rows.size()==4 and Book.RECIPES.has(b.kind))
			var step := 26 if b.ready and compact else 35
			var rect := Rect2(p+Vector2(0,21+i*step),Vector2(326,step-3))
			var label := "Here · at this site     Due · assigned deliveries     Need · one batch     Short · still to find"
			if row.has("any"):
				label = "Any one of these foods will do. The miners eat what they have most of."
			if meal:
				label = "Any one food will do. Fed counts families eating this food. Left is time to their next meal."
			var hot: bool = on.register(rect,"stock/"+good,label)
			on.plate(rect,on.JADE if hot else on.OCEAN)
			var mid := rect.get_center().y
			var pos := Vector2(p.x,mid-10)
			Pen.icon(on,good,Vector2(p.x+15,mid),21)
			on.write(Book.GOODS[good],p.x+30,mid+5,14,on.IVORY,on.heavy)
			heading(on,pos,1,str(row.here),on.IVORY)
			heading(on,pos,2,str(row.due),on.GOLD if row.due else on.FAINT)
			if meal:
				heading(on,pos,3,str(row.fed) if row.fed else "–",on.MINT if row.fed else on.FAINT)
				heading(on,pos,4,"%d s"%row.left if row.left else "–",on.IVORY if row.fed else on.FAINT)
			else:
				heading(on,pos,3,"any" if row.has("any") else str(row.need),on.FAINT)
				heading(on,pos,4,str(row.short),on.ORANGE if row.short else on.MINT)
	if b.ready and not b.closing and Book.RECIPES.has(b.kind):
		var recipe:Dictionary=Book.RECIPES[b.kind]
		if recipe.has("tool"):
			var kit:String=b.get("making",recipe.tool)
			var name:="Working on  ·  "+Book.name_of("kit/"+kit) if b.has("making") else "Inspect tools and place orders"
			on.button(Rect2(p+Vector2(0,84),Vector2(326,35)),name,"equipment/"+kit,false,"Open Equipment","kit/"+kit,15)
			on.write("Shortages first, then the lowest stocks.",p.x,p.y+147,15,on.FAINT)
			return
		var out:String=recipe.out
		var point := p+Vector2(0,126) if rows else p+Vector2(0,16)
		var here: int = sim.amount(cell,out)
		var free: int = sim.available(cell,out)
		var summary := "%d here   ·   %d free" % [here,free]
		on.button(Rect2(point,Vector2(184,36)),summary,"stock/"+out,false,"View %s in stock and in transit" % Book.GOODS[out].to_lower(),out,15)
		on.button(Rect2(point+Vector2(191,0),Vector2(135,36)),"Production map","chain/"+out,false,"All inputs and uses","",14)
		if b.kind=="armourer":
			on.button(Rect2(p+Vector2(0,81),Vector2(184,36)),"%d here   ·   %d free"%[sim.amount(cell,"helm"),sim.available(cell,"helm")],"stock/helm",false,"Helmets for recruits","helm",15)
			on.button(Rect2(p+Vector2(191,81),Vector2(135,36)),"Helmet supply","chain/helm",false,"Show the helmet recipe","",14)
		elif b.kind in ["hunter","butcher"]:
			var count: int = sim.amount(cell,"hide")
			var hides := "%d here   ·   %d free" % [count,sim.available(cell,"hide")]
			on.button(Rect2(p+Vector2(0,59),Vector2(184,36)),hides,"stock/hide",false,"Hides here and in transit","hide",15)
			on.button(Rect2(p+Vector2(191,59),Vector2(135,36)),"Hide suppliers","chain/hide",false,"How hides reach your tanner","",14)
			var full: String=sim.rack_full(cell)
			if full and not on.game.watching:
				var where:=Selling.outlet(sim,full)
				on.button(Rect2(p+Vector2(0,114),Vector2(326,38)),where[0],where[1],true,"Trade spare "+Book.GOODS[full].to_lower()+" from the Hall","barter",15)
			else:
				var yields:="A hare yields one cut and a deer two. Each supplies a hide for the tannery."
				if b.kind=="butcher":yields="Each head of cattle gives a cut of meat and a hide for the tannery."
				on.lines(yields,p.x+3,p.y+121,320,15,on.FAINT,19)
		elif b.kind=="pier":
			var yard:int=sim.of_kind("yard")
			var assigned:bool=yard>=0 and sim.s.sites[yard].get("skiff_for")==cell
			var detail:="A shipyard can build a faster boat."
			if b.has("light_hull"):detail="Light rowing boat" if b.light_hull else "Light boat ready for the next trip"
			elif assigned:detail="The shipyard has your order"
			on.lines(detail,p.x+3,p.y+84,316,15,on.FAINT)
			if not b.has("light_hull") and not assigned and yard>=0 and not on.game.watching:
				on.button(Rect2(p+Vector2(0,115),Vector2(326,39)),"Order light rowing boat","rowboat",false,"2 logs and 4 planks · 20% more trips","board",15)
		elif b.kind=="lodge" and not on.game.watching:
			foresters(on,sim,cell,p)
		elif rows.is_empty():
			on.lines("Each finished good is carried straight to the flag outside. Work waits while there is no room at the flag.",p.x+3,p.y+84,307,15,on.FAINT)
	elif rows.is_empty():
		var tip := ""
		if b.kind in Book.GARRISONS:
			tip = "Give orders in Council. A coin raises one guard of each rank below %s."%Watch.highest(on.sim.s)
		if b.kind=="forester":
			tip = "Plants on free meadow up to six points away. Saplings grow in 42 s."
		if b.kind=="inn":
			tip = "Next order   ·   %s. Deliveries begin ten seconds before service ends." % Book.label(sim.menu(b).cargo)
		if b.kind in Book.CIVIC:
			tip="Its benefit reaches every connected workshop on this island. Keep the landmark open and linked to a Hall."
		if b.kind=="light":
			tip = "Find a beach beyond the old border for a shipyard. The Long Crossing opens when the charter is complete."
		if b.closing:
			tip = "Nothing inside can be saved."
		if tip:
			on.lines(tip,p.x+3,p.y+29,312,15,on.FAINT)
		if b.ready and b.kind in Book.GARRISONS and not b.closing and not on.game.watching:
			on.button(Rect2(p+Vector2(0,112),Vector2(326,40)),"Open Council","council",false,"","treaty")

	if b.kind=="yard" and b.ready and not b.closing and not on.game.watching:
		Quay.slip(on,cell,p+Vector2(0,72))
	if b.kind=="yard" and b.ready and not b.closing and not on.game.watching and not b.has("ships"):
		var ordering:bool=b.has("skiff_for")
		var hint:="Keep the materials and resume the ship" if ordering else "Nearest connected hut · 2 logs and 4 planks · 20% more trips"
		on.button(Rect2(p+Vector2(0,116),Vector2(326,39)),"Cancel rowing boat" if ordering else "Build light rowing boat","rowboat",ordering,hint,"board",15)
	if b.kind=="pavilion" and b.ready and not b.closing:
		Invitations.details(on,cell,p)
	if b.kind=="stall" and b.ready and not b.closing:
		Selling.details(on,b,p)
	if b.kind=="factor" and b.ready and not b.closing:
		if b.order<0:
			on.lines("Choose one of six orders for the trading house. These merchants are independent of ships and the market.",p.x+3,p.y+29,312,15,on.FAINT,20)
		if not on.game.watching:
			on.button(Rect2(p+Vector2(0,120),Vector2(326,38)),"Merchant orders","merchants",true,"Choose a one-time or repeating order","scales",15)
	if b.kind=="inn" and b.ready and not b.closing and not on.game.watching:
		for i in Book.SERVICE.size():
			var dish: Dictionary = Book.SERVICE[i]
			var label := "%s  +%d%%" % [dish.name,dish.boost]
			var hint := "%s for %d s  ·  Restarts preparation. Unused supplies return home." % [Book.label(dish.cargo),dish.seconds]
			on.button(Rect2(p+Vector2(167*i,119),Vector2(159,37)),label,"service/"+str(i),sim.menu(b)==dish,hint,"meal" if i else "ale",14)

static func heading(on, p: Vector2, col: int, text: String, tint: Color, pt := 15) -> void:
	if not col:
		on.write(text,p.x+8,p.y+15,pt,tint,on.heavy)
	else:
		on.centered(text,Rect2(p+Vector2(118+(col-1)*52,0),Vector2(52,20)),pt,tint)

static func controls(on, cell: int, p: Vector2) -> void:
	var game = on.game
	var sim = on.sim
	var b: Dictionary = sim.s.sites[cell]
	var row := Rect2(p,Vector2(326,36))
	if game.read_only() and not game.watching:
		on.button(Rect2(p+Vector2(0,21),Vector2(326,46)),"Battle of the Halls","siege",true)
	elif game.watching:
		on.button(Rect2(p+Vector2(0,21),Vector2(326,46)),"Visiting Gullhaven  ·  Return","visit",true)
	elif b.has("captor"):
		on.button(row,"Meet the occupier","landmark/"+str(b.captor),true,"Battle or negotiate for the post","shield")
		on.write("Seized   "+(Book.label(b.seized) if b.seized else "No goods"),p.x+4,p.y+65,14,on.GOLD,on.heavy,on.L,314)
	elif sim.Fair.locked(sim.s,cell):
		on.lines("Preparations are complete. Wait for the fair to finish before changing this site.",p.x+4,p.y+23,310,15,on.FAINT,21)
	elif b.kind=="hall":
		var stake:bool=cell==G.HOME and sim.rival and (not sim.winner() or sim.s.has("siege"))
		on.button(Rect2(p,Vector2(185 if stake else 326,36)),"Stock and trade","ledger",false,"","chart",15)
		if stake:on.button(Rect2(p+Vector2(191,0),Vector2(135,36)),"Ruins" if sim.s.has("siege") else "Challenge","siege",false,"","",15)
		on.button(Rect2(p+Vector2(0,43),Vector2(326,36)),"What comes and goes","stores",false,"Collect, send out or refuse goods and people","chest",15)
	elif not b.closing:
		if b.ready and b.kind in Book.GARRISONS:
			on.button(row,"Staffing and ranks","garrison",true,"Manage guards and practice","shield")
		elif b.ready and b.kind=="store":
			on.button(row,"What comes and goes","stores",true,"Collect, send out or refuse goods and people","chest",15)
		elif b.ready and b.kind in Book.CIVIC:
			on.button(row,"Restore landmark benefit" if b.paused else "Suspend landmark benefit","hold",b.paused)
		elif b.ready and b.kind=="forester":
			on.button(row,"Resume planting" if b.paused else "Pause planting","hold",b.paused)
		elif b.ready and b.kind=="harbour":
			Quay.controls(on,cell,p)
			on.button(Rect2(p+Vector2(0,86),Vector2(326,38)),"Return to previous view" if game.close_up else "Watch up close","watch",game.close_up,"Focus on this workplace and see through obstructions")
			return
		elif b.ready and b.kind=="light":
			var sailed: bool = sim.s.has("launch_tick")
			on.button(row,"Voyage record" if sailed else "Island charter","crossing" if sailed else "charter")
		else:
			if b.ready and b.kind=="stall":
				on.button(Rect2(p,Vector2(159,36)),"Sale terms" if b.sale.good else "Choose goods","selling",true,"Select the good to sell and how much to keep","barter",15)
			else:
				on.button(Rect2(p,Vector2(159,36)),"High priority","priority",b.priority,"Deliver here first")
			on.button(Rect2(p+Vector2(167,0),Vector2(159,36)),"Resume" if b.paused else "Pause work","hold",b.paused)
		row.position.y += 43
		on.button(row,"Cancel site" if sim.Blueprint.grading(b) else "Destroy","retire",false,"Remove this building")
	var view: String="Follow guests" if sim.Fair.active(sim.s,cell).get("stage") in ["arriving","leaving"] else "Watch up close"
	on.button(Rect2(p+Vector2(0,86),Vector2(326,38)),"Return to previous view" if game.close_up else view,"watch",game.close_up,"Focus on this workplace and see through obstructions")
