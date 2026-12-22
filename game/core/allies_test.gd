extends SceneTree

const Town=preload("voyage.gd")
const Allies=Town.Allies
const Atlas=Town.Landmarks
const Watch=Town.Garrison
const G=Town.G
const Disk=preload("../storage/saves.gd")
var town

func _init() -> void:
	var seen:={}
	for culture in 5:
		for cell in join([144,20,24][culture%3],"battle" if culture%2 else "offer",culture):
			seen[town.s.landmarks[cell].id]=true
	assert(seen.size()==5,str(seen.keys()))
	trade()
	print("PASS villages fly the flag, hold land, bring their goods and send recruits")
	quit()

func save() -> Dictionary:
	return {"version":Disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func meet(cell:int,choice:String) -> void:
	var e:Dictionary=town.s.landmarks[cell]
	e.found=town.s.tick
	e.resolved=town.s.tick
	e.hall=G.HOME
	e.choice=choice

# Every village claims a barracks' worth of land and raises a flag, or
# waits for clear ground without breaking anything.
func join(world:int,choice:String,culture:int) -> Array:
	town=Town.new()
	town.begin(world,"village",culture)
	var before:int=town.territory.size()
	var places:Array=town.s.landmarks.keys().filter(func(cell):return town.s.landmarks[cell].id>=Atlas.CULTURE)
	assert(places.size()==3)
	assert(Allies.villages(town.s).is_empty())
	for cell in places:
		for d in G.STEPS:
			if town.s.land.has(cell+d):assert(town.Lots.capacity(town.s,cell+d)==0,"Buildings leave a village its room")
	# Two of them: the third would unite the shores.
	places.resize(2)
	for cell in places:meet(cell,choice)
	town.reindex()
	assert(town.territory.size()>before+60)
	for cell in places:
		for n in G.within(cell,Allies.REACH):
			if town.s.land.has(n):assert(town.territory.has(n) and town.sees(n))
	for i in 12:town.advance()
	for cell in places:
		var e:Dictionary=town.s.landmarks[cell]
		assert(e.has("facing"),"No flag at %s on island %d"%[Atlas.NAMES[e.id],world])
		var flag:int=cell+e.facing
		assert(town.s.markers.has(flag) and town.s.roads.has(flag) and town.entrances.has(flag))
		assert(town.can_build(flag,"well",false)!="")
		assert(not e.has("craft") and Allies.status(town,cell).begins_with("Lay a road"))
	assert(Disk.new().valid(save()))
	var bad:=save()
	bad.state.landmarks[places[0]].facing=7
	assert(not Disk.new().valid(bad))
	bad=save()
	bad.state.landmarks[places[0]].craft=Allies.PACE+1
	assert(not Disk.new().valid(bad))
	return places

# A road from the flag to the Hall, with flags as close as they may stand.
func connect_village(cell:int) -> bool:
	var flag:int=cell+town.s.landmarks[cell].facing
	var line:Array=town.plan_road(flag,town.front(G.HOME))
	if line.is_empty() or town.pave(flag,town.front(G.HOME))!="":return false
	for i in range(2,line.size()-1,2):town.add_flag(line[i])
	assert(Allies.linked(town,cell))
	return true

func trade() -> void:
	var done:={}
	for world in [144,20,24,17]:
		var culture:int=2 if world==20 else 0
		town=Town.new()
		town.begin(world,"village",culture)
		for cell in town.s.landmarks.keys():
			var id:int=town.s.landmarks[cell].id
			if id<Atlas.CULTURE or done.has(id):continue
			town=Town.new()
			town.begin(world,"village",culture)
			meet(cell,"battle")
			town.reindex()
			for i in 6:town.advance()
			if not connect_village(cell):continue
			done[id]=true
			run(cell)
	print("Traded with ",done.keys().map(func(id):return Atlas.NAMES[id]))
	assert(done.size()==5)

func run(cell:int) -> void:
	var e:Dictionary=town.s.landmarks[cell]
	var goods:Array=Allies.GOODS[Allies.people(e)]
	var had:={}
	for good in goods:had[good]=town.s.made.get(good,0)
	var guards:int=town.s.guards.size()
	var walked:=false
	var laid:=false
	var checked:=0
	for i in Allies.LEVY+400:
		town.advance()
		if e.has("errand"):
			walked=walked or (e.errand.leg==Allies.Leg.OUT and e.errand.step>0)
			laid=laid or e.errand.lay>0
			if checked<40:
				checked+=1
				assert(Disk.new().valid(save()),str(e))
			var pose:=Allies.motion(cell,e,.5)
			assert(pose.pos.is_finite() and pose.walk>=0. and pose.walk<=1.)
	assert(walked and laid and e.sent>=5,str(e))
	assert(Disk.new().valid(save()))
	var sum:=0
	for good in goods:
		assert(town.s.made.get(good,0)>had[good],good)
		sum+=town.s.made[good]-had[good]
	assert(sum>=e.sent)
	# What a village brings reaches the warehouses like any other good.
	var under_way:=0
	for q in town.s.freight.values():
		if q.from==cell:under_way+=1
	assert(under_way<e.sent,"Nothing from %s arrived"%Atlas.NAMES[e.id])
	# A village won in battle sends a recruit, who walks to the Hall.
	assert(e.recruits==1 and town.s.guards.size()==guards+1)
	var recruit:Dictionary=town.s.guards.back()
	assert(recruit.origin==Allies.people(e) and recruit.levy==1)
	var copy:=Town.new()
	copy.restore(save().state)
	for i in 900:
		town.advance()
		copy.advance()
	assert(copy.s==town.s)
	assert(recruit.path.is_empty() or recruit.station!=G.HOME)
	# Pulling up the flag stops the goods, a new one starts them again.
	var flag:int=cell+e.facing
	assert(town.remove_road(flag)=="")
	for i in 700:town.advance()
	assert(not town.s.markers.has(flag) and Disk.new().valid(save()))
	var sent:int=e.sent
	for i in Allies.PACE*2:town.advance()
	assert(e.sent==sent)
	assert(town.add_flag(flag)=="")
