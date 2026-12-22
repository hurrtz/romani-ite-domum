extends RefCounted

const Lens=preload("../view/lens.gd")
const Places=preload("../core/workplaces.gd")
const Batches=Places.Batches

const G = preload("../core/grid.gd")
const Archery = preload("../art/archery_atlas.gd")
const RangeWork = preload("../art/drilling_atlas.gd")
const Tracker = preload("../art/tracker_atlas.gd")
const Anchors = preload("../art/sockets.gd")
const Calendar = preload("../core/calendar.gd")
const Party = preload("../core/expedition.gd")
const Raid = preload("../core/counterattack.gd")
const Relief=preload("../core/relief.gd")
const Assembly = preload("../core/assembly.gd")
const Berths = preload("../core/berths.gd")
const Load = preload("../core/loading.gd")
const Ships = preload("../core/ships.gd")
const Wood = preload("../core/woodland.gd")
const CLIPS := {
	"bees":preload("work/bees.wav"),"honey":preload("work/honey.wav"),
	"bow":preload("work/bow.wav"),"straw":preload("work/straw.wav"),
	"deckle":preload("work/deckle.wav"),
	"pulp":preload("work/pulp.wav"),
	"muller":preload("work/muller.wav"),
	"type":preload("work/type.wav"),
	"page":preload("work/page.wav"),
	"snip":preload("work/snip.wav"),
	"dye":preload("work/dye.wav"),
	"pour":preload("work/pour.wav"),
	"needle":preload("work/needle.wav"),
	"whisk":preload("work/whisk.wav"),"slice":preload("work/slice.wav"),
	"toast":preload("work/toast.wav"),
	"mallet":preload("work/mallet.wav"),"strain":preload("work/strain.wav"),"sill":preload("work/sill.wav"),
	"winch":preload("work/winch.wav"),
	"belfry":preload("work/belfry.wav"),
	"breath":preload("work/breath.wav"),"crystal":preload("work/crystal.wav"),"hoop":preload("work/hoop.wav"),
	"sift":preload("work/sift.wav"),"stitch":preload("work/stitch.wav"),"quill":preload("work/quill.wav"),"stamp":preload("work/stamp.wav"),
	"chop":preload("work/chop.wav"),"drag":preload("work/drag.wav"),"fall":preload("work/fall.wav"),
	"planks":preload("work/planks.wav"),"saw":preload("work/saw.wav"),"scrape":preload("work/scrape.wav"),
	"hammer":preload("work/hammer.wav"),"granite":preload("work/granite.wav"),"anvil":preload("work/anvil.wav"),
	"brew":preload("work/brew.wav"),"water":preload("work/water.wav"),"cloth":preload("work/cloth.wav"),
	"mill":preload("work/mill.wav"),"fire":preload("work/fire.wav"),"hooves":preload("work/hooves.wav"),
	"fleece":preload("work/fleece.wav"),"cow":preload("work/cow.wav"),"coins":preload("work/coins.wav"),
	"flag":preload("work/flag.wav"),"sail":preload("work/sail.wav"),"shield":preload("work/shield.wav"),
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
	"reedbed":[["snip",.095,2.827,.51],["stitch",.626],["cloth",.872]],
	"papermill":[["dye",.055],["deckle",.47],["pulp",.255,1.04,.573],["page",.789],["press",.841]],
	"inkworks":[["ceramic",.098],["muller",.227,1.214,.689],["dye",.84]],
	"printer":[["type",.039,1.317,.31],["page",.371],["press",.526],["stamp",.617],["page",.798]],
	"bindery":[["page",.112],["stitch",.37,1.35,.76],["cloth",.838]],
	"dyeplot":[["dig",.053,1.998,.44],["leaves",.534],["stitch",.743],["cloth",.91]],
	"dyer":[["dye",.095,2.62,.438],["deckle",.514],["dye",.648],["cloth",.829]],
	"tailor":[["snip",.054,.94,.278],["stitch",.339,1.406,.747],["cloth",.814]],
	"loft":[["snip",.036,.89,.183],["stitch",.241,1.24,.634]],
	"copperpit":[["granite",.102],["granite",.181],["granite",.246],["granite",.312],["granite",.399],["planks",.553,1.5,.74]],
	"smeltery":[["fire",.131],["anvil",.374],["pour",.594],["hoop",.859]],
	"compassmaker":[["hammer",.048,1.328,.308],["scrape",.386,1.63,.606],["needle",.647],["crystal",.883]],
	"chartroom":[["needle",.08,1.87,.543],["quill",.159,1.581,.825],["page",.881]],
	"pastryshop":[["whisk",.032,1.63,.24],["slice",5./17.,14./17.,.49],["fire",.583],["scrape",.832]],
	"pavilion":[["cloth",.101],["ceramic",.359,2.746,.666],["toast",.776],["applause",.894]],
	"stall":[["quill",.08],["stitch",.29],["page",.51],["wheel",.78]],
	"factor":[["quill",.08,2.14,.42],["page",.47],["stamp",.78],["cloth",.94]],
	"quartermaster":[["cloth",.12,13],["ceramic",.23,13],["stitch",.33,13]],
	"joiner":preload("../art/chairs_atlas.gd").CUES,
	"saddler":preload("../art/saddles_atlas.gd").CUES,
	"sandpit":[["dig",.029,1.943,.79],["sift",.08,1.943,.85]],
	"olive":[["water",0.1],["leaves",0.23,1.67,0.71],["pick",0.66]],
	"oil":[["ceramic",.19],["press",.345,1.4,.74],["water",.765]],
	"glassworks":preload("../art/molten_atlas.gd").CUES,
	"fitter":preload("../art/fittings_atlas.gd").CUES,
	"butcher":preload("../art/butchery_atlas.gd").CUES,
	"saw":[["saw",.2,.78,.76],["planks",.83]],
	"brew":[["water",.16],["brew",.23,1.8,.76],["flag",.93]],
	"tanner":[["water",.08],["scrape",.37,.7,.8],["cloth",.88]],
	"well":[["water",.219,3.,.95]],
	"oven":[["fire",.31],["scrape",.55],["scrape",.635],["scrape",.86]],
	"mine":preload("../art/ironmine_atlas.gd").CUES,
	"coalpit":preload("../art/coalmine_atlas.gd").CUES,
	"goldpit":preload("../art/goldmine_atlas.gd").CUES,
	"granitepit":preload("../art/granitemine_atlas.gd").CUES,
	"kiln":preload("../art/charcoal_atlas.gd").CUES,
	"foundry":preload("../art/ironbars_atlas.gd").CUES,
	"smith":preload("../art/toolkits_atlas.gd").CUES,
	"mint":preload("../art/minting_atlas.gd").CUES,
	"pan":preload("../art/washing_atlas.gd").CUES,
	"ranch":[["water",.094],["sift",.251],["cow",.426],["cloth",.857]],
	"stable":[["water",.096],["sift",.232],["cloth",.527],["coins",.661],["hooves",.794,1.65,.964]],
	"fold":[["fleece",.39],["scrape",.59]],
	"loom":[["cloth",.12,1.12,.87]],
	"mill":[["mill",.18,1.48,.9]],
	"market":[["cloth",.075],["quill",.2],["quill",.386],["stamp",.556],["cloth",.592],["page",.82],["cloth",.887]],
	"apiary":[["bees",.061],["cloth",.258],["honey",.515],["honey",.673],["ceramic",.874]],
	"pantry":[["fire",.083],["sizzle",.137],["water",.351],["sizzle",.504],["slice",.704],["slice",.751],["cloth",.82]],
	"inn":[["brew",.235],["ceramic",.297],["honey",.478],["toast",.679]],
	"barracks":RangeWork.CUES,
	"claypit":[["dig",.207,1.333,.69]],
	"potter":[["wheel",.19,1.33,.68],["ceramic",.83]],
	"saltern":[["rake",.15,1.333,.84]],
	"dairy":[["cow",.15],["pail",.26,1.33,.82]],
	"cheese":[["curds",.32,1.9,.76]],
	"orchard":[["pick",.33,1.65,.71]],
	"press":[["press",.17,1.333,.73],["water",.64]],
	"kitchen":[["sizzle",.24,2.4,.74],["ceramic",.85]]
}
const DELAY := {"flag":1.1,"anvil":.9,"cow":18.0,"fleece":14.0,"hooves":1.12,"coins":1.12}
const TRIM := {
	"bees":-14.0,"honey":-7.5,
	"deckle":-9.0,"pulp":-6.0,"muller":-10.0,"type":-6.0,"page":-10.0,"snip":-8.0,"dye":-10.0,"pour":-9.0,"needle":-9.0,"whisk":-12.0,"slice":-6.0,"toast":-12.0,
	"mallet":-4.0,"hammer":-3.5,"strain":-7.5,"sill":-2.0,"winch":-6.0,"belfry":-7.5,"breath":-13.0,"crystal":-7.5,"hoop":-2.0,"sift":-11.0,"stitch":-7.0,"quill":-13.0,"stamp":-1.0,
	"leaves":-9.0,"flush":-6.0,"flag":-2.0,"fleece":-6.0,"cow":-6.0,"saw":-5.0,"brew":1.0,"anvil":-3.0,"sail":-2.0,"shield":-1.0,"bow":-3.0,"straw":-2.0,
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

static func builders(kind: String, old: float, progress: float) -> String:
	var grade := Assembly.Plans.grade(kind)
	if progress<=grade:
		for strike in Relief.strikes():
			if crossed(old,progress,strike):return "rake"
		return ""
	if Assembly.Plans.crew(kind)>=4:
		var lift := Assembly.window(kind)
		var stage := Assembly.Plans.built(kind,progress)
		if stage>=lift.x and Assembly.Plans.built(kind,old)<lift.y:
			var count := Assembly.batches(kind).size()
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
		return builders(b.kind,old,b.progress)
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
	# The cues belong to points of the drawing, in seconds of the recipe.
	var span: float = town.work_seconds(b)
	var before:=old
	var now:=reached
	if Batches.DONE.has(b.kind):
		var full:float=Places.Batches.Book.RECIPES[b.kind].seconds
		before=Batches.sheet(b.kind,old/span)*full
		now=Batches.sheet(b.kind,now/span)*full
		if now<before:before=Batches.opening(b.kind,1)*full-.001
		span=full
	var events:Array=Archery.CUES if b.kind=="barracks" and b.get("weapon")=="longbow" else SOUNDS[b.kind]
	for cue in events:
		var repeat: float = cue[2] if cue.size()>2 else 0.0
		if cue.size()>3 and now>cue[3]*span:
			continue
		if crossed(before,now,cue[1]*span,repeat):
			if b.kind=="inn" and cue[0]=="honey" and b.get("banquet",false):return "whisk"
			return cue[0]
	return ""

# Derive effects from the simulation clock so fast play can step past an
# exact event tick. Ordinary road traffic and expeditions share limits.
func visit(s: Dictionary, events: Array) -> void:
	var m: Dictionary = s.mission
	var count: int = m.get("rounds",[]).size()
	if count>rounds and m.choice=="games":
		events.append(["applause",Lens.pos(m.cell),m.cell,3])
	rounds = count
	if s.get("raid",{}).get("stage")=="fight":
		var r:Dictionary=s.raid
		var from: int = r.elapsed-clampi(s.tick-tick,1,12)
		for beat in Party.Duel.contacts(Raid.duel(s,r)):
			if crossed(from,r.elapsed,beat,Party.Duel.TICKS):events.append(["shield",Lens.pos(r.post),r.post,3])
	if m.is_empty() or m.stage=="packing":
		return
	var before: int = m.elapsed-clampi(s.tick-tick,1,12)
	if m.stage=="meet":
		if m.choice=="battle":
			var e: Dictionary = s.landmarks[m.cell]
			var bows: bool = Party.defenders(e)[1] or Party.ranks(s,m.crew)[1]
			for tick in Party.Duel.contacts(Party.duel(s,m,e,m.rounds.size())):
				if crossed(before,m.elapsed,tick,Party.Duel.TICKS):
					events.append(["shield",Lens.pos(m.cell),m.cell,3])
				elif bows and crossed(before,m.elapsed,tick-3,Party.Duel.TICKS):
					events.append(["bow",Lens.pos(m.cell),m.cell,2])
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
	if b.ready and b.kind=="saw" and id in ["saw","planks"]:
		var n:int=town.s.culture
		var point:=Vector2(7,-18) if id=="saw" else Vector2(26,-15)
		return Lens.pos(cell)+(Places.pivot("saw",n)+point*Places.Way.FOLK_SIZE)*Places.axis("saw",n,Lens.side(b.facing))
	if b.ready and b.kind in Anchors.BENCHES:
		var bench:Dictionary=Anchors.BENCHES[b.kind]
		var u:=Batches.sheet(b.kind,b.progress/town.work_seconds(b))
		var side:=Vector2(1 if absi(Lens.side(b.facing))==1 else -1,1)
		if b.kind=="fitter" and id=="fire":return Lens.pos(cell)+Anchors.FORGES[town.s.culture]*side
		if b.kind in Anchors.MACHINES and (id=="fire" or (b.kind=="kiln" and id=="rake") or (b.kind=="pan" and id=="water")):
			return Lens.pos(cell)+Anchors.MACHINES[b.kind][town.s.culture]*side
		var tool:Vector2=bench.get("coins" if id=="page" and b.kind in ["stall","market","factor"] else id,Vector2.ZERO)
		if b.kind in Places.SHAFTS:
			if id=="pail":
				var pin:Vector2=Anchors.MACHINES.mine[town.s.culture]
				pin.y=maxf(bench.at.y-36,pin.y-14)
				return Lens.pos(cell)+(pin+Vector2(7,7))*side
			if id=="sift":tool=Vector2(11,7)
		if b.kind=="kiln" and id=="sift":
			var i:=clampi(floori((u-.52)/.16),0,2)
			tool+=Vector2(16*i,3*i)
		if b.kind=="apiary" and id=="honey" and u>.65:
			tool=bench.ceramic
		if b.kind=="butcher" and id in ["slice","chop"] and u>.11:tool.x+=12
		return Lens.pos(cell)+(bench.at+tool)*side
	if b.ready and (b.kind in ["well","oven","barracks"]):
		var side:=Vector2(1 if absi(Lens.side(b.facing))==1 else -1,1)
		var pin:Vector2
		match b.kind:
			"barracks":
				if id=="straw":pin=Anchors.TARGETS[town.s.culture]
				else:pin=RangeWork.LINE+(RangeWork.RELEASE if id=="bow" else RangeWork.IMPACT)
			"well":pin=Anchors.TROUGHS[town.s.culture]
			_:pin=Anchors.OVENS[town.s.culture]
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
		var age:int=s.tick-s.burns[cell].start
		if age<town.Fire.FLAMES and age%9==0:events.append(["fire",Lens.pos(cell),cell,1])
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
	if tick>=0 and crossed(tick,s.tick,Calendar.FIRST_BELL,Calendar.BELL_PERIOD):
		events.append(["belfry",Lens.pos(G.HOME)+Anchors.BELLS[s.culture],G.HOME,2])
	visit(s,events)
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
	if choice.featured and id=="chop":
		var site: Dictionary = town.s.sites[choice.cell]
		if site.has("harvest") and site.progress<Wood.times(site.harvest)[Wood.Phase.CUT]:
			mixer.narrator.speak("timber")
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
