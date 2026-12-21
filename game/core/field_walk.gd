extends RefCounted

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
const CLOCK:={"hunter":Hunt,"lodge":Wood,"forester":Trees,"farm":Fields,"pier":Fishery}
# Scale the last step around the place the tool meets its target.
const REACH:=Way.FOLK_SIZE
const NOTCH:=Vector2(0,-6)

static func root(s:Dictionary,cell:int,turn:=0) -> Vector2:
	# Planting on a meadow must use the same root as the adult tree.
	var key:=posmod(hash(Vector2i(s.seed,G.seed_key(cell))),325)
	return G.pos(cell,turn)+Vector2(key%25-12,floori(key/25.)-6)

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
	var fraction:=clampf((time-start)/maxf(ends[stage]-start,.001),0.,1.)
	var route:=PackedVector2Array()
	var offset:=Vector2.ZERO
	var walk:=1.
	var result:={"ends":ends,"stage":stage,"start":start,"fraction":fraction}
	if kind=="hunter":
		var side:=Hunt.direction(job,turn)
		var shot:int=job.get("shot",trail.size()-1)
		var animal:Dictionary=s.wildlife[job.animal] if job.animal<s.wildlife.size() else {"home":trail.back()}
		var mark:=Hunt.Herd.ground(animal,trail.back(),turn)
		var point:=Hunt.stand(s,job,turn)
		var kneel:=mark+Vector2(-20*side,7)
		var flight:float=time-ends[Hunt.Phase.TRACK]
		result.merge({"side":side,"mark":mark,"point":point,"flight":flight,"kneel":kneel})
		if stage==Hunt.Phase.STORE:
			route=PackedVector2Array([G.pos(cell,turn)+door,G.pos(cell,turn)+landing])
			walk=1.-smoothstep(.62,.95,fraction)
		elif stage>=Hunt.Phase.WRAP:
			route=Way.trail(s,trail,landing,kneel,turn)
			if stage==Hunt.Phase.HOME:walk=1.-fraction
		elif stage==Hunt.Phase.PURSUIT:
			# From the shooting point to the animal it has just felled.
			route=PackedVector2Array([point])
			for i in range(shot+1,trail.size()-1):route.append(G.pos(trail[i],turn))
			route.append(kneel)
			walk=Waytimes.part(job,trail,fraction,shot)
		else:
			route=Way.trail(s,trail.slice(0,shot+1),door,point,turn)
			if stage==Hunt.Phase.LEAVE:walk=Waytimes.part(job,trail,maxf(0.,(time-.16)/(ends[0]-.16)),0,shot)
	elif kind in ["farm","pier"]:
		# Stand on the field, or on the shore facing the fished water.
		var spot:=G.pos(trail.back(),turn)+Vector2(0,6)
		if kind=="pier" and job.has("water"):spot=spot.lerp(G.pos(job.water,turn),.3)
		var side:=signf(spot.x-G.pos(trail[-2],turn).x)
		result.side=side if side else 1.
		result.root=spot
		route=Way.trail(s,trail,door,spot,turn)
		if stage==0:walk=maxf(0.,(time-.16)/(ends[0]-.16))
		elif stage==2:walk=maxf(0.,(ends[2]-time)/(ends[2]-start))
		elif stage==3:
			route=PackedVector2Array([G.pos(cell,turn)+door,G.pos(cell,turn)+landing])
			walk=1.-smoothstep(.27,.85,fraction)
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
					route=PackedVector2Array([G.pos(cell,turn)+door,G.pos(cell,turn)+landing])
					walk=1.-clampf((fraction-.27)/.58,0.,1.)
	if stage==0 and kind!="hunter":walk=Waytimes.fraction(job,walk)
	elif kind=="forester" and stage==Trees.Phase.HOME or kind=="hunter" and stage==Hunt.Phase.HOME or kind=="lodge" and stage==Wood.Phase.HAUL or kind in ["farm","pier"] and stage==2:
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
	if p.kind=="lodge" and job.has("turns"):
		return fields==2 and job.turns is int and job.turns==Wood.turns(b.facing,job.trail[1]-p.site)
	return fields==1
