extends RefCounted

const Lens=preload("../view/lens.gd")
const Places=preload("../core/workplaces.gd")
const Batches=Places.Batches

const G = preload("../core/grid.gd")
const Approach = preload("../core/approach.gd")
const Archery = preload("../art/archery_atlas.gd")
const RangeWork = preload("../art/drilling_atlas.gd")
const Tracker = preload("../art/tracker_atlas.gd")
const Anchors = preload("../art/sockets.gd")
const Calendar = preload("../core/calendar.gd")
const Party = preload("../core/expedition.gd")
const Fray = preload("../view/fray.gd")
const Relief=preload("../core/relief.gd")
const Assembly = preload("../core/assembly.gd")
const Berths = preload("../core/berths.gd")
const Load = preload("../core/loading.gd")
const Ships = preload("../core/ships.gd")
const Wood = preload("../core/woodland.gd")
const CLIPS := {
	"bees":preload("work/bees.wav"),"honey":preload("work/honey.wav"),
	"bow":preload("work/bow.wav"),"straw":preload("work/straw.wav"),
	"page":preload("work/page.wav"),
	"pour":preload("work/pour.wav"),
	"whisk":preload("work/whisk.wav"),"slice":preload("work/slice.wav"),
	"toast":preload("work/toast.wav"),
	"mallet":preload("work/mallet.wav"),"strain":preload("work/strain.wav"),"sill":preload("work/sill.wav"),
	"winch":preload("work/winch.wav"),
	"belfry":preload("work/belfry.wav"),
	"breath":preload("work/breath.wav"),"crystal":preload("work/crystal.wav"),
	"sift":preload("work/sift.wav"),"stitch":preload("work/stitch.wav"),"quill":preload("work/quill.wav"),"stamp":preload("work/stamp.wav"),
	"chop":preload("work/chop.wav"),"drag":preload("work/drag.wav"),"fall":preload("work/fall.wav"),
	"planks":preload("work/planks.wav"),"saw":preload("work/saw.wav"),"scrape":preload("work/scrape.wav"),
	"hammer":preload("work/hammer.wav"),"granite":preload("work/granite.wav"),"anvil":preload("work/anvil.wav"),
	"brew":preload("work/brew.wav"),"water":preload("work/water.wav"),"cloth":preload("work/cloth.wav"),
	"mill":preload("work/mill.wav"),"fire":preload("work/fire.wav"),"hooves":preload("work/hooves.wav"),
	"fleece":preload("work/fleece.wav"),"cow":preload("work/cow.wav"),"coins":preload("work/coins.wav"),
	"flag":preload("work/flag.wav"),"sail":preload("work/sail.wav"),"shield":preload("work/shield.wav"),
	"clash":preload("work/clash.wav"),"swing":preload("work/swing.wav"),"wound":preload("work/wound.wav"),"topple":preload("work/topple.wav"),
	"dig":preload("work/dig.wav"),"wheel":preload("work/wheel.wav"),"ceramic":preload("work/ceramic.wav"),
	"rake":preload("work/rake.wav"),"pail":preload("work/pail.wav"),"curds":preload("work/curds.wav"),
	"pick":preload("work/pick.wav"),"press":preload("work/press.wav"),"sizzle":preload("work/sizzle.wav"),
	"leaves":preload("work/leaves.wav"),"flush":preload("work/flush.wav"),
	"pull":preload("work/pull.wav"),"applause":preload("work/applause.wav")
}
# The threshold is part of the production cycle. Optional repeats are in
# recipe seconds, before the community bonus or game speed is applied.
const SOUNDS := {
	"shieldmaker":preload("../art/bucklers_atlas.gd").CUES,
	"swordsmith":preload("../art/blades_atlas.gd").CUES,
	"armourer":preload("../art/ringmail_atlas.gd").CUES,
	"cordwainer":preload("../art/lasts_atlas.gd").CUES,
	"bowyer":preload("../art/staves_atlas.gd").CUES,
	"toolwright":preload("../art/handles_atlas.gd").CUES,
	"stall":[["quill",.08],["stitch",.281],["page",.517],["wheel",.744]],
	"factor":[["coins",0.0366,0.5131,.16],["coins",0.3927,0.5131,.52],["quill",0.7330,1.0262,.85],["stamp",0.8770],["page",0.9476]],
	"quartermaster":[["ceramic",0.1486],["cloth",0.2748],["ceramic",0.4009],["cloth",0.4820],["stitch",0.5495,1.6396,.76]],
	"joiner":preload("../art/chairs_atlas.gd").CUES,
	"saddler":preload("../art/saddles_atlas.gd").CUES,
	"sandpit":[["dig",.058,2.358,.74],["sift",.126,1.179,.8]],
	"olive":[["water",.09],["leaves",.374,.9076,.85],["pick",.412,1.8151,.87]],
	"oil":[["ceramic",.056],["press",.385,.7778,.79],["water",.8]],
	"glassworks":preload("../art/molten_atlas.gd").CUES,
	"fitter":preload("../art/fittings_atlas.gd").CUES,
	"butcher":preload("../art/butchery_atlas.gd").CUES,
	"saw":preload("../art/sawing_atlas.gd").CUES,
	"brew":[["water",.126],["brew",.273,1.353,.7],["flag",.93]],
	"tanner":[["water",.068],["water",.131],["scrape",.4505,0.3468,.815],["cloth",.946]],
	"well":[["water",.782]],
	"oven":[["fire",.319],["scrape",.394],["scrape",.528],["scrape",.701],["scrape",.85]],
	"mine":preload("../art/ironmine_atlas.gd").CUES,
	"coalpit":preload("../art/coalmine_atlas.gd").CUES,
	"goldpit":preload("../art/goldmine_atlas.gd").CUES,
	"granitepit":preload("../art/granitemine_atlas.gd").CUES,
	"kiln":preload("../art/charcoal_atlas.gd").CUES,
	"foundry":preload("../art/ironbars_atlas.gd").CUES,
	"smith":preload("../art/toolkits_atlas.gd").CUES,
	"mint":preload("../art/minting_atlas.gd").CUES,
	"pan":preload("../art/washing_atlas.gd").CUES,
	"ranch":[["water",.082],["sift",.219],["cow",.372],["cloth",.875]],
	"stable":[["water",.083],["sift",.2],["cloth",.592],["coins",.708],["hooves",.822,1.65,.969]],
	"fold":preload("../art/shearing_atlas.gd").CUES,
	"loom":[["cloth",.1008,1.1765,.72],["cloth",.1176,1.1765,.74],["cloth",.887]],
	"mill":[["mill",.13,1.35,.85]],
	"market":[["cloth",.075],["quill",.2],["quill",.386],["stamp",.556],["cloth",.592],["page",.851],["cloth",.887]],
	"apiary":[["bees",.061],["cloth",.258],["honey",.515],["honey",.673],["ceramic",.874]],
	"pantry":[["fire",0.0433],["sizzle",0.1772],["water",0.4331],["sizzle",0.5079],["slice",0.6457],["slice",0.7008],["cloth",0.8465]],
	"inn":[["brew",.139],["ceramic",.297],["brew",.348],["honey",.525],["toast",.677]],
	"barracks":RangeWork.CUES,
	"claypit":preload("../art/delving_atlas.gd").CUES,
	"potter":preload("../art/throwing_atlas.gd").CUES,
	"saltern":preload("../art/salting_atlas.gd").CUES,
	"dairy":preload("../art/milking_atlas.gd").CUES,
	"cheese":preload("../art/curdling_atlas.gd").CUES,
	"orchard":preload("../art/picking_atlas.gd").CUES,
	"press":preload("../art/juicing_atlas.gd").CUES,
	"kitchen":preload("../art/cooking_atlas.gd").CUES
}
# Where it sounds in the yards that stand elsewhere at every house
# (Places.PLOTS), measured from the pivot of the drawing.
const SPOTS := {
	"saw":{"saw":Vector2(4,-24),"planks":Vector2(0,-24)},
	"claypit":{"dig":Vector2(-22,-16),"mallet":Vector2(43,-6),"planks":Vector2(36,-3)},
	"potter":{"mallet":Vector2(-24,-22),"wheel":Vector2(-24,-3),"ceramic":Vector2(46,-13)},
	"saltern":{"rake":Vector2(-26,-2),"sift":Vector2(38,-13)},
	"dairy":{"cow":Vector2(-24,-45),"pail":Vector2(-46,-3),"pour":Vector2(46,-30)},
	"cheese":{"curds":Vector2(-33,-14),"water":Vector2(-30,-16),"press":Vector2(29,-24),"sift":Vector2(29,-24)},
	"orchard":{"pick":Vector2(-14,-50),"fall":Vector2(38,-8)},
	"press":{"fall":Vector2(-21,-19),"press":Vector2(-21,-38),"pour":Vector2(21,0)},
	"kitchen":{"slice":Vector2(27,-17),"water":Vector2(-26,-24),"brew":Vector2(-26,-24),"pour":Vector2(-45,4)}
}
const DELAY := {"flag":1.1,"anvil":.9,"cow":18.0,"fleece":14.0,"hooves":1.12,"coins":1.12}
const TRIM := {
	"bees":-14.0,"honey":-7.5,
	"page":-10.0,"pour":-9.0,"whisk":-12.0,"slice":-6.0,"toast":-12.0,
	"mallet":-4.0,"hammer":-3.5,"strain":-7.5,"sill":-2.0,"winch":-6.0,"belfry":-7.5,"breath":-13.0,"crystal":-7.5,"sift":-11.0,"stitch":-7.0,"quill":-13.0,"stamp":-1.0,
	"leaves":-9.0,"flush":-6.0,"flag":-2.0,"fleece":-6.0,"cow":-6.0,"saw":-5.0,"brew":1.0,"anvil":-3.0,"sail":-2.0,"shield":-1.0,"clash":-5.0,"swing":-9.0,"wound":-3.0,"topple":-3.0,"bow":-3.0,"straw":-2.0,
	"ceramic":-5.0,"press":-4.0,"wheel":-2.0,"rake":-3.0,"sizzle":-2.0,"pull":-4.0,"applause":-3.0}
