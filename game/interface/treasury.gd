extends RefCounted

const Atlas = preload("../core/landmarks.gd")
const Calendar = preload("../core/calendar.gd")
const People = preload("../core/communities.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")
const SHELF = preload("../art/cabinet.png")
const SIZE := Vector2(192,154)
const STORIES := [
	"A fern lies inside the amber. Each carrier touches the clasp before the first run.",
	"The last two lines were left blank. Your steward has put them to good use.",
	"When this bell rings, buyers along the shore know a laden ship has come in.",
	"Vela’s founders marked their finest work with this little sun.",
	"Each dyer in Banta added a thread to the sash before it left the village.",
	"Skeld’s boatwrights carve the same whale into the beams above their doors.",
	"The school at Linhai sends each new master a leaf like this one."
]
const HEADINGS := ["Swift deliveries","Room for two","More goods"]
const ACTIONS := {"search":"Found","offer":"Agreement","battle":"Victory"}

static func draw(on) -> void:
	var sim = on.sim
	var s: Dictionary = sim.s
	var box := Rect2(on.size/2-Vector2(527,357),Vector2(1054,714))
	var x := box.position.x
	var y := box.position.y
	var chosen: int = on.game.council.cell
	on.window(box,"Island treasury")
	on.write("%d of %d relics home" % [sim.relics.size(),s.landmarks.size()],x+309,y+41,18,on.GOLD,on.heavy)
	on.button(Rect2(x+772,y+14,206,38),"Back to council","landmark/%d"%chosen,false,"Open this discovery", "treaty")
	var index := [0,0]
	for cell in s.landmarks:
		var e: Dictionary = s.landmarks[cell]
		var row := 0 if e.id < Atlas.CULTURE else 1
		var point := box.position+Vector2(24+index[row]*201,84+row*230)
		showpiece(on,point,cell,e,cell==chosen)
		index[row] += 1
	var panel := Rect2(x+637,y+84,392,450)
	on.plate(panel,on.LINE)
	on.plate(panel.grow(-1),on.OCEAN)
	details(on,panel.position,chosen,s.landmarks[chosen])
	var signed := s.has("united_tick")
	on.plate(Rect2(x+25,y+554,1004,135),on.INK)
	Pen.relic(on,Pen.SEAL,box.position+Vector2(94,619),100,Color.WHITE if signed else Color("678280"))
	on.write("Seal of the four shores",x+170,y+600,24,on.GOLD if signed else on.IVORY,on.display)
	var label := "Bring three neighbouring villages together by agreement or battle."
	if signed:
		label = "All four shores united on day %d."%day(s.united_tick)
	on.write(label,x+170,y+635,17,on.MINT if signed else on.FAINT)
	on.progress_bar(Rect2(x+170,y+653,574,9),Atlas.joined(s)/3.0)
	on.button(Rect2(x+781,y+598,220,48),"Inspect stores","ledger",false,"Open the island ledger","book")

static func day(tick: int) -> int:
	return Calendar.day(tick)

static func showpiece(on, p: Vector2, cell: int, e: Dictionary, selected: bool) -> void:
	var box := Rect2(p,Vector2(194,220))
	var captured:bool=e.id in on.sim.s.get("spoils",[])
	var bank := 2 if e.resolved>=0 or captured else (1 if e.found>=0 else 0)
	var hot: bool = on.register(box,"exhibit/%d"%cell)
	on.plate(box,on.GOLD if selected else (on.BRASS if hot else on.LINE))
	on.plate(box.grow(-2 if selected else -1),on.JADE if selected else on.OCEAN)
	on.draw_texture_rect_region(SHELF,Rect2(p+Vector2(1,1),SIZE),Rect2(Vector2(bank*192,0),SIZE))
	var art := p+Vector2(97,75)
	var title: String = Atlas.RELICS[e.id]
	var label := "Discovered"
	if bank==0:
		title = "Buried cache" if e.id < Atlas.CULTURE else "Distant lights"
		on.centered("?",Rect2(art-Vector2(41,57),Vector2(82,110)),74,on.LINE,on.display)
		label = Atlas.direction(cell)
	elif bank==1:
		Pen.relic(on,e.id,art,100,Color("98a5ac"))
		var mission: Dictionary = on.sim.s.mission
		if cell==mission.get("cell"):
			label = "On the way" if mission.stage in ["back","delivery"] and mission.result!="defeat" else "Party away"
	else:
		Pen.relic(on,e.id,art,100)
		label = ("Recovered ×2" if e.resolved>=0 else "From Gullhaven") if captured else "%s  ·  Day %d" % [ACTIONS[e.choice],day(e.resolved)]
	on.centered(title,Rect2(p+Vector2(4,156),Vector2(186,27)),17,on.GOLD if selected else on.IVORY,on.display)
	on.centered(label,Rect2(p+Vector2(4,184),Vector2(186,25)),15,on.MINT if bank==2 else on.FAINT)

