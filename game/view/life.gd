extends Node2D

const Embers=preload("embers.gd")
const Depth=preload("depth.gd")
const Onager=preload("onager.gd")
const Bathing=preload("bathing.gd")
const Lens=preload("lens.gd")

const Relief=preload("../core/relief.gd")
const Errands = preload("errands.gd")
const Workers = preload("workers.gd")
const G = preload("../core/grid.gd")
const Doors = preload("doors.gd")
const Construction = preload("construction.gd")
const Husbandry = preload("husbandry.gd")
const Fauna = preload("fauna.gd")
const Slip = preload("slipway.gd")
const Fleet = preload("fleet.gd")
const Shipping = preload("shipping.gd")
const Visits = preload("visits.gd")
const Display = preload("display.gd")
const Gateway = preload("gateway.gd")
const Watch = preload("watch.gd")
const Fray = preload("fray.gd")
const March = preload("march.gd")
const Drill = preload("drill.gd")
const Pack = preload("pack.gd")
const Haul = preload("hauling.gd")
const Freight = preload("freight.gd")
const Brigade = preload("brigade.gd")
const Colleagues = preload("colleagues.gd")
const Pen = preload("brush.gd")
const Workshop = preload("workshop.gd")
const Sightline = preload("sightline.gd")
const Tracker = preload("tracker.gd")
const Nursery = preload("nursery.gd")
const Forestry = preload("forestry.gd")
const Activity = preload("activity.gd")
const Doorstep = preload("doorstep.gd")
const Understory=preload("understory.gd")
const Cast=preload("cast.gd")
const Memory=preload("memory.gd")
const Livery=preload("livery.gd")
const Field=preload("../core/field_walk.gd")
const Ground=preload("../core/terrain.gd")
const ROCKS := Pen.OUTCROPS
const HABITATS := [
	[],
	[0,0,5,28,5,0,11,26,29,15,0,23,5,22,32,28],
	[1,2,2,10,2,10,4,22,2,1,31,2,10,15,4,11],
	[3,12,28,12,30,3,33,12,28,8,3,27,23,9,12,30],
	[4,5,0,0,4,2,4,15,4,29,0,5,22,4,5,11]
]
const COAST := [
	[30,31,30,14,31], [5,14,0,14,11], [14,2,10,14,1],
	[30,3,12,3,3], [4,14,31,14,2]
]
const MEADOWS := [
	[24,25,26,27,9,24,32,33,34,32,15,15,28,8,23,11],
	[24,25,9,13,31,27,32,33,34,32,15,15,28,8,23,22],
	[35,36,37,35,36,37,31,32,34,28,28,29,29,8,23,22],
	[38,39,39,38,38,39,39,38,38,39,38,39,39,11,22,22]
]
const RUINS=preload("../art/ruins.png")
const Hearth = preload("hearth.gd")
var model
var visible_area: Rect2
var elapsed := 0.0
var fraction := 0.0
var scenery := []
var trees := {}
var channels := {}
var piers := {}
var farms := {}
var static_revision := -1
var last_turn:=-1
var season := -1
var frost := 0.0
var night := 0.0
var arrivals := {}
var staff := Workers.new()
var walkers := {}
var carriers := {}
var lifters := {}
var mules := {}
var rigs := {}
var focus := -1
var yard := -1
# Where everybody on road duty was last drawn. Fetching, carrying and
# waiting each have their own idea of where the feet belong, so between
# two duties that place can jump by up to half a plot. The figure sets
# off at once from where it stood and makes up the difference along the
# way: it never stops, turns back or runs because of it.
const WALK := Errands.Way.DISTANCE_PER_TICK
const CATCH_UP := .2
var trail := {}
var aims := {}
var drifts := {}
var motion := {}
var trail_step := 0.0
var trail_seen := {}
var lagging := {}
var tracking := false
var sight := Rect2()
var fray:=Fray.new()
var field_mask := Rect2()
var soil_offset:=Vector2.ZERO
var shade:CanvasGroup
# In a battle several towns share the land. Everything above from `model` on
# that belongs to one town is part of its cast. The first cast is the
# player's and it is the one that is on whenever nothing is being drawn, so
# whoever asks for `staff` or `carriers` gets the player's people.
var troupe:=[]
var cast:Cast
var memory:=Memory.new()
# The border stones of roads.gd, for the streamers on them.
var stones:=[]
# Whose next object it is: trees, stones and animals belong to nobody.
const NOBODY:=255
const NATURE:=["tree","shrub","prop","wild","field","hen","house_seen","flag_seen","streamer"]

func _init() -> void:
	troupe=[Cast.new()]
	wear(troupe[0])

# Go on with the people, the trails and the doors of another town.
func wear(next:Cast) -> void:
	cast=next
	model=next.town
	staff=next.staff
	staff.offset=soil_offset
	channels=next.channels
	piers=next.piers
	farms=next.farms
	walkers=next.walkers
	carriers=next.carriers
	lifters=next.lifters
	mules=next.mules
	rigs=next.rigs
	trail=next.trail
	aims=next.aims
	drifts=next.drifts
	motion=next.motion
	lagging=next.lagging

# One cast for each town on the map. A town keeps its own when another falls.
func assemble(town) -> void:
	troupe[0].town=town
	var rivals:Array=town.rivals
	if troupe.size()==1 and not rivals:return
	var now:=[troupe[0]]
	for other in rivals:
		var known:=troupe.filter(func(c):return c.town==other)
		now.append(known[0] if known else Cast.new(other))
	troupe=now

func refresh(town, bounds: Rect2, alpha: float) -> void:
	Pen.Frames.tidy(Time.get_ticks_msec())
	assemble(town)
	var fresh:bool=town!=model or last_turn!=Lens.turn
	if fresh:
		for each in troupe:each.forget()
	wear(troupe[0])
	visible_area = bounds.grow(220)
	if fresh or season != town.season():
		for each in troupe:each.static_revision=-1
	last_turn=Lens.turn
	season = town.season()
	for i in range(troupe.size()-1,-1,-1):
		if troupe[i].static_revision==troupe[i].town.revision:continue
		wear(troupe[i])
		cast.static_revision=model.revision
		moor()
		if i:cast.survey()
		else:
			create_groves()
			if DisplayServer.get_name()!="headless":prepare_art()
	wear(troupe[0])
	if DisplayServer.get_name()!="headless":prepare_others()
	fraction = alpha
	elapsed = (model.s.tick + alpha) * model.STEP
	sight = Visits.sight(self)
	var work := field(town,focus,alpha) if focus>=0 else {}
	field_mask = Rect2() if work.is_empty() else Rect2(work.pos+Vector2(-93,.01),Vector2(186,103))
	queue_redraw()

# Whether anything of another town can reach into the picture.
func near(other:Cast) -> bool:
	return other.box.has_area() and visible_area.grow(575).intersects(other.box)

