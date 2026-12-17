extends RefCounted

const Errands=preload("errands.gd")
const ROOM:=Vector2(15.,26.)
const PASS:=Vector2(11.,21.)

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
			active[lane.staff[i]]={"pos":team.feet[i],"group":team,"weight":1.}
		if lane.mule:
			active[-1-lane.pack]={"pos":team.animal,"group":team,"weight":1.}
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
			result.append({"pos":Errands.locate(s,p,alpha),"group":fixed,"weight":weight})
	return result

static func clear_path(places: Dictionary,s: Dictionary,alpha: float) -> void:
	if not places: return
	var bodies:=bodies(places,s,alpha)
	var pairs:=[]
	for i in bodies.size():
		var a: Dictionary=bodies[i]
		for j in i:
			var b: Dictionary=bodies[j]
			if a.pos.distance_squared_to(b.pos)>2304 or is_same(a.group,b.group): continue
			if a.group.gather+b.group.gather>0: pairs.append([a,b])
	for k in 3:
		for pair in pairs: separate(pair[0],pair[1])
	# Resolve once at each end of a step. Re-solving on every draw would
	# reverse a sidestep as soon as the centre lines crossed.
	for p in places.values():
		p.by=p.by.limit_length(16.)

# Two crews can be clear at both ends yet cross in the middle. Bend
# their paths around the closest approach without moving either endpoint.
static func round_corner(first: Dictionary,last: Dictionary,other: Dictionary,finish: Dictionary) -> void:
	var a: Array=first.feet.duplicate()
	var b: Array=last.feet.duplicate()
	var c: Array=other.feet.duplicate()
	var d: Array=finish.feet.duplicate()
	if first.animal.is_finite():
		a.append(first.animal)
		b.append(last.animal)
	if other.animal.is_finite():
		c.append(other.animal)
		d.append(finish.animal)
	for i in a.size():
		for j in c.size():
			var u: Vector2=(a[i]-c[j]+first.by-other.by)/PASS
			var v: Vector2=(b[i]-d[j]+last.by-finish.by)/PASS
			var delta:=v-u
			if delta.length_squared()<.001: continue
			var t:=clampf(-u.dot(delta)/delta.length_squared(),.18,.82)
			var ease:=4.*t*(1.-t)
			var gap: Vector2=u.lerp(v,t)+(first.arc-other.arc)*ease/PASS
			var length:=gap.length()
			if length>=1.: continue
			var normal:=gap.normalized() if length>.001 else delta.orthogonal().normalized()
			var by:=normal*PASS*(1.-length)*.5/ease
			first.arc=(first.arc+by).limit_length(10.)
			other.arc=(other.arc-by).limit_length(10.)

static func curves(start: Dictionary,end: Dictionary) -> void:
	var team:=start.keys()
	for i in team.size():
		var a: int=team[i]
		for j in i:
			var b: int=team[j]
			if start[a].centre.distance_squared_to(start[b].centre)<9216:
				round_corner(start[a],end[a],start[b],end[b])

static func apply(places: Dictionary, start: Dictionary, end: Dictionary, alpha: float) -> void:
	for id in places:
		var team: Dictionary=places[id]
		var by: Vector2=start[id].by.lerp(end[id].by,alpha)+start[id].arc*4.0*alpha*(1.0-alpha)
		team.centre+=by
		for i in team.feet.size(): team.feet[i]+=by
		if team.animal.is_finite(): team.animal+=by
