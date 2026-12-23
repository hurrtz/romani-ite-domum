extends RefCounted

const Ground=preload("terrain.gd")
const Waytimes=preload("waytimes.gd")
const G=preload("grid.gd")
const Way=preload("approach.gd")
const Granite=preload("granite.gd")
const Wood=preload("woodland.gd")
const Trees=preload("forester.gd")
const Hunt=preload("hunter.gd")
const Fields=preload("fields.gd")
const Fishery=preload("fishery.gd")
const Trails=preload("trails.gd")
const TASK:={"quarry":"cutting","hunter":"hunt","lodge":"harvest","forester":"tending","farm":"farming","pier":"fishing"}
const CLOCK:={"quarry":Granite,"hunter":Hunt,"lodge":Wood,"forester":Trees,"farm":Fields,"pier":Fishery}
# Scale the last step around the place the tool meets its target.
const REACH:=Way.FOLK_SIZE
# The share of the fishing spent on the last steps to the water.
const WADE:=.12
const NOTCH:=Vector2(0,-6)

static func root(s:Dictionary,cell:int,turn:=0) -> Vector2:
	# Planting on a meadow must use the same root as the adult tree.
	var key:=posmod(hash(Vector2i(s.seed,G.seed_key(cell))),325)
	return G.pos(cell,turn)+Vector2(key%25-12,floori(key/25.)-6)

# A point of the coast lies on the waterline itself, so whoever stops there
# stands on the side of its dry ground.
static func ashore(s:Dictionary,cell:int,turn:=0) -> Vector2:
	var sum:=Vector2.ZERO
	var count:=0
	for i in 6:
		var f:=Ground.face(cell,i)
		if Ground.kind(s,f)==Ground.WATER:continue
		sum+=G.project(Ground.centre(f)-G.offset(cell),turn)
		count+=1
	# The narrower the dry ground, the further up it the sand begins.
	return sum/count*remap(count,1,6,1.,.3) if count else Vector2.ZERO

static func trim(swings:float,side:float) -> Vector2:
	# Walk along the trunk. Set both feet before swinging, then
	# return to the cut end to lift the timber.
	var pass_index:=clampi(floori(swings),0,Wood.STROKES-1)
	var reach:=[0.,22.,38.,12.]
	var along:=lerpf(reach[pass_index],reach[pass_index+1],smoothstep(0.,.49,fmod(swings,1)))
	along*=1.-smoothstep(2.78,3.,swings)
	return Vector2(side*along,along*.13-2.*smoothstep(0.,.22,swings)*(1.-smoothstep(2.78,3.,swings)))

# The same walk drives a working pose and a change of shift. Save the
# trail, never the rendered coordinates. A cancelled job may be gone or
# its animal elsewhere by the time the resident reaches the street.
static func remember(p:Dictionary,b:Dictionary) -> void:
	if not TASK.has(b.kind) or not b.has(TASK[b.kind]):return
	var job:Dictionary=b[TASK[b.kind]]
	p.outing={"trail":job.trail.duplicate()}
	if job.has("grades"):p.outing.grades=job.grades.duplicate()
	if b.kind=="hunter":
		p.outing.animal=job.animal
		if job.has("shot"):p.outing.shot=job.shot