static func details(on,p: Vector2, cell: int, e: Dictionary) -> void:
	var sim = on.sim
	var x := p.x+23
	var y := p.y
	var open: bool = e.found >= 0 or e.id in sim.s.get("spoils",[])
	var active: bool = sim.relics.has(e.id)
	var is_village: bool = e.id>=Atlas.CULTURE
	var party_here: bool = cell==sim.s.mission.get("cell")
	var origin: int = e.id-Atlas.CULTURE
	if not open:
		on.write("A rumour from the "+Atlas.direction(cell).to_lower(),x,y+45,20,on.GOLD,on.display)
		var hint := "A traveller saw lamplight past the edge of your lands." if is_village else "A traveller spoke of a treasure hidden in the hills."
		on.lines(hint,x,y+85,340,17,on.IVORY,24)
		Pen.miniature(on,"post",sim.s.culture,Rect2(x,y+128,345,126),1.25)
		on.lines("Staff a garrison close by to reveal this place. The council can suggest a plot to get you there.",x,y+293,340,17,on.FAINT,24)
	else:
		var site: String = "Gullhaven" if e.resolved<0 and active else Atlas.NAMES[e.id]
		var heading: String = Atlas.RELICS[e.id]
		on.write(heading,x,y+43,23,on.GOLD,on.display)
		var status := "Active" if active else ("Party away" if party_here else "Unclaimed")
		if is_village and active and sim.s.feast_until>sim.s.tick:
			status += "  ·  %s +%d%%" % [sim.served().name,sim.served().boost]
		on.write(site+"  ·  "+status,x,y+72,16,on.MINT if active else on.FAINT,on.heavy)
		on.lines(STORIES[e.id],x,y+111,344,16,on.IVORY,22)
		on.draw_line(p+Vector2(23,182),p+Vector2(369,182),on.LINE)
		if is_village:
			var title: String = People.NAMES[origin]+("   ·   +25% work rate" if active else "   ·   +25% when claimed")
			on.write(title,x,y+215,17,on.GOLD,on.heavy)
			for i in 3:
				var kind: String = People.SPECIALTIES[origin][i]
				var spot: int = sim.of_kind(kind)
				var label: String = Book.NAMES[kind]
				if spot>=0 and active:
					label += "   ·   %d%%" % roundi(sim.rate(kind)*100)
				elif spot<0:
					label = "+   "+label
				var command := "choose/"+kind if spot<0 else "inspect/%d"%spot
				on.button(Rect2(x,y+230+i*48,345,44),label,command,false,"Inspect current pace or plan a workshop")
				Pen.miniature(on,kind,sim.s.culture,Rect2(x+6,y+233+i*48,54,38))
		else:
			on.write(HEADINGS[e.id],x,y+220,20,on.GOLD,on.display)
			on.lines(Atlas.description(e.id),x,y+252,340,17,on.IVORY,23)
			var fact := "%d active road sections" % sim.s.carriers.size()
			if e.id==Atlas.FREIGHT:
				fact = "%d of %d consignments in use" % [sim.s.freight.size(),sim.manifest_limit()]
			elif e.id==Atlas.TRADE:
				fact = "Next ship   ·   "+Book.label(sim.order().bring)
			if not active:
				fact = "Takes effect on arrival at the Hall"
			on.centered(fact,Rect2(x,y+310,346,48),16,on.MINT if active else on.FAINT)
	var link := "Visit council" if active else ("Plan a visit" if open else "Follow the rumour")
	if party_here:
		link = "Check on the party"
	on.button(Rect2(x,y+382,345,46),link,"landmark/%d"%cell,true)