var tick := -1
var source
var history := {}
var last := {}
var clock := 0.0
var rest := 0.0
var rounds := 0
var players := []

func setup(parent: Node) -> void:
	for i in 5:
		var player := AudioStreamPlayer2D.new()
		player.max_distance = 970
		player.attenuation = 0.8
		player.panning_strength = 0.86
		parent.add_child(player)
		players.append(player)

func stop() -> void:
	for player in players:
		player.stop()

static func crossed(before: float, after: float, mark: float, every := 0.0) -> bool:
	if after<mark or after<=before:
		return false
	if before<mark:
		return true
	return every>0 and floori((before-mark)/every)<floori((after-mark)/every)

static func timber(b: Dictionary, old: float) -> String:
	var marks := Wood.times(b.harvest)
	if crossed(old,b.progress,marks[Wood.Phase.CUT]):
		return "fall"
	if crossed(old,b.progress,marks[Wood.Phase.TRIM]):
		return "drag"
	for stage in [Wood.Phase.CUT,Wood.Phase.TRIM]:
		var swing:=Wood.swing(stage)
		if b.progress<marks[stage] and crossed(old,b.progress,marks[stage-1]+swing*Wood.IMPACT,swing):
			return "chop"
	return ""

static func builders(kind: String, old: float, progress: float, price := {}) -> String:
	var grade := Assembly.Plans.grade(kind)
	if progress<=grade:
		for strike in Relief.strikes():
			if crossed(old,progress,strike):return "rake"
		return ""
	if Assembly.Plans.crew(kind)>=4:
		var lift := Assembly.window(kind)
		var stage := Assembly.Plans.built(kind,progress)
		if stage>=lift.x and Assembly.Plans.built(kind,old)<lift.y:
			var count := Assembly.batches(kind,price).size()
			var prev := Assembly.course(Assembly.Plans.built(kind,old),count,lift)
			var now := Assembly.course(stage,count,lift)
			if crossed(prev,now,Assembly.RISE,1.0):
				return "winch"
	var time := progress-grade
	var before := old-grade
	for i in Assembly.sections(kind):
		var span := Assembly.framing(kind,i)
		if time<span.x or before>=span.y:
			continue
		var step := (span.y-span.x)/Assembly.PICKS
		if crossed(before,time,span.x+Assembly.LOWER_SILL*step):
			return "sill"
		return "strain" if crossed(before,time,span.x+Assembly.SWING*step) else ""
	for hand in 2:
		for contact in Assembly.BEATS[hand]:
			if crossed(before,time,contact,Assembly.BAR):
				return "mallet" if hand else "hammer"
	return ""