# Everybody leaves by the door and the building's own flag and walks from
# point to point at the pace of the street. The way back ends at the
# flag: there the shift is over and the good is set down (doorstep.gd).
static func motion(s:Dictionary,kind:String,job:Dictionary,time:float,anchor:=Vector2.INF,turn:=0) -> Dictionary:
	var trail:Array=job.trail
	var door:=Way.entry(s,trail.front(),turn)
	var ends:Array=CLOCK[kind].times(job)
	var stage:int=CLOCK[kind].phase(job,time)
	var start:float=ends[stage-1] if stage else 0.
	var fraction:=clampf((time-start)/maxf(ends[stage]-start,.001),0.,1.)
	var homeward:bool=stage==ends.size()-1
	var before:=G.pos(trail[-2],turn)
	var offset:=Vector2.ZERO
	var walk:=1.
	var result:={"ends":ends,"stage":stage,"start":start,"fraction":fraction}
	var goal:Vector2
	match kind:
		"hunter":
			var side:=Hunt.direction(job,turn)
			var animal:Dictionary=s.wildlife[job.animal] if job.animal<s.wildlife.size() else {"home":trail.back()}
			var mark:=Hunt.Herd.ground(animal,trail.back(),turn)
			goal=mark+Vector2(-20*side,7)
			result.merge({"side":side,"mark":mark,"point":Hunt.stand(s,job,turn),"flight":time-ends[Hunt.Phase.TRACK],"kneel":goal})
		"quarry":
			goal=G.pos(trail.back(),turn)+Granite.stance(trail,turn)
			result.root=G.pos(trail.back(),turn)
			result.side=signf(result.root.x-goal.x)
		"farm","pier":
			# Stand on the field, or on the shore facing the fished water.
			goal=G.pos(trail.back(),turn)+Vector2(0,6)
			if kind=="pier":
				var bank:=ashore(s,trail.back(),turn)
				goal=G.pos(trail.back(),turn)+bank
				if job.has("water"):
					# Down the beach to the edge of the water picked on arrival,
					# but not into it.
					var beach:=(G.pos(job.water,turn)-goal)*.07
					if homeward:goal+=beach
					else:offset=beach*minf(1.,fraction/WADE)
			result.root=goal
			result.side=-1. if goal.x<before.x else 1.
		_:
			var tree:=root(s,trail.back(),turn) if anchor==Vector2.INF else anchor
			var side:=signf(tree.x-before.x)
			result.side=side
			result.root=tree
			if kind=="forester":goal=tree+Vector2(-13*side,2)*REACH
			else:
				goal=tree+NOTCH+(Vector2(-16*side,8)-NOTCH)*REACH
				if stage==Wood.Phase.FALL:offset=Vector2(-4*side,2)*REACH*sin(fraction*PI)
				elif stage==Wood.Phase.TRIM:offset=trim((time-start)/Wood.swing(stage),side)
	var route:PackedVector2Array
	if homeward:
		route=Way.homeward(s,trail,goal,turn)
		walk=1.-Waytimes.nearing(job,trail,fraction)
	elif kind=="hunter" and stage<Hunt.Phase.WRAP:
		var shot:int=job.get("shot",trail.size()-1)
		if stage==Hunt.Phase.PURSUIT:
			# From the shooting point to the animal it has just felled.
			route=PackedVector2Array([result.point])
			for i in range(shot+1,trail.size()-1):route.append(G.pos(trail[i],turn))
			route.append(goal)
			walk=Waytimes.part(job,trail,fraction,shot)
		else:
			route=Way.trail(s,trail.slice(0,shot+1),door,result.point,turn)
			if stage==Hunt.Phase.LEAVE:walk=Waytimes.part(job,trail,fraction,0,shot)
	else:
		route=Way.trail(s,trail,door,goal,turn)
		if not stage:walk=Waytimes.fraction(job,fraction)
	result.homeward=homeward
	result.route=route
	result.walk=walk
	result.pos=Way.along(route,walk)+offset
	return result

static func path(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	var job:Dictionary=p.outing
	var span:float=CLOCK[p.kind].times(job).back()
	var here:=motion(s,p.kind,job,p.work_at*span,Vector2.INF,turn)
	var walked:=Way.first(here.route,here.walk)
	var door:=G.pos(p.site,turn)+Way.entry(s,p.site,turn)
	if walked[0]!=door:walked.insert(0,door)
	if walked[-1]!=here.pos:walked.append(here.pos)
	return walked

static func valid(s:Dictionary,p:Dictionary) -> bool:
	if not p.has("work_at") or not p.outing is Dictionary or not TASK.has(p.get("kind")):return false
	if p.phase not in ["fetch","collect","out","back"]:return false
	if p.phase=="back" and (p.path.front()!=p.site or p.position>=Way.JOIN):return false
	var b:Dictionary=s.sites.get(p.site,{})
	if b.get("kind")!=p.kind or not b.ready or b.get("facing") not in G.STEPS:return false
	var job:Dictionary=p.outing
	if not job.get("trail") is Array or job.trail.size()<(2 if p.kind=="pier" else 3) or job.trail.front()!=p.site or job.trail[1]!=p.site+b.facing:return false
	var seen:={p.site:true}
	var limit:=Trails.HUNT+2*Hunt.STALK if p.kind=="hunter" else Trails.OUT
	if job.trail.size()-1>limit:return false
	for i in range(1,job.trail.size()):
		var tile=job.trail[i]
		if not tile is int or not s.land.has(tile) or s.sites.has(tile):return false
		if seen.has(tile) and p.kind!="hunter":return false
		if tile-job.trail[i-1] not in G.STEPS:return false
		seen[tile]=true
	if not Waytimes.valid(s,job,job.trail):return false
	var fields:=job.size()-int(job.has("grades"))
	if p.kind=="hunter":
		if job.has("shot") and (not job.shot is int or job.shot<1 or job.shot>=job.trail.size()-1):return false
		return fields==2+int(job.has("shot")) and job.get("animal") is int and job.animal>=0 and job.animal<s.wildlife.size()
	return fields==1
