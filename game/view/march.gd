extends RefCounted

const Doors = preload("doors.gd")
const G = preload("../core/grid.gd")
const Party = preload("../core/expedition.gd")
const Guard = preload("../core/garrison.gd")
const CURVE := .22
const SPACING := .5
const TRAIN_GAP := .78
const ORDER := [0,-1,1]

const POSTS := {
	"picket":[Vector2(-1,20)],
	"post":[Vector2(-13,19),Vector2(9,19)],
	"fort":[Vector2(-12,23),Vector2(12,23),Vector2(-23,-11),Vector2(23,-11)],
	"citadel":[Vector2(-12,23),Vector2(12,23),Vector2(-23,-24),Vector2(23,-24),Vector2(-38,14),Vector2(38,14),Vector2(0,-42)]
}

# The two axes are forward and across. Round just the bend so even a
# guard on the outside of a corner keeps walking through the turn.
static func sample(path: Array, distance: float, bend:=CURVE) -> Transform2D:
	var along := clampf(distance,0.0,path.size()-1)
	var corner := roundi(along)
	var p: Vector2
	var v: Vector2
	if corner > 0 and corner < path.size()-1 and absf(along-corner)<bend:
		var t := (along-corner+bend)/(2*bend)
		var b := G.pos(path[corner])
		var start := b.lerp(G.pos(path[corner-1]),bend)
		var end := b.lerp(G.pos(path[corner+1]),bend)
		var a := start.lerp(b,t)
		var c := b.lerp(end,t)
		p = a.lerp(c,t)
		v = (c-a).normalized()
	else:
		var i := mini(floori(along),path.size()-2)
		var a := G.pos(path[i])
		var b := G.pos(path[i+1])
		p = a.lerp(b,along-i)
		v = (b-a).normalized()
	return Transform2D(v,v.orthogonal(),p)

static func field(index: int, side: int, clash: float) -> Vector2:
	var row := floori(index/3.0)
	var x := side*(35.0+index%3*17.0+row*8.0-23*clash)
	return Vector2(x,34.0-index%3*6.0-row*21.0)

static func approach(m: Dictionary, arrival: bool) -> Vector2:
	var i: int = m.route.size()-1 if arrival else 1
	return (G.pos(m.route[i])-G.pos(m.route[i-1])).normalized()

static func meeting(m: Dictionary, index: int, home: bool) -> Vector2:
	match m.choice:
		"search": return Vector2(-20,11)
		"caravan": return rail(m,index)
		"offer": return Vector2(28 if index else (-28 if home else -37),26)
	return field(index,-1,0)

static func count(m: Dictionary) -> int:
	if m.choice in Party.MATCHES:
		return m.crew.size()
	if m.choice=="caravan":
		return 1+int(m.pack.mule)
	return 2 if m.stage=="back" and m.choice=="offer" else 1

# The guard and the scout leave by the same sill. Line up a caravan
# through the opening, guide first when leaving with one mule.
static func gate(s: Dictionary, m: Dictionary, index: int) -> Vector2:
	var flag := G.pos(m.route[1])-G.pos(m.route[0])
	var start := flag*.375 if s.is_empty() else Doors.entry(s,m.post)
	if m.choice=="caravan":
		return start+flag*(.58*ORDER[index])
	return start

# At the outpost leave the trader between the two mules.
static func rail(m: Dictionary, index: int) -> Vector2:
	var v := approach(m,true).sign()
	var gap: int = ORDER[index]
	return Vector2(v.x*(-10+36*gap),18+v.y*17*gap)

# Extrapolate beyond the path to accommodate a group longer than a short
# road. Blend toward the courtyard line as the centre reaches the gate.
static func train(s: Dictionary, m: Dictionary, index: int, pos: float, length: float) -> Transform2D:
	var gap: int = ORDER[index]
	var along := pos+TRAIN_GAP*gap
	var pose := sample(m.route,along,.35)
	var at_door := 1.-pos if length==1 else 1.0-smoothstep(0,1.55,pos)
	var at_host := pos if length==1 else 1.0-smoothstep(0,1.55,length-pos)
	if at_door>0:
		var first := G.pos(m.route[1])-G.pos(m.route[0])
		pose.origin += first*minf(0,along)
		pose.origin += (gate(s,m,index)-first*(gap*TRAIN_GAP))*at_door
	if at_host>0:
		var last := G.pos(m.route[-1])-G.pos(m.route[-2])
		pose.origin += last*maxf(0,along-length)
		pose.origin += (meeting(m,index,true)-last*(gap*TRAIN_GAP))*at_host
	if m.stage=="back":
		pose.x *= -1
		pose.y *= -1
	return pose

# Sample every pair independently. Late rows start later and have their
# own heading, even when the leader is already around the next corner.
static func member(s: Dictionary, m: Dictionary, index: int, alpha: float) -> Transform2D:
	var length: float = m.route.size()-1
	var home: bool = m.stage=="back"
	var pos := Party.distance(m,alpha)
	if m.choice=="caravan":
		return train(s,m,index,pos,length)
	var travel := length-pos if home else pos
	var crew: bool = m.choice in Party.MATCHES
	var row := floori(index*.5) if crew else index
	var last := floori((m.crew.size()-1)*.5) if crew else count(m)-1
	var delay := minf(SPACING,length*.13)
	var phase := clampf(travel/length*(length+delay*last)-row*delay,0,length)
	var along := length-phase if home else phase
	var exit := minf(.47,length*.23) if crew else 0.0
	var u := clampf((along-exit)/(1.-exit),0.,1.) if along<1. else along
	var pose := sample(m.route,u)
	var offset := (index%2*13.0-6.5) if crew and (index%2 or index+1<m.crew.size()) else 0.0
	var across := G.unproject(pose.x).normalized().orthogonal()
	pose.origin += G.project(across)*(offset/64.0)*smoothstep(0,.34,along)
	if home:
		pose.x *= -1
		pose.y *= -1
	var reach := minf(.98,length*.45)
	if along < 1.:
		var start := gate(s,m,index)
		if along<exit and not s.is_empty():
			var roster := Guard.roster(s,m.post)
			var slot := roster.find_custom(func(g): return g.id == m.crew[index])
			if slot>=0:
				var station: Vector2 = POSTS[s.sites[m.post].kind][slot]
				start = station.lerp(start,along/exit)
		pose.origin += start*(1.-u)
	if length-along < reach:
		var finish := G.pos(m.cell)+meeting(m,index,home)
		pose.origin = finish.lerp(pose.origin,smoothstep(0,reach,length-along))
	if phase==0 or phase==length:
		pose.x = Vector2.ZERO
	return pose