# A recorded visit to the pier can straddle a hammer stroke and the
# landing of a whole load. Give the landing priority. The stage clock
# repeats for each run of the same trolley.
static func waterfront(town,b:Dictionary,old:float) -> String:
	var stage:int=maxi(0,Ships.on_slip(town,b,b.progress)[0]) if b.kind=="yard" else 0
	var building:bool=b.kind=="yard" and stage<2
	var lots:int=2 if building else town.needs(b).size()
	var lap:float=town.work_seconds(b)/Load.trips(b,stage)
	for slot in lots:
		if crossed(old,b.progress,Load.mark(slot,lots,Load.LAND)*lap,lap):
			if not building:return "flag"
			return "planks" if stage==0 or b.progress<lap else "cloth"
		if crossed(old,b.progress,Load.mark(slot,lots,Load.LIFT)*lap,lap):
			return "winch"
	if building:
		if stage==0:
			if crossed(old,b.progress,Load.STRIKE,1.):return "hammer"
			if crossed(old,b.progress,Load.SAW*.125,Load.SAW):return "saw"
		else:
			if crossed(old,b.progress,2.6,4.4) and b.progress<12.:return "strain"
			if crossed(old,b.progress,12.1,4.):return "cloth"
	return ""

# The tick that finishes a batch sets the clock back to nought. The last
# stroke of the hammer still belongs to the end of the batch.
static func worked_to(town,b:Dictionary,old:float) -> float:
	if b.progress==0. and old>0. and b.ready and b.has("errand") and b.errand.good and not b.errand.step and Batches.DONE.has(b.kind):
		return town.work_seconds(b)
	return b.progress

