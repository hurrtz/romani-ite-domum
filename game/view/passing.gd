extends RefCounted

const Errands=preload("errands.gd")
const ROOM:=Vector2(18.,31.)
const PASS:=Vector2(13.,24.)

# Always resolve contacts in resident order, even while someone changes
# roles. Move each team and its load together. Leave waiting feet fixed.
static func separate(a: Dictionary,b: Dictionary) -> void:
	var one: Dictionary=a.group
	var two: Dictionary=b.group
	var diff: Vector2=(a.pos-b.pos+one.by-two.by)/ROOM
	var d:=diff.length_squared()
	if d>=1.0: return
	var apart:=diff.normalized() if d>.000001 else Vector2.RIGHT
	var share: float=maxf(.08,one.gather+two.gather)
	var by: Vector2=apart*ROOM*(1.-sqrt(d))*a.weight*b.weight/share
	one.by+=by*one.gather
	two.by-=by*two.gather

static func bodies(places: Dictionary,s: Dictionary,alpha: float) -> Array:
	var result:=[]
	var active:={}
	for id in places:
		var team: Dictionary=places[id]
		var lane: Dictionary=s.carriers[id]
		team.by=Vector2.ZERO
		team.arc=Vector2.ZERO
		for i in lane.staff.size():
			active[lane.staff[i]]={"pos":team.feet[i],"group":team,"weight":lerpf(.65,1.,team.gather)}
		if lane.mule:
			active[-1-lane.pack]={"pos":team.animal,"group":team,"weight":lerpf(.65,1.,team.gather)}
	var fixed:={"by":Vector2.ZERO,"gather":0.0}
	for p in s.people.values()+s.mules:
		var animal: bool=p.home==Errands.G.HOME
		if not animal and p.duty!="flag": continue
		var id: int=-1-p.id if animal else p.id
		if active.has(id):
			result.append(active[id])
			continue
		if p.phase=="idle": continue
		# Fade in along the route from a home. A departure or a return at
		# the far end of the island should not shift the nearby teams.
		var weight:=1.
		if p.path and p.phase!="post":
			var along:=Errands.Residents.distance(s,p,alpha,1.7 if animal else Errands.Residents.PACE)
			weight=smoothstep(0,.8,along if p.phase=="out" else p.path.size()-1-along)
		if weight>0.:
			result.append({"pos":Errands.locate(s,p,alpha),"group":fixed,"weight":weight*.65})
	return result

static func clear_path(places: Dictionary,s: Dictionary,alpha: float) -> void:
	if not places: return
	var bodies:=bodies(places,s,alpha)
	var pairs:=[]
	var meeting:=[]
	# The contact radius is 48 pixels. A body can only touch its own
	# 64-pixel strip or either neighbour. File bodies in all three in
	# resident order so nearby pairs resolve in exactly the same order.
	var strips:={}
	for a in bodies:
		var point: Vector2=a.pos
		var strip:=floori(point.x/64.)
		for b in strips.get(strip,[]):
			if point.distance_squared_to(b.pos)>2304 or is_same(a.group,b.group): continue
			if a.group.gather+b.group.gather>0:
				var pair:=[a,b]
				pairs.append(pair)
				if a.group.gather>0 and b.group.gather>0: meeting.append(pair)
		for index in range(strip-1,strip+2):
			if not strips.has(index): strips[index]=[]
			strips[index].append(a)
	for k in 4:
		for pair in pairs: separate(pair[0],pair[1])
	# Resolve once at each end of a step. Re-solving on every draw would
	# reverse a sidestep as soon as the centre lines crossed.
	for p in places.values():
		p.by=p.by.limit_length(14.)
	# Do not let a waiting bystander push one moving crew into another
	# while the teams are converging on the same handoff.
	for k in 5:
		for pair in meeting:
			separate(pair[0],pair[1])
			for body in pair:body.group.by=body.group.by.limit_length(16.)
	# A person approaching between two waiting feet can get stuck
	# even after several passes. Step out of the gap sideways.
	for pair in pairs:
		var a:Dictionary=pair[0]
		var b:Dictionary=pair[1]
		var diff:Vector2=a.pos+a.group.by-b.pos-b.group.by
		if absf(diff.x)>=8. or absf(diff.y)>=16.:continue
		var point:=a if a.group.gather>b.group.gather else b
		var crew:Dictionary=point.group
		var best:Vector2=crew.by
		var score:=space(pairs,crew,best)
		for i in 12:
			if score>=1.:break
			var shift:=Vector2.from_angle(PI*i/6.)*minf(16.,crew.gather*24.)
			var test:=space(pairs,crew,shift)
			if test>score:
				best=shift
				score=test
		crew.by=best

