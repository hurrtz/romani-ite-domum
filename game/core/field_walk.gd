extends RefCounted

const Waytimes=preload("waytimes.gd")
const G=preload("grid.gd")
const Way=preload("approach.gd")
const Granite=preload("granite.gd")
const Wood=preload("woodland.gd")
const Trees=preload("forester.gd")
const Hunt=preload("hunter.gd")
const TASK:={"quarry":"cutting","hunter":"hunt","lodge":"harvest","forester":"tending"}
const CLOCK:={"hunter":Hunt,"lodge":Wood,"forester":Trees}
# People are three quarters of the size their work was first laid out at.
# They stand as much closer to what they work on, so that the spade still
# meets the root and the axe the notch, six above the root.
const REACH:=.75
const NOTCH:=Vector2(0,-6)

static func root(s:Dictionary,cell:int,turn:=0) -> Vector2:
	# Planting on a meadow must use the same root as the adult tree.
	var key:=posmod(hash(Vector2i(s.seed,G.seed_key(cell))),325)
	return G.pos(cell,turn)+Vector2(key%25-12,floori(key/25.)-6)

static func trim(swings:float,side:float) -> Vector2:
	# Walk along the trunk. Set both feet before swinging, then
	# return to the near end to pick up the tow line.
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
	if b.kind=="hunter":p.outing.animal=job.animal
	if b.kind=="lodge" and job.has("turns"):p.outing.turns=job.turns

static func motion(s:Dictionary,kind:String,job:Dictionary,time:float,anchor:=Vector2.INF,turn:=0) -> Dictionary:
	var trail:Array=job.trail
	var cell:int=trail.front()
	if kind=="quarry":
		return Granite.motion(s,cell,job,Granite.phase(job,time),Granite.route(s,trail,turn),turn)
	var door:=Way.entry(s,cell,turn)
	var landing:=Way.landing(s,cell,turn)
	var ends:Array=CLOCK[kind].times(job)
	var stage:int=CLOCK[kind].phase(job,time)
	var start:float=ends[stage-1] if stage else 0.
	var fraction:=clampf((time-start)/(ends[stage]-start),0.,1.)
	var route:=PackedVector2Array()
	var offset:=Vector2.ZERO
	var walk:=1.
	var result:={"ends":ends,"stage":stage,"start":start,"fraction":fraction}
	if kind=="hunter":
		var side:=Hunt.direction(job,turn)
		var mark:=Hunt.Herd.ground(s.wildlife[job.animal],trail.back(),turn)
		var point:=Hunt.stand(s,job,turn)
		var kneel:=mark+Vector2(24*side,7)
		var flight:float=time-ends[Hunt.Phase.TRACK]
		result.merge({"side":side,"mark":mark,"point":point,"flight":flight})
		if stage==Hunt.Phase.STORE:
			route=PackedVector2Array([G.pos(cell,turn)+door,G.pos(cell,turn)+landing])
			walk=1.-smoothstep(.62,.95,fraction)
		elif stage>=Hunt.Phase.WRAP:
			route=Way.trail(s,trail,landing,kneel,turn)
			if stage==Hunt.Phase.HOME:walk=1.-fraction
		else:
			route=Way.trail(s,trail,door,point,turn)
			if stage==Hunt.Phase.LEAVE:walk=maxf(0.,(time-.16)/(ends[0]-.16))
			if stage==Hunt.Phase.PURSUIT:
				offset=(kneel-point)*smoothstep(Hunt.CHASE,1.3,flight)
	else:
		var tree:=root(s,trail.back(),turn) if anchor==Vector2.INF else anchor
		var side:=signf(tree.x-G.pos(trail[-2],turn).x)
		result.side=side
		result.root=tree
		if kind=="forester":
			route=Way.trail(s,trail,door,tree+Vector2(-13*side,2)*REACH,turn)
			if stage==Trees.Phase.LEAVE:walk=maxf(0.,(time-.16)/(ends[0]-.16))
			if stage==Trees.Phase.HOME:walk=maxf(0.,(ends.back()-time-.16)/(ends.back()-start-.16))
		else:
			var gate:=door if stage==Wood.Phase.LEAVE else landing
			route=Way.trail(s,trail,gate,tree+NOTCH+(Vector2(-16*side,8)-NOTCH)*REACH,turn)
			match stage:
				Wood.Phase.LEAVE:walk=maxf(0.,(time-.13)/(ends[0]-.13))
				Wood.Phase.FALL:offset=Vector2(-4*side,2)*REACH*sin(fraction*PI)
				Wood.Phase.TRIM:offset=trim((time-start)/Wood.swing(stage),side)
				Wood.Phase.HAUL:walk=1.-fraction
				Wood.Phase.STORE:
					result.tow=route
					route=PackedVector2Array([G.pos(cell,turn)+door,G.pos(cell,turn)+landing])
					walk=1.-clampf((fraction-.27)/.58,0.,1.)
	if stage==0:walk=Waytimes.fraction(job,walk)
	elif kind=="forester" and stage==Trees.Phase.HOME or kind=="hunter" and stage==Hunt.Phase.HOME or kind=="lodge" and stage==Wood.Phase.HAUL:
		walk=1.-Waytimes.fraction(job,1.-walk,true)
	result.route=route
	result.walk=walk
	result.pos=Way.along(route,walk)+offset
	return result

static func path(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	if p.kind=="quarry":return Granite.outing(s,p,turn)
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
	if not job.get("trail") is Array or job.trail.size()<2 or job.trail.front()!=p.site:return false
	var seen:={p.site:true}
	var radius:=Wood.Trails.RADIUS if p.kind in ["lodge","quarry"] else Trees.RADIUS
	for i in range(1,job.trail.size()):
		var tile=job.trail[i]
		if not tile is int or seen.has(tile) or not s.land.has(tile) or s.sites.has(tile):return false
		if tile-job.trail[i-1] not in G.STEPS or G.offset(p.site).distance_squared_to(G.offset(tile))>radius*radius:return false
		seen[tile]=true
	if not Waytimes.valid(s,job,job.trail):return false
	var fields:=job.size()-int(job.has("grades"))
	if p.kind=="hunter":
		return fields==2 and job.get("animal") is int and job.animal>=0 and job.animal<s.wildlife.size()
	if p.kind=="lodge" and job.has("turns"):
		return fields==2 and job.turns is int and job.turns==Wood.turns(b.facing,job.trail[1]-p.site)
	return fields==1