static func work(town, cell: int, old: float) -> String:
	var b: Dictionary = town.s.sites[cell]
	var reached:=worked_to(town,b,old)
	if b.paused or reached<=old or not town.connected(cell):
		return ""
	if not b.ready:
		return builders(b.kind,old,b.progress,b.get("price",{}))
	if b.has("harvest"):
		return timber(b,old)
	if b.has("hunt"):
		var times: Array = town.Hunter.times(b.hunt)
		if crossed(old,b.progress,times[0]+.37):
			return "leaves"
		if crossed(old,b.progress,times[1]+town.Hunter.RELEASE):
			return "bow"
		if crossed(old,b.progress,times[2]+.82):
			return "cloth"
	if b.has("tending"):
		var stages: Array = town.Forester.times(b.tending)
		# 26 GF digging, 20 planting, 20 watering (JobConsts.cpp:22).
		if crossed(old,b.progress,stages[0]+.06) or crossed(old,b.progress,stages[0]+.28):
			return "dig"
		if crossed(old,b.progress,stages[1]+.12):
			return "rake"
		if crossed(old,b.progress,stages[2]+.12):
			return "water"
	if b.has("farming"):
		var field: Array = town.Fields.times(b.farming)
		if crossed(old,b.progress,field[0]+.25):
			return "rake" if b.farming.sow else "cloth"
		return ""
	if b.has("fishing"):
		var cast: Array = town.Fishery.times(b.fishing)
		if crossed(old,b.progress,cast[0]+.3) or b.fishing.caught and crossed(old,b.progress,cast[1]-.25):
			return "water"
		return ""
	if b.has("cutting"):
		var shift:Array=town.Granite.times(b.cutting)
		var stroke:float=town.Granite.WORK/town.Granite.STROKES
		if b.progress<shift[1]+.1 and crossed(old,b.progress,shift[0]+stroke*town.Granite.IMPACT,stroke):return "granite"
		return ""
	if b.kind in ["farm","pier","quarry"]:return ""
	if b.kind in Berths.JOBS:return waterfront(town,b,old)
	if not SOUNDS.has(b.kind):
		return ""
	# The cues belong to points of the drawing, in seconds of the recipe. A
	# stretch that is played again is heard again.
	var span: float = town.work_seconds(b)
	var full:float=Batches.Book.RECIPES[b.kind].seconds if Batches.DONE.has(b.kind) else span
	var events:Array=Archery.CUES if b.kind=="barracks" and b.get("weapon")=="longbow" else SOUNDS[b.kind]
	for part in Batches.shown(b.kind,old/span,reached/span,Batches.long(b)):
		for cue in events:
			var repeat: float = cue[2] if cue.size()>2 else 0.0
			if cue.size()>3 and part.y>cue[3]:
				continue
			if crossed(part.x*full,part.y*full,cue[1]*full,repeat):
				if b.kind=="inn" and cue[0]=="honey" and b.get("banquet",false):return "whisk"
				return cue[0]
	return ""