# Read the pictures of the people next door in the background as the
# player's view comes near them.
func prepare_others() -> void:
	Pen.Frames.patient=true
	for i in range(1,troupe.size()):
		var other:Cast=troupe[i]
		if other.ready_for==other.static_revision or not near(other):continue
		other.ready_for=other.static_revision
		if not other.town.s.sites.keys().any(troupe[0].town.sees):continue
		wear(other)
		prepare_art()
		Pen.Frames.prepare(Pen.FACADES[model.s.culture],0)
		Pen.Frames.prepare(Pen.BACKS[model.s.culture],0)
	Pen.Frames.patient=false
	wear(troupe[0])

func prepare_art() -> void:
	var culture: int = model.s.culture
	Pen.Frames.texture(Pen.PEOPLE[culture],0)
	if not channels.is_empty():
		Pen.Frames.texture(Fleet.FLEETS[culture],0)
	for cell in piers:
		if model.s.sites[cell].kind=="yard":
			Pen.Frames.prepare(Fleet.BUILD,Fleet.bearing(culture,piers[cell].axis))
	for site in model.s.sites.values():
		var kind: String = site.kind
		if kind in Workshop.Book.HOMES:
			var seats=Workshop.Porches.PEOPLE
			Pen.Frames.texture(seats,culture*seats.PER_BANK)
		if Workshop.Craft.YARDS.has(kind):
			var sheet=Workshop.Craft.SECOND[kind][0] if Workshop.Craft.second(model.s,site) else Workshop.Craft.YARDS[kind]
			if kind=="barracks":sheet=Workshop.Craft.training(site)
			Pen.Frames.texture(sheet,Workshop.Craft.source(kind,culture,0))
		if not site.ready:
			Pen.Frames.texture(Brigade.PEOPLE,culture*Brigade.PEOPLE.PER_BANK)
			Pen.Frames.texture(Construction.WORKERS,culture*Construction.WORKERS.PER_BANK)
			Pen.Frames.texture(Construction.CLIMBERS,culture*Construction.CLIMBERS.PER_BANK)

func prop(point: Vector2, id: int, size: float) -> void:
	scenery.append([point.y, "prop", point, id, size])

static func flora(region: int, time: int, sample: int, edge: bool) -> int:
	if time<3:
		if edge and sample%3!=0:return COAST[region][sample%5]
		if region and (sample%4!=3 or region==2) and (time<2 or sample%3==0 or region==2):
			return HABITATS[region][sample%16]
	return MEADOWS[time][sample%16]

# A point of the coast lies on the waterline. What stands there keeps dry
# feet: it moves towards the land until the ground is high enough.
func beached(cell:int,p:Vector2,shape:PackedVector4Array,level:float) -> Vector2:
	if not G.coast(model.s.land,cell):return p
	var up:=Field.ashore(model.s,cell,Lens.turn)
	for i in 6:
		if G.elevation(Lens.unproject(p),model.s.seed,G.Options.chart(model.s),shape)>=level:break
		p+=up*.4
	return p

# The ground on which people work, by the points around it.
func workplaces() -> Dictionary:
	var yards:={}
	for each in troupe:
		for cell in each.town.s.sites:
			var area:=Sightline.apron(each.town.s,cell)
			if not area.has_area():continue
			for near in G.within(cell,3.):
				if not yards.has(near):yards[near]=[]
				yards[near].append(area)
	return yards

# Nothing grows where people work, and nothing before them reaches up to
# their feet. Grass and flowers may stand at the edge.
static func cleared(yards:Dictionary,cell:int,p:Vector2,sheet,id:int,size:float) -> bool:
	if not yards.has(cell):return false
	var cut:=Pen.Frames.bounds(sheet,id)
	var reach:Rect2=Rect2((cut.position-sheet.PIVOT)*size/sheet.DENSITY,cut.size*size/sheet.DENSITY)
	var low:=reach.size.y<12.
	for area:Rect2 in yards[cell]:
		if area.has_point(p):return true
		if not low and p.y>area.position.y and area.grow(-2).intersects(Rect2(p+reach.position,reach.size)):return true
	return false

# Quays, slips and farmyards of the town that is on now.
func moor() -> void:
	var survey:=Activity.Berths.survey(model.s,Lens.turn)
	channels=survey.lanes
	piers=survey.docks
	farms = Husbandry.plots(model)
	cast.channels=channels
	cast.piers=piers
	cast.farms=farms

func create_groves() -> void:
	scenery.clear()
	trees.clear()
	var shape:=G.Shores.profile(model.s.seed,model.s.options)
	var region:int=model.s.options.get("landscape",0)
	var yards:=workplaces()
	var cropland := {}
	for each in troupe:
		for beds in each.farms.values():
			for plot in beds:
				cropland[plot] = true
	var rng := RandomNumberGenerator.new()
	for cell in model.s.land:
		rng.seed = hash(Vector2i(G.seed_key(cell),model.s.seed))
		var p := Lens.pos(cell)
		match model.s.land[cell]:
			"tree":
				var type := Forestry.Grove.form(model.s,cell)
				var scale_factor := rng.randf_range(0.82, 1.16)
				if cell % 4 == 0:
					var base:=p+Vector2(23,-10)
					if not cleared(yards,cell,base,Pen.NATURE,23,.85):prop(base,23,.85)
				var anchor := Forestry.root(model.s,cell)
				trees[cell] = anchor
				scenery.append([anchor.y,"tree",anchor,type,scale_factor,cell])
				if cell % 3 == 0 and not model.s.regrowth.has(cell):
					var seed_value:=posmod(hash(Vector2i(G.seed_key(cell),model.s.seed)),4093)
					var shrub:=Understory.local(model.s,cell,seed_value,G.coast(model.s.land,cell),true)
					var base:=beached(cell,p+Vector2(-19,9),shape,.35)
					var size:=.54+(seed_value%7)*.035
					if not cleared(yards,cell,base,Understory.PATCHES,shrub,size):scenery.append([base.y,"shrub",base,shrub,size])
			"gate","cairn":continue
			"rock":
				scenery.append([p.y,"prop",p,Pen.outcrop(model.s,cell),rng.randf_range(.85,1.14),cell])
			_:
				var patch := rng.randf()
				var delta := Vector2(rng.randi_range(-24, 24), rng.randi_range(-11, 11))
				if G.occupied(model.s,cell) or model.s.roads.has(cell):
					continue
				# Mountain, snow, lava, desert and swamp carry no meadow plants.
				if cropland.has(cell) or not Ground.green(model.s,cell):
					continue
				if patch<.108 and not model.s.markers.has(cell):
					var seed_value:=posmod(hash(Vector2i(G.seed_key(cell),model.s.seed)),4093)
					var shrub:=Understory.local(model.s,cell,seed_value,G.coast(model.s.land,cell),false)
					var base:=beached(cell,p+delta*.47,shape,.35)
					var size:=.51+(seed_value%7)*.035
					if not cleared(yards,cell,base,Understory.PATCHES,shrub,size):scenery.append([base.y,"shrub",base,shrub,size])
				elif patch < (.63 if season==3 else .78):
					var sample := posmod(hash(Vector2i(G.seed_key(cell),model.s.seed)),127)
					var id:=flora(region,season,sample,G.coast(model.s.land,cell))
					# Reeds and driftwood lie on the beach, all else above it.
					var edge:bool=G.coast(model.s.land,cell) and id in COAST[region]
					var base:=beached(cell,p+delta,shape,.16 if edge else .35)
					var size:=.67+(sample%7)*.053
					if not cleared(yards,cell,base,Pen.NATURE,id,size):prop(base,id,size)