static func space(pairs: Array, team: Dictionary, offset: Vector2) -> float:
	var result:=1.
	for pair in pairs:
		var a: Dictionary=pair[0]
		var b: Dictionary=pair[1]
		if is_same(a.group,team):
			result=minf(result,((a.pos+offset-b.pos-b.group.by)/PASS).length_squared())
		elif is_same(b.group,team):
			result=minf(result,((b.pos+offset-a.pos-a.group.by)/PASS).length_squared())
	return result

# A correction for one pair of feet can send a second pair through
# each other. Find the smallest shared bend that clears the whole party,
# including any animal and both ends of a heavy load.
static func arc_weight(t:float) -> float:
	# Leave and rejoin the straight line gently, keeping the full
	# shoulder width while the two crews are beside each other.
	var edge:=1.-2.*t
	return sin(PI*t)*(1.-.2*edge*edge*edge*edge)

static func clearance(paths: Array, bend: Vector2, cutoff: float) -> float:
	var result:=1.
	for span in paths:
		var u: Vector2=span[0]
		var step: Vector2=span[1]
		for k in range(1,16):
			var t:=k*.0625
			var gap:Vector2=u+step*t+(bend+span[2])*arc_weight(t)
			var distance:=maxf(absf(gap.x),absf(gap.y))
			if distance<result:
				result=distance
				if result<=cutoff:return result
	return result

static func round_corner(first: Dictionary,last: Dictionary,other: Dictionary,finish: Dictionary, centre:Dictionary, across:Dictionary) -> void:
	var a: Array=first.feet.duplicate()
	var b: Array=last.feet.duplicate()
	var c: Array=other.feet.duplicate()
	var d: Array=finish.feet.duplicate()
	var e: Array=centre.feet.duplicate()
	var f: Array=across.feet.duplicate()
	if first.animal.is_finite():
		a.append(first.animal)
		b.append(last.animal)
		e.append(centre.animal)
	if other.animal.is_finite():
		c.append(other.animal)
		d.append(finish.animal)
		f.append(across.animal)
	var paths:=[]
	var original:Vector2=(first.arc-other.arc)/PASS
	var clear:=true
	for i in a.size():
		for j in c.size():
			var u: Vector2=(a[i]-c[j]+first.by-other.by)/PASS
			var v: Vector2=(b[i]-d[j]+last.by-finish.by)/PASS
			if u.distance_squared_to(v)<.001:continue
			var delta:=v-u
			var t:=clampf(-u.dot(delta)/delta.length_squared(),.1,.9)
			var bias:Vector2=(e[i]-f[j]-(a[i]-c[j]+b[i]-d[j])*.5)/PASS
			if (u.lerp(v,t)+(original+bias)*arc_weight(t)).length_squared()<1.:clear=false
			paths.append([u,delta,bias])
	if clear:return
	var score:=clearance(paths,original,0.)
	var move:=Vector2.ZERO
	for width in [3.,5.,7.,8.]:
		if score>=1.:break
		for i in 24:
			var by:=Vector2.from_angle(PI*i/12.)*float(width)
			var bend:Vector2=((first.arc+by).limit_length(8.)-(other.arc-by).limit_length(8.))/PASS
			var r:=clearance(paths,bend,score)
			if r>score:
				score=r
				move=by
				if score>=1.:break
	first.arc=(first.arc+move).limit_length(8.)
	other.arc=(other.arc-move).limit_length(8.)

static func curves(start: Dictionary,end: Dictionary,mid:Dictionary) -> void:
	var team:=start.keys()
	for i in team.size():
		var a: int=team[i]
		for j in i:
			var b: int=team[j]
			if start[a].centre.distance_squared_to(start[b].centre)<9216:
				round_corner(start[a],end[a],start[b],end[b],mid[a],mid[b])

static func apply(places: Dictionary, start: Dictionary, end: Dictionary, alpha: float) -> void:
	for id in places:
		var team: Dictionary=places[id]
		var by: Vector2=start[id].by.lerp(end[id].by,alpha)+start[id].arc*arc_weight(alpha)
		team.centre+=by
		for i in team.feet.size(): team.feet[i]+=by
		if team.animal.is_finite(): team.animal+=by