# Every blow that lands on a shield or a body.
func clashes(town, events: Array) -> void:
	for f in Fray.fights(town):
		if f.fight.has("shot"):
			var flown:int=town.s.tick-f.fight.shot[1]
			if crossed(flown-clampi(town.s.tick-tick,1,12),flown,1):events.append(["bow",Fray.door(f),f.post,3])
		for d in f.fight.duels:
			var age:int=town.s.tick-d.since
			var before:=age-clampi(town.s.tick-tick,1,12)
			for beat in Fray.Duel.contacts(Fray.Skirmish.plan(f.sides[0],f.sides[1],d)):
				if crossed(before,age,beat[0]):events.append([beat[1],Fray.place(f.flag,d.at),f.post,3])

# Derive effects from the simulation clock so fast play can step past an
# exact event tick. Ordinary road traffic and expeditions share limits.
func visit(s: Dictionary, events: Array) -> void:
	var m: Dictionary = s.mission
	var count: int = m.get("rounds",[]).size()
	if count>rounds and m.choice=="games":
		events.append(["applause",Lens.pos(m.cell),m.cell,3])
	rounds = count
	if m.is_empty() or m.stage=="packing":
		return
	var before: int = m.elapsed-clampi(s.tick-tick,1,12)
	if m.stage=="meet":
		if m.choice=="games" and crossed(before,m.elapsed,8,Party.ROUND_TICKS):
			events.append(["pull",Lens.pos(m.cell),m.cell,3])
		if m.choice=="caravan" and crossed(before,m.elapsed,30):
			events.append(["page",Lens.pos(m.cell),m.cell,3])
	elif m.choice=="caravan" and crossed(before,m.elapsed,4,13):
		var along:=Party.distance(m,0.)
		var i := mini(m.route.size()-2,floori(along))
		var pos := Lens.pos(m.route[i]).lerp(Lens.pos(m.route[i+1]),along-i)
		events.append(["hooves",pos,m.cell,2])