func collect_roadside(objects: Array) -> void:
	var queues := {}
	var unloading := {}
	for p in model.s.carriers:
		if Haul.finished(model.s,p):
			for item in p.receipt.loads:
				if Haul.lowering(model.s,p,item.order):unloading[item.order] = true
	unloading.merge(Doorstep.lowering(model,fraction))
	for key in model.s.freight:
		if unloading.has(key):
			continue
		var q: Dictionary = model.s.freight[key]
		if not Haul.Relay.FlagStore.grounded(model.s,q):
			continue
		var cell: int = q.path[q.cursor]
		if not queues.has(cell):
			queues[cell] = {}
		queues[cell][q.get("slot",queues[cell].size())]=key
	for r in model.sections.flags:
		var pole := Lens.pos(r)
		if visible_area.has_point(pole):
			# Keep the fabric behind people working on either side of the
			# stop, including the rear member of a three-person lift.
			objects.append([pole.y-19, "flag", pole, r])
			if queues.has(r):
				objects.append([Lens.pos(r).y+Freight.PILE.y,"stack",Lens.pos(r),r,queues[r]])
	for r in queues:
		if not model.sections.flags.has(r):
			var p := Lens.pos(r)
			if visible_area.has_point(p):
				objects.append([p.y+5,"stack",p,r,queues[r]])

static func queue_spot(cell: int, slot: int) -> Vector2:
	return Freight.place(cell,slot)

func draw_queue(p: Vector2, goods: Dictionary) -> void:
	var places:=goods.keys()
	# One pile on the ground, drawn from the back row to the front.
	places.sort_custom(func(a,b):
		var first:=Freight.rack(a)
		var second:=Freight.rack(b)
		return first.y<second.y or (first.y==second.y and first.x<second.x))
	for i in places:
		var point:=p+Freight.rack(i)
		var good:String=model.s.freight[goods[i]].good
		Freight.parcel(self,good,point)

static func field(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites.get(cell,{})
	if not town.Assignments.ready(b): return {}
	if b.has("errand"):return Doorstep.job(town,cell,alpha) if Doorstep.Step.outdoors(b.kind) else {}
	if Activity.out(town,cell):return Activity.worker(town,cell,alpha)
	if b.has("hunt"):
		return Tracker.job(town,cell,alpha)
	if b.has("tending"):
		return Nursery.job(town,cell,alpha)
	if b.has("harvest"):
		return Forestry.job(town,cell,Forestry.root(town.s,b.harvest.tree),alpha)
	return {}

# Sort in ground coordinates. Lifting a rooftop never brings a more
# distant tree in front of it. Rigid scenes sit on one level base.
# A Hall reaches far behind its plot. Its picture moves with the bearing so
# that the walls keep their ground, and ruins and fire lie in their middle.
static func stand(objects:Array,p:Vector2,what:String,cell:int,b:Dictionary,remains:bool) -> void:
	var side:=Lens.side(b.facing)
	var place:=p+(Pen.Approach.middle(b.culture,b.kind,side) if remains else Pen.Approach.seat(b.culture,b.kind,side))
	objects.append([p.y+Pen.Approach.nearness(b.culture,b.kind,side),what,place,cell])

func anchor(obj:Array) -> Vector2:
	match obj[1]:
		"flag","house","house_seen","fire":return Lens.pos(obj[3])
		"timber","roster":return Lens.pos(obj[5])
		"arrow":return obj[3].cover
	return obj[2]

func place_on_ground(foot:Vector2) -> void:
	var rise:=-Relief.ground(model.s,Lens.unproject(foot)) if foot.is_finite() else 0.
	if is_equal_approx(soil_offset.y,rise):return
	set_plane(Vector2(0,rise))

# Trees, shrubs and boulders stand on the foot of their picture, and so do
# people and animals. Whoever is up on a roof throws no shadow of their own.
static func casts(obj:Array) -> int:
	match obj[1]:
		"tree","shrub":return Pen.Frames.Casts.ALL
		"prop":return Pen.Frames.Casts.ALL if obj.size()>5 else Pen.Frames.Casts.NONE
		"house","watch","field":return Pen.Frames.Casts.NONE
	return Pen.Frames.Casts.FOLK

func set_plane(offset:Vector2) -> void:
	soil_offset=offset
	staff.offset=offset
	Pen.Frames.level()
	draw_set_transform(offset)

# Everything of the town that is on now, and with the player's town all that
# belongs to nobody: nature, the weather's traces, landmarks and the gate.
func collect(objects: Array, jobs: Dictionary, own: bool) -> void:
	staff.clear()
	walkers.clear()
	var now: float=model.s.tick+fraction
	trail_step=now-cast.trail_time
	# After a loaded save, a jump in time or a long stall start afresh.
	if trail_step<0. or trail_step>1.5:
		cast.halt()
		trail_step=0.
	cast.trail_time=now
	trail_seen={}
	lagging.clear()
	Errands.collect(self,objects)
	if own:Fauna.collect(self,objects)
	for cell in farms:
		if visible_area.has_point(Lens.pos(cell)):
			Husbandry.collect(self,objects,cell,farms[cell])
	if own:Husbandry.fields(self,objects,visible_area.grow(70))
	for cell in model.s.landmarks:
		var place:Dictionary=model.s.landmarks[cell]
		if place.has("errand") and visible_area.grow(96).has_point(Lens.pos(cell)):Doorstep.visit(self,objects,cell,place)
	for cell in model.s.sites:
		var b: Dictionary = model.s.sites[cell]
		if b.has("errand") and visible_area.grow(96).has_point(Lens.pos(cell)):Doorstep.collect(self,objects,cell)
		if Activity.out(model,cell) and visible_area.grow(575).has_point(Lens.pos(cell)):
			var act:=Activity.worker(model,cell,fraction)
			objects.append([act.pos.y+2.,"work",act.pos,act,cell])
		if b.has("hunt") and visible_area.grow(575).has_point(Lens.pos(cell)):
			Tracker.collect(self,objects,cell)
		if b.has("tending") and visible_area.grow(520).has_point(Lens.pos(cell)):
			var motion := Nursery.job(model,cell,fraction)
			if not model.Assignments.ready(b):motion.visible=false
			objects.append([motion.pos.y+3,"plant",motion.pos,motion,cell])
		if b.has("harvest") and visible_area.grow(350).has_point(Lens.pos(cell)):
			var tree: int = b.harvest.tree
			var action := Forestry.job(model,cell,trees[tree],fraction)
			if not model.Assignments.ready(b):action.visible=false
			if action.phase<Forestry.Wood.Phase.FALL:
				var bank:=Forestry.Grove.species(model.s,tree)
				Pen.Frames.prepare(Forestry.Grove.FALL,bank*Forestry.Grove.FALL.PER_BANK)
			if own or troupe[0].town.sees(tree):jobs[tree] = action
			objects.append([action.pos.y+3,"cut",action.pos,action,cell])
	if own:
		for obj in scenery:
			if visible_area.has_point(obj[2]) and model.charted(obj[5] if obj.size()>5 else Lens.pick(obj[2])):
				objects.append(obj)
	for cell in model.s.get("burns",{}):
		var p:=Lens.pos(cell)
		if visible_area.has_point(p) and model.charted(cell):
			# The fire of a Hall burns where its walls stood.
			var fire:Dictionary=model.s.burns[cell]
			if fire.has("facing"):stand(objects,p,"fire",cell,fire,true)
			else:objects.append([p.y,"fire",p,cell])
	for cell in model.s.sites:
		if model.s.sites[cell].closing:continue
		var p := Lens.pos(cell)
		if visible_area.has_point(p) or (G.hall(model.s,cell) and visible_area.grow(150.).has_point(p)):
			var site: Dictionary = model.s.sites[cell]
			if not site.ready:
				var work := Construction.plan(model,cell,fraction)
				if not own and memory.sites.has(cell):memory.sites[cell].work=work
				objects.append([p.y,"plan",p,cell,work])
				objects.append([p.y+(130 if focus==cell else 20),"crew",p,cell,work])
				continue
			stand(objects,p,"house",cell,{"kind":site.kind,"facing":site.facing,"culture":Pen.style(model.s,site)},site.get("ruined",false))
			if site.get("ruined",false):continue
			if site.kind=="bath":Bathing.collect(self,objects,cell)
			if site.kind=="barracks":Drill.collect(self,objects,cell,Workshop.time_at(self,cell,site))
			if Workshop.illustrated(site.kind) and not piers.has(cell):
				# The shepherd and the recruits have their place before the house,
				# nearer to the viewer than the road.
				objects.append([p.y+(130 if focus==cell else 36 if site.kind in ["fold","barracks"] else 20),"workshop",p,cell])
			if site.ready and site.kind=="fold":
				objects.append([p.y+37,"flock",p,cell])
	for cell in channels:
		var site: Dictionary = model.s.sites[cell]
		if not site.ready or site.closing:
			continue
		var vessel := []
		match site.kind:
			"wharf": vessel = Activity.sailing(model,cell,elapsed,channels[cell])
			"yard": vessel = Activity.skylark(model,cell,elapsed,channels[cell])
		var afloat:bool=not vessel.is_empty() and visible_area.has_point(vessel[2])
		# The water about a hull is drawn at once, so look now.
		if not own and afloat:afloat=troupe[0].town.sees(Lens.pick(vessel[2]))
		if afloat:Slip.Fleet.water(self,vessel,elapsed)
		if piers.has(cell):Slip.collect(self,objects,cell,piers[cell],vessel)
		if afloat:objects.append(vessel+[cell])
	Shipping.collect(self,objects)
	collect_roadside(objects)
	Watch.collect(self,objects)
	Visits.collect(self,objects)
	Display.collect(self,objects)
	if own:
		Gateway.collect(self,objects)
		fray.collect(self,objects)
	carriers.clear()
	lifters.clear()
	mules.clear()
	rigs.clear()
	var traffic:=roads(model,fraction)
	for person in model.s.carriers:
		if not person.has("staff"): continue
		if person.has("boat") and Errands.Ferries.delivery(self,objects,person):continue
		var v := road_direction(person,fraction)
		var facing: bool = person.velocity>0 if person.velocity else person.forward
		if not facing:
			v *= -1.0
		var stance: Dictionary=traffic[person.id]
		# Lifting a load, the carrier still faces the pile.
		var lifting:bool=person.loaded and not person.velocity and Haul.at_pickup(person)
		if not person.velocity:v=-stance.axis if lifting else stance.axis
		if not visible_area.has_point(stance.centre):
			continue
		# Each pair of feet keeps the pace of the road. The load stays
		# between the hands that hold it.
		var pace:=pace_of(person)
		var p:=Vector2.ZERO
		for i in stance.feet.size():
			var foot:=follow(person.staff[i],stance.feet[i],pace)
			if foot.distance_squared_to(stance.feet[i])>1.:
				lagging[person.id]=true
			stance.feet[i]=foot
			p+=foot
		if stance.feet:p/=stance.feet.size()
		else:p=stance.centre
		if person.mule and stance.animal.is_finite():
			stance.animal=follow(-1-person.pack,stance.animal,pace)
		# A pickup is booked on the last step *towards* the goods. The
		# delivery direction only takes over after the carrier turns.
		if person.staff.size()<=1 and not lifting:
			var key:int=person.staff[0] if person.staff else -1-person.pack
			v=heading(key,v)
		Doors.approach(arrivals,model,person,p,fraction)
		var indoors:=Haul.inside(model.s,person,fraction)
		var hands := Haul.hands(model.s,person)
		if hands>1:
			lifters[person.id] = stance.feet
			if indoors>=0:lifters[person.id][indoors]=Vector2.INF
		if not hands and Haul.in_door(model.s,person,fraction):
			for i in stance.train.size():
				follow(-1-person.train[i],stance.train[i],pace)
			continue
		var layer: float = p.y+2.0
		if has_animal(person,model) and (person.mule or Haul.outside(model.s,person)):
			var mule: Vector2=stance.animal
			var offset:=p-mule
			var pose := Pack.pose(model,person,v,offset,fraction)
			mules[person.id] = mule
			rigs[person.id] = pose
			objects.append([mule.y,"mule",mule,person,v,pose])
			for i in stance.train.size():
				var animal:Dictionary=model.s.mules[person.train[i]]
				var foot:=follow(-1-animal.id,stance.train[i],pace)
				var axis:=heading(-1-animal.id,stance.directions[i])
				var gait:int=posmod(pose.frame+3*(i+1),8) if person.velocity else pose.frame
				var tack:=Pack.rig(model.s,animal.id,Pack.view(axis),0,gait,1,false,animal.tack)
				tack.animal_index=i+1
				objects.append([foot.y,"mule",foot,person,axis,tack])
			if not hands:
				carriers[person.id]=mule
				continue
			if indoors<0:objects.append([maxf(mule.y,layer)+.1,"rope",p,mule,pose])
		if indoors>=0 and hands==1:continue
		carriers[person.id] = p
		objects.append([layer,"person",p,person,v])
	for key in trail.keys():
		if not trail_seen.has(key):
			trail.erase(key)
			motion.erase(key)
			drifts.erase(key)

# Where an object is, for whether the player can see it.
static func whereabouts(obj:Array) -> int:
	match obj[1]:
		"flag","stack","house","plan","crew","workshop","flock","fire","pier":return obj[3]
		"roster":return obj[5]
		"arrow":return Lens.pick(obj[3].cover)
	return Lens.pick(obj[2])

# Of the other towns the player sees what is in sight, and elsewhere on the
# charted land the buildings and flags as they were last seen.
func collect_others(objects:Array,jobs:Dictionary,owners:PackedByteArray) -> void:
	var player=troupe[0].town
	for i in range(1,troupe.size()):
		var other:Cast=troupe[i]
		var first:=objects.size()
		wear(other)
		if near(other):
			var found:=[]
			collect(found,jobs,false)
			for obj in found:
				if player.sees(whereabouts(obj)):objects.append(obj)
		else:
			# Its soldiers may be anywhere.
			var found:=[]
			March.collect(self,found)
			for obj in found:
				if player.sees(whereabouts(obj)):objects.append(obj)
		for k in objects.size()-first:owners.append(i)
	wear(troupe[0])
	for cell in memory.sites:
		if player.sees(cell) or not player.charted(cell):continue
		var p:=Lens.pos(cell)
		var seen:Dictionary=memory.sites[cell]
		if visible_area.has_point(p) or (seen.kind=="hall" and visible_area.grow(150.).has_point(p)):
			stand(objects,p,"house_seen",cell,seen,seen.get("ruined",false))
			objects.back().append(seen)
	for cell in memory.flags:
		if player.sees(cell) or not player.charted(cell):continue
		var pole:=Lens.pos(cell)
		if visible_area.has_point(pole):objects.append([pole.y-19,"flag_seen",pole,cell,memory.flags[cell]])
	# Every other stone is enough to tell whose land it is.
	for stone in stones:
		if stone.even and visible_area.has_point(stone.at):objects.append([stone.at.y+.5,"streamer",stone.at,stone.seat])
	while owners.size()<objects.size():owners.append(NOBODY)

# All objects of the picture with the town each belongs to (its place in
# `troupe`), or without that list if there is only one town.
func gather() -> Dictionary:
	var objects := []
	var jobs := {}
	var owners := PackedByteArray()
	arrivals.clear()
	collect(objects,jobs,true)
	if Livery.worn(model.s):
		owners.resize(objects.size())
		for i in objects.size():
			if objects[i][1] in NATURE:owners[i]=NOBODY
		collect_others(objects,jobs,owners)
	return {"objects":objects,"jobs":jobs,"owners":owners}

func _draw() -> void:
	if not model:
		return
	var picture := gather()
	draw_all(picture.objects,picture.jobs,picture.owners)
	wear(troupe[0])

func draw_all(objects:Array,jobs:Dictionary,owners:PackedByteArray) -> void:
	var several := not owners.is_empty()
	var depths:=PackedFloat64Array()
	depths.resize(objects.size())
	for i in objects.size():depths[i]=objects[i][0]
	var inspected: bool = model.s.sites.has(focus)
	var target := Lens.pos(focus) if inspected else Vector2.ZERO
	var fieldwork := field(model,focus,fraction) if inspected else {}
	if not fieldwork.is_empty():
		target = fieldwork.pos
	if sight.has_area():
		inspected = true
		target = sight.get_center()
	elif tracking and not model.s.mission.is_empty():
		inspected = true
		target = Visits.point(model.s.mission,fraction,model.s)
	elif not inspected and global_scale.x>=1.8:
		# A player can centre the map or stop following while a meeting is
		# under way. Preserve the same sightline in a stationary close-up.
		var camera := visible_area.get_center()
		var radius := 112.0
		for place in model.s.landmarks:
			if model.s.landmarks[place].found<0 or not Visits.Atlas.blocks(model.s,place):
				continue
			var foot := Lens.pos(place)
			if foot.distance_to(camera)<radius:
				inspected = true
				radius = foot.distance_to(camera)
				target = foot
	var meeting: Dictionary = model.s.mission
	var playing: bool = meeting.get("stage")=="meet" and meeting.choice=="games" and Lens.pos(meeting.cell)==target
	var cut := -1
	if model.s.sites.has(focus) and model.s.sites[focus].has("harvest"):
		cut = model.s.sites[focus].harvest.tree
	var area := Rect2(target-Vector2(59,82),Vector2(118,117))
	var depth := target.y
	if sight.has_area():
		area = sight.grow(5)
		depth = sight.position.y+42
	elif playing:
		area = Rect2(target-Vector2(165,64),Vector2(330,102))
	elif not fieldwork.is_empty():
		area = Rect2(target-Vector2(39,44),Vector2(78,55))
	elif model.s.sites.has(focus):
		var seen: Dictionary = model.s.sites[focus]
		var bounds := Pen.silhouette(seen.kind,Pen.style(model.s,seen),Lens.side(seen.facing))
		bounds.position += target+Pen.Approach.seat(Pen.style(model.s,seen),seen.kind,Lens.side(seen.facing))
		area = area.merge(bounds)
	# Inspect a workplace at map scale without following its employees,
	# changing the sound mix or hiding the neighbours' own workers.
	var apron:=Sightline.apron(model.s,yard) if not inspected and yard>=0 else Rect2()
	var apron_y:=Lens.pos(yard).y if apron.has_area() else 0.
	Pen.Frames.shade=shade
	for i in Depth.order(depths):
		var obj:Array=objects[i]
		if several and owners[i]!=NOBODY:
			if troupe[owners[i]]!=cast:
				wear(troupe[owners[i]])
				Pen.Frames.patient=owners[i]>0
		place_on_ground(anchor(obj))
		Pen.Frames.casting=casts(obj)
		if apron.has_area() and Sightline.hides(model.s,obj,apron,apron_y) and ghost(obj,-1):
			continue
		if inspected and obj[1]=="tree":
			var obscures := Forestry.screens(model.s,obj,area,depth)
			if not obscures and cut>=0:
				var work := Rect2(trees[cut]-Vector2(47,97),Vector2(94,117))
				obscures = Forestry.screens(model.s,obj,work,trees[cut].y)
			if obscures and ghost(obj,cut):
				continue
		elif inspected and obj[1] in ["prop","house","workshop","plan","crew"]:
			var distance: Vector2 = obj[2]-target
			var blocking := distance.y > 0 and distance.y < 103 and absf(distance.x) < 93
			if sight.has_area():
				blocking = sight.intersects(Rect2(obj[2]-Vector2(49,92),Vector2(98,102)))
			if playing:
				blocking = distance.y > 0 and distance.y < 117 and absf(distance.x) < 201
			if cut >= 0:
				var near: Vector2 = obj[2]-trees[cut]
				blocking = blocking or (near.y>0 and near.y<102 and absf(near.x)<83)
			if obj[1]=="house" and G.hall(model.s,obj[3]) and distance.y>0:
				blocking=Sightline.hides(model.s,obj,area,depth)
			if blocking and ghost(obj,cut):
				continue
		match obj[1]:
			"hunt":
				if obj[3].visible:staff.mark(obj[4],15,obj[2])
				Tracker.draw(self,obj[3])
			"catch": Tracker.bundle(self,obj)
			"bush": Tracker.brush(self,obj[3])
			"arrow": Tracker.shoot(self,obj[3])
			"wild": Fauna.draw(self,obj[3],obj[4])
			"tree": Forestry.tree(self,obj,jobs.get(obj[5],{}))
			"plant":
				if obj[3].visible:staff.mark(obj[4],21,obj[2])
				Nursery.draw(self,obj[3])
			"cut":
				if obj[3].visible:staff.mark(obj[4],6,obj[2])
				Forestry.draw(self,obj[3])
			"fire": Embers.draw(self,obj[2],obj[3])
			"plan": Construction.site(self,obj[4],obj[2])
			"crew":
				staff.cell=obj[3]
				staff.team=Workers.BUILD
				Construction.crew(self,obj[2],obj[4])
				staff.cell=-1
				staff.team=Workers.SHOP
				var site: Dictionary = model.s.sites[obj[3]]
				if not site.closing and (site.paused or not model.connected(obj[3])):
					status_badge(obj[2]+Vector2(12,-44),site.paused)
			"pier":
				staff.cell=obj[3]
				Slip.draw(self,obj[3],piers[obj[3]],obj[4])
				staff.cell=-1
			"workshop":
				if not model.s.sites[obj[3]].kind in Workshop.Book.HOMES:
					staff.cell=obj[3]
				Workshop.operate(self,obj[3],obj[2])
				staff.cell=-1
			"resident","pack","tend": Errands.draw(self,obj)
			"work":
				if obj[3].visible:staff.mark(obj[4],obj[3].role,obj[2])
				Activity.draw_worker(self,obj[3])
			"doorstep":Doorstep.draw(self,obj[3],obj[4])
			"bather":Bathing.draw(self,obj)
			"field": Husbandry.crop(self,obj[2],obj[3],.82,obj[4])
			"flock":
				staff.cell=obj[3]
				Husbandry.flock(self,obj[3],obj[2])
				staff.cell=-1
			"hen": Husbandry.animal(self,obj[3].row,obj[3].frame,obj[2],Husbandry.HEN,obj[3].left)
			"ferry":Errands.Ferries.draw(self,obj,elapsed)
			"boat","skylark":Fleet.draw(self,obj,elapsed)
			"landmark":
				Visits.place(self,obj[2],obj[3],obj[4])
				if obj[3].has("battery") and obj[3].resolved<0:Onager.yard(self,obj[4],obj[2])
			"gate": Gateway.stand(self,obj[2])
			"party": Visits.party(self,obj[2],obj[3],obj[4],obj[5])
			"meeting": Visits.meeting(self,obj[2],obj[3])
			"trainee": Drill.draw(self,obj[3],obj[4])
			"guard": Watch.soldier(self,obj[2],obj[3],obj[4],false,false,1.,obj[5])
			"show": obj[3].call()
			"watch": Watch.yard(self,obj[2],obj[3],obj[4],obj[5])
			"roster": Watch.roster(self,obj[2],obj[3],obj[4])
			"mule": Pack.draw_animal(self,obj[2],obj[3],obj[4],obj[5])
			"rope": Pack.tether(self,obj[2],obj[3],obj[4])
			"flag": draw_flag(obj[3],obj[2],model.s.get("culture",0),Livery.seat(model.s) if several else -1,night)
			"flag_seen": draw_flag(obj[3],obj[2],obj[4].culture,obj[4].seat,0.)
			"house_seen": draw_last_seen(obj[2],obj[4])
			"streamer": Livery.on_stone(self,obj[3],int(elapsed*7+obj[2].x)%8,obj[2])
			"stack": draw_queue(obj[2],obj[4])
			"shrub":Understory.draw(self,obj[2],obj[3],obj[4],season,frost)
			"prop":
				if obj.size()>5:Pen.rock(self,model.s,obj[5],obj[2],obj[4],frost)
				else:Pen.winter(self,obj[3],obj[2],obj[4])
			"house": draw_house(obj[3], obj[2])
			"person": draw_person(obj[2], obj[3], obj[4])
	Pen.Frames.patient=false
	Pen.Frames.shade=null
	Pen.Frames.casting=Pen.Frames.Casts.NONE
	place_on_ground(Vector2.ZERO)
	for each in troupe:
		wear(each)
		Onager.shots(self,troupe[0].town)
	wear(troupe[0])
	draw_wildlife()

static func has_animal(p: Dictionary,town) -> bool:
	return Haul.animal(town.s,p)

static func road_direction(person: Dictionary, alpha: float) -> Vector2:
	var line:=Haul.track(person)
	var step := Haul.along(person,alpha)*(line.size()-1)
	var i:=roundi(step)
	var start:=maxi(0,i-1)
	var end:=mini(i+1,line.size()-1)
	var a:=Lens.pos(line[i])-Lens.pos(line[start])
	var b:=Lens.pos(line[end])-Lens.pos(line[i])
	if start==i:return b.normalized()
	if end==i:return a.normalized()
	var t:=smoothstep(-.46,.46,step-i)
	return Vector2.from_angle(lerp_angle(a.angle(),b.angle(),t))

static func team_offset(person: Dictionary,town,alpha:=1.0) -> Vector2:
	if person.mule and person.has("staff") and not person.staff:return Vector2.ZERO
	var path:=Haul.track(person)
	var v:=road_direction(person,alpha)
	var at_start:bool=town.s.sites.has(path.front())
	var at_end:bool=town.s.sites.has(path.back())
	# At either door leave the animal on the street. On a shared
	# entrance the driver crosses in front of the mule to lead it in.
	if at_start and at_end:
		var t:=smoothstep(.23,.77,Haul.along(person,alpha))
		return v.rotated(PI*t-PI)*29.
	if person.mule and not at_start and not at_end:
		return v*(29. if person.forward else -29.)
	return v*(-29. if at_start else 29.)

static func person_pos(person: Dictionary,town,alpha: float) -> Vector2:
	return stance(person,town,alpha).centre

static func roads(town,alpha: float) -> Dictionary:
	var places:={}
	for lane in town.s.carriers:
		if lane.has("staff"): places[lane.id]=stance(lane,town,alpha)
	return places

# Interpolate each participant from their actual place by the pole.
# Keep the animal tethered to the same person through the change of pace.
static func stance(person: Dictionary,town,alpha: float) -> Dictionary:
	var s: Dictionary=town.s
	var centre:=midpoint(person,town,alpha)
	var count:=Haul.hands(s,person)
	var axis:=road_direction(person,alpha)*(1. if person.forward else -1.)
	var animal:=centre-team_offset(person,town,alpha) if has_animal(person,town) else Vector2.INF
	var feet:=Freight.formation(centre,axis,count) if count else []
	if not person.mule and animal.is_finite():
		var shift:=Freight.transfer(s,person,alpha)
		animal=animal.lerp(Vector2(shift.x,shift.y+7),shift.z)
	if not count:centre=animal
	var train:=[]
	var directions:=[]
	# Keep the animals in a fixed order on the centre line, including
	# around bends. Bunch at short stops and fan out beside the verge.
	if person.has("train"):
		var path:=Haul.track(person)
		var span:=float(path.size()-1)
		var u:=Haul.along(person,alpha)*span
		var front:bool=town.s.sites.has(path.front())
		var back:bool=town.s.sites.has(path.back())
		var low:=0. if front else .1
		var high:=span-(0. if back else .1)
		var distance:=minf(.52,(high-low)/3.)
		for i in person.train.size():
			var rank:=float(i+1)
			var t:=lerpf(low,high,u/span)
			var a:=clampf(t+(distance*rank if front else -distance*rank),low,high)
			var along:=clampf(a,low+distance*(1-i),high-distance*i)
			if front:along=clampf(a,low+distance*i,high-distance*(1-i))
			var heading:Vector2=Lens.point(path,along+.08)-Lens.point(path,along-.08)
			heading=heading.normalized()
			var point:=Lens.point(path,along)+heading.orthogonal()*(-10. if i==0 else 10.)
			if front or back:
				# Keep the file separated along the road and bring the
				# following packs through the gate on the last approach.
				var d:=u if front else span-u
				var spacing:=distance*rank*d/span
				var step:=u+(spacing if front else -spacing)
				var start:=Doors.entry(s,path.front()) if front else Vector2.ZERO
				var end:=Doors.entry(s,path.back()) if back else Vector2.ZERO
				point=Errands.Way.steady(path,step,start,end,-10. if i==0 else 10.)
			train.append(point)
			directions.append(heading*(-1. if person.velocity<0 or (not person.velocity and not person.forward) else 1.))
	return {"centre":centre,"feet":feet,"animal":animal,"axis":axis,"train":train,"directions":directions}

# At a doorway the first pair of hands goes to the sill. The rest of
# a legacy crew stay behind them on the approach.
static func endpoint(person: Dictionary,town,cell: int, road: int) -> Vector2:
	var v:=Lens.pos(road)-Lens.pos(cell)
	var size:=Haul.hands(town.s,person)
	if not town.s.sites.has(cell):
		var foot:=Freight.footing(town.s,person,cell,road,size>1)
		if not size:return foot if foot.is_finite() else v.normalized()*Freight.REACH
		if person.mule and foot.is_finite():
			# The handler goes to the pile. The animal stands on the
			# same street, a rein's length from the handler.
			var track:=Haul.track(person)
			var first:bool=track.front()==cell
			var door:bool=town.s.sites.has(track.back() if first else track.front())
			return foot+v.normalized()*(14.5 if door or first!=person.forward else -14.5)
		if has_animal(person,town):
			return v.normalized()*(Freight.REACH+14.5)
		if foot.is_finite():return foot
		return v.normalized()*(Freight.REACH+(17.89 if size==3 else (13.42 if size==2 else 0.)))
	var sill:=Doors.entry(town.s,cell)
	if not size or (size==1 and not has_animal(person,town)):return sill
	var back:=18. if size==3 else (13.5 if size==2 else 3.)
	if has_animal(person,town):back=maxf(back,11.)
	return sill+(v-sill).normalized()*minf(back,(v-sill).length()*.65)

static func midpoint(person: Dictionary,town,alpha: float) -> Vector2:
	var path:=Haul.track(person)
	var start:=endpoint(person,town,path.front(),path[1])
	var end:=endpoint(person,town,path.back(),path[-2])
	var u:=Haul.along(person,alpha)*(path.size()-1)
	# A narrow right of way in each direction. Nothing a neighbour
	# does can push this crew or its cargo out of the street.
	var forward:bool=person.forward if person.loaded or person.job<0 else not person.forward
	if person.velocity: forward=person.velocity>0
	var lane:=4.9 if forward else -4.9
	var turns:=Vector2(Errands.Way.TURN if town.s.sites.has(path.front()) else Errands.Way.PLACE,
		Errands.Way.TURN if town.s.sites.has(path.back()) else Errands.Way.PLACE)
	var point:=Errands.Way.steady(path,u,start,end,lane,Errands.Way.rooms(town.s,path),turns)
	if has_animal(person,town):
		var clearance:=minf(1.,u if town.s.sites.has(path.front()) else 1.)
		if town.s.sites.has(path.back()):clearance=minf(clearance,path.size()-1-u)
		point+=team_offset(person,town,alpha)*.5*Haul.shift(town.s,person,alpha)*smoothstep(0,1,clearance)
	return point

func ghost(obj: Array, tree: int) -> bool:
	var pale := Color(1,1,1,.22)
	match obj[1]:
		"house":
			if obj[3] == focus and not field_mask.has_point(obj[2]):
				return false
			var b: Dictionary = model.s.sites[obj[3]]
			Pen.dwelling(self,b.kind,obj[2],Pen.style(model.s,b),pale,obj[3])
		"plan":
			if obj[3] == focus:
				return false
			Construction.layer(self,obj[4].row,0,obj[2],pale)
		"workshop","crew":
			return obj[3] != focus
		"tree":
			if obj[5] == tree:
				return false
			Forestry.standing(self,obj,pale)
		"prop":
			if obj[3] not in ROCKS:
				return false
			Pen.rock(self,model.s,obj[5],obj[2],obj[4],frost,pale)
	return true

# Hit-test what was actually drawn. Unit tests can also exercise the
# formation geometry without attaching this layer to a particular map.
func elevated(p:Vector2) -> Vector2:
	return Lens.lift(model.s,p) if model else p

func find_person(at: Vector2) -> int:
	var nearest := -1
	var closest := 1.0
	# A carrier may pass in front of a stationary worker. Let the
	# visible body nearest the cursor win in either direction.
	var worker:=staff.find(at,true)
	if worker!=Workers.NONE:
		var offset:Vector2=(staff.projected[worker]-at-Vector2(0,17))/Vector2(9,19)
		closest=offset.length_squared()
	for index in carriers:
		for foot in lifters.get(index,[carriers[index]]):
			var delta: Vector2 = (elevated(foot)-at-Vector2(0,18)) / Vector2(10,20)
			if delta.length_squared() < closest:
				nearest = index
				closest = delta.length_squared()
	if nearest<0:
		for index in lifters:
			if elevated(carriers[index]).distance_squared_to(at+Vector2(0,15))<144*closest:
				return index
	if nearest < 0:
		for index in mules:
			var delta: Vector2 = (elevated(mules[index])-at-Vector2(0,13)) / Vector2(17,14)
			if delta.length_squared() < closest:
				nearest = index
				closest = delta.length_squared()
	return nearest

static func pace_of(person: Dictionary) -> float:
	var track:=Haul.track(person)
	return absf(person.velocity)*Errands.Way.link(track,clampi(floori(person.position-.5*person.velocity),0,track.size()-2))*1.12

# The place to draw a figure at, given where its duty has it and the pace
# of that duty in pixels per step of the town.
func follow(key: int, target: Vector2, pace: float) -> Vector2:
	if not target.is_finite():
		return target
	trail_seen[key]=true
	var place:=target
	if trail.has(key):
		var last:Vector2=trail[key]
		var step:float=target.distance_to(aims[key])
		var drift:Vector2=drifts.get(key,Vector2.ZERO)
		if step>pace*trail_step+.5:
			drift=last-target
		elif drift:
			drift=drift.move_toward(Vector2.ZERO,(pace*CATCH_UP if step>.001 else WALK)*trail_step)
		drifts[key]=drift
		place=target+drift
		if trail_step>0.:motion[key]=place-last
	aims[key]=target
	trail[key]=place
	return place

func heading(key:int, fallback:Vector2) -> Vector2:
	var step:Vector2=motion.get(key,Vector2.ZERO)
	return step.normalized() if step.length_squared()>.000001 else fallback

func draw_person(p: Vector2, person: Dictionary, direction: Vector2) -> void:
	var angle:=Pen.Face.of(direction)
	var walking: bool = person.velocity != 0 or lagging.has(person.id)
	if person.staff.size()==1 and motion.has(person.staff[0]):
		walking=motion[person.staff[0]].length_squared()>.000001
	var frame := Haul.stride(model,person,fraction)
	if lagging.has(person.id) and not person.velocity:
		frame=floori((model.s.tick+fraction)*2.)%8
	var load := Haul.outside(model.s,person)
	var carrying: bool = load!="" and not has_animal(person,model)
	var pose := Pen.Pose.LADEN if carrying else (Pen.Pose.WALK if walking else Pen.Pose.IDLE)
	var group := lifters.has(person.id)
	var at:=p
	if rigs.has(person.id):
		Pack.draw_driver(self,p,rigs[person.id])
		return
	if group or carrying or (Haul.finished(model.s,person) and Haul.lift(model.s,person,fraction,1,frame)>=8):
		Freight.team(self,model.s,fraction,person,p,direction,angle,frame,lifters.get(person.id,[p]))
		return
	Pen.shade(self,p)
	var role: int = Pen.PORTERS[person.staff[0]%Pen.PORTERS.size()]
	Pen.person(self,model.s.get("culture",0),role,angle,pose,frame,p)

func draw_flag(cell: int, pole: Vector2, culture: int, seat: int, light: float) -> void:
	var f := int(elapsed*7+cell) % 8
	Pen.mover(self,Pen.FLAGS,culture,f,pole,0.84)
	if seat>=0:Livery.on_flag(self,seat,f,pole)
	if cell%4==2:
		Pen.street_light(self,pole,light)

# A building of another town on land that nobody watches any more.
func draw_last_seen(p: Vector2, seen: Dictionary) -> void:
	if seen.get("ruined",false):
		draw_texture_rect(RUINS,Rect2(p-Vector2(91,89),Vector2(182,129)),false)
	elif seen.ready:Pen.dwelling(self,seen.kind,p,seen.culture,Color.WHITE,-1,seen)
	else:
		Construction.face_viewer(seen.work)
		Construction.site(self,seen.work,p)

func draw_house(cell: int, p: Vector2) -> void:
	var site: Dictionary = model.s.sites[cell]
	var kind: String = site.kind
	if site.get("ruined",false):
		draw_texture_rect(RUINS,Rect2(p-Vector2(91,89),Vector2(182,129)),false)
		if not site.has("cleared"):
			# The same chest as in the treasure settings, closed, at four
			# fifths of its size so that it sits among the stones.
			Pen.cache(self,Pen.CHEST_ALONE,0,p+Vector2(-15,9),.8)
			Pen.icon(self,"barrel",p+Vector2(9,8),22)
		return
	var active: bool = not site.paused and model.connected(cell)
	var walls: int = Pen.style(model.s,site)
	Pen.dwelling(self,kind,p,walls,Bathing.chill(model,cell) if active else Color("c6b8a6"),cell)
	Doors.draw(self,cell,p,kind)
	if kind=="catapult":Onager.deck(self,cell,p)
	if kind=="bath":Bathing.fire(self,cell,p)
	if site.has("captor"):
		var occupier:=Watch.enemy(model.s,site.captor)
		Pen.mover(self,Pen.FLAGS,occupier.origin,int(elapsed*7)%8,p+Vector2(-16,-42),1.25)
	if kind == "light":
		for radius in [24, 15, 9]:
			draw_circle(p + Pen.beacon(walls,Lens.side(site.facing)), radius, Color(1.0, 0.82, 0.3, 0.1 + 0.025 * sin(elapsed * 2)))
	if active:
		Hearth.chimney(self,cell,p,walls,kind)
	if not active:
		status_badge(p + Vector2(0,-55),site.paused)

# What keeps a building from work is for its own town to know.
func status_badge(badge: Vector2, paused: bool) -> void:
	if cast!=troupe[0]:return
	draw_circle(badge, 8, Color("502a28"))
	if paused:
		for dx in [-3, 1]:
			draw_rect(Rect2(badge + Vector2(dx, -4), Vector2(2, 8)), Color("ffd97c"))
	else:
		draw_rect(Rect2(badge + Vector2(-1, -5), Vector2(2, 6)), Color("ff9c6a"))
		draw_circle(badge + Vector2(0, 4), 1.4, Color("ffba78"))

func draw_wildlife() -> void:
	if season in [0,1] and fmod(elapsed,model.Calendar.DAY)<81.0 and not model.raining():
		for i in 14:
			var drift := elapsed*(.55+(i%3)*.061)+i
			var home := Lens.pos(G.at((i*3)%11-5,(i*7)%13-7))
			var p := home+Vector2(cos(drift)*37+sin(2.1*drift)*7,sin(1.59*drift)*16-15-absf(cos(4*drift))*7)
			if visible_area.has_point(p) and model.sees(Lens.pick(p)):
				Husbandry.animal(self,Husbandry.Row.BUTTERFLY+i%3,int(elapsed*30+i)%8,Lens.lift(model.s,p),.58)
	for i in 6:
		var a := fmod(elapsed * 0.074 + i * 0.29, TAU)
		var p := Vector2(408 + sin(a) * 217, 115 + cos(a) * 95 + i * 7)
		if not model.sees(Lens.pick(p)):continue
		# A few wing beats, then it glides.
		var beat := int(elapsed*27+i*13)%56
		var v := Vector2(217*cos(a),-95*sin(a))
		Husbandry.animal(self,Husbandry.FLIGHT[Husbandry.Face.of(v)],beat%8 if beat<24 else 0,p,.57 if i%2 else .72,v.x<0)