static func source_point(town, cell: int, id: String) -> Vector2:
	var b:Dictionary=town.s.sites[cell]
	if b.ready and b.kind in Berths.JOBS:
		var pier:Dictionary=Berths.survey(town.s,Lens.turn).docks[cell]
		var along:float=pier.axis.x
		match id:
			"winch":return pier.places[-1]+Vector2(12*along,-16)
			"hammer":return pier.places[0]+Vector2(-16*along,-14)
			"saw":return pier.places[1]+Vector2(11*along,-14)
			"sail":return pier.berth-Vector2(0,72)
			"strain":return pier.berth-Vector2(0,46)
			_:return pier.berth-Vector2(0,20)
	if b.has("harvest"):return Lens.pos(b.harvest.tree)
	if b.has("hunt") and id=="bow":
		return town.Hunter.stand(town.s,b.hunt)+Tracker.HAND*Vector2(town.Hunter.direction(b.hunt),1)
	if b.has("hunt"):return Lens.pos(b.hunt.trail.back())
	if b.has("tending"):return Lens.pos(b.tending.tree)
	if b.kind=="quarry" and id=="granite":
		var path:Array=town.Granite.path(town,cell)
		if path:return Lens.pos(path[-1])
	if b.ready and SPOTS.get(b.kind,{}).has(id):
		var n:=Places.walls(town.s,cell)
		return Lens.pos(cell)+(Places.pivot(b.kind,n,Lens.side(b.facing))+SPOTS[b.kind][id]*Places.Way.FOLK_SIZE)*Places.axis(b.kind,n,Lens.side(b.facing))
	if b.ready and b.kind in Anchors.BENCHES:
		var bench:Dictionary=Anchors.BENCHES[b.kind]
		var u:=Batches.sheet(b.kind,b.progress/town.work_seconds(b),Batches.long(b))
		var side:=Vector2(1 if absi(Lens.side(b.facing))==1 else -1,1)
		var tool:Vector2=bench.get("coins" if id=="page" and b.kind in ["stall","market","factor"] else id,Vector2.ZERO)
		if b.kind=="apiary" and id=="honey" and u>.65:
			tool=bench.ceramic
		if b.kind=="butcher" and id in ["slice","chop"] and u>.14:tool.x+=12
		return Lens.pos(cell)+(Places.pivot(b.kind,Places.walls(town.s,cell),Lens.side(b.facing))+tool)*side
	if b.ready and (b.kind in ["well","oven","barracks"]):
		var side:=Vector2(1 if absi(Lens.side(b.facing))==1 else -1,1)
		var pin:Vector2
		match b.kind:
			"barracks":
				var spots:={"straw":RangeWork.BUTT,"bow":RangeWork.RELEASE}
				pin=Places.pivot("barracks",Places.walls(town.s,cell),Lens.side(b.facing))+spots.get(id,RangeWork.IMPACT)*Places.Way.FOLK_SIZE
			"well":pin=Anchors.TROUGHS[Places.walls(town.s,cell)]
			_:pin=Anchors.OVENS[Places.walls(town.s,cell)]
		return Lens.pos(cell)+pin*side
	return Lens.pos(cell)

func nearby(town, focus: int, center: Vector2, zoom: float, size: Vector2) -> Dictionary:
	var s: Dictionary = town.s
	var events := []
	var chosen := {}
	var best := -INF
	var current := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		var old: float = history.get(cell,b.progress)
		current[cell] = b.progress
		if worked_to(town,b,old) <= old:
			continue
		var id := work(town,cell,old)
		if id:
			events.append([id,source_point(town,cell,id),cell,2 if id=="fall" else 0])
	history = current
	for cell in s.get("burns",{}):
		var fire:Dictionary=s.burns[cell]
		if town.Fire.age(fire,s.tick)<town.Fire.FLAMES and (s.tick-fire.start)%9==0:
			events.append(["fire",Lens.pos(cell),cell,1])
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind!="bath" or not town.air or not town.Climate.lit(s,b):continue
		# The furnace crackles; in the heat a bucket goes into the pool.
		var id:=""
		if town.air==town.Climate.Air.COLD:id="fire" if (s.tick+cell)%13==0 else ""
		elif s.tick-b.lit+town.Climate.BURN==10:id="water"
		if id:events.append([id,Lens.pos(cell)+Places.furnace(s,cell,Lens.turn),cell,0])
	for cell in s.sites:
		var e:Dictionary=s.sites[cell].get("errand",{})
		if e.has("order") and e.lay==1:events.append(["flag",Lens.pos(town.front(cell)),cell,-1])
	for p in s.carriers:
		if p.has("receipt") and p.receipt.tick>tick and p.receipt.tick<=s.tick and p.job<0:
			events.append(["flag",Lens.point(town.Relay.FlagStore.track(p),p.position),-2,-2])
		elif p.mule and p.velocity and (s.tick+p.badge)%11==0:
			events.append(["hooves",Lens.point(town.Relay.FlagStore.track(p),p.position),-2,0])
	for kind in ["wharf","yard"]:
		var at: int = s.get("last_sailing" if kind=="wharf" else "launch_tick",-1)
		if at>tick and at<=s.tick and town.of_kind(kind)>=0:
			var berth:int=town.of_kind(kind)
			events.append(["sail",source_point(town,berth,"sail"),berth,2])
	if tick>=0 and not s.sites[G.HOME].has("ruined") and crossed(tick,s.tick,Calendar.FIRST_BELL,Calendar.BELL_PERIOD):
		events.append(["belfry",Lens.pos(G.HOME)+Approach.seat(s.culture,"hall",Lens.side(s.sites[G.HOME].facing))+Anchors.BELLS[s.culture],G.HOME,2])
	visit(s,events)
	clashes(town,events)
	for item in events:
		if not town.sees(Lens.pick(item[1])):continue
		var id: String = item[0]
		var pos: Vector2 = (item[1]-center)*zoom+size/2
		if not Rect2(Vector2.ZERO,size).grow(30).has_point(pos):
			continue
		var featured: bool = focus>=0 and item[2]==focus
		if clock<rest and not featured and item[3]<2:
			continue
		if clock<last.get(id,-INF)+DELAY.get(id,.38):
			continue
		var weight: float = item[3] - pos.distance_to(size/2)/170.0 + (5.0 if featured else 0.0)
		if weight>best:
			chosen = {"clip":id,"pos":pos,"featured":featured,"cell":item[2]}
			best = weight
	return chosen

func update(town, focus: int, center: Vector2, zoom: float, size: Vector2, mixer, delta: float) -> void:
	clock += delta
	if source!=town or town.s.tick<tick or town.s.tick>tick+12:
		source = town
		tick = town.s.tick-1
		history.clear()
		rounds = town.s.mission.get("rounds",[]).size()
		last.clear()
		stop()
	if tick==town.s.tick:
		return
	var choice := nearby(town,focus,center,zoom,size)
	tick = town.s.tick
	if choice.is_empty():
		return
	var id: String = choice.clip
	last[id] = clock
	rest = clock + (.22 if choice.featured else .46)
	if not mixer.effects:
		return
	for p in players:
		if not p.playing:
			p.position = choice.pos
			p.stream = CLIPS[id]
			var db: float = (-13 if choice.featured else -21) + TRIM.get(id,0.0)
			p.volume_db = db + mixer.gain("effects") + clampf((zoom-1.6)*3.0,-6,2)
			p.pitch_scale = 1.0 + 0.043*sin(tick*0.473+choice.cell)
			p.play()
			break
