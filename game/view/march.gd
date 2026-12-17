extends RefCounted

const G = preload("../core/grid.gd")
const Party = preload("../core/expedition.gd")
const Guard = preload("../core/garrison.gd")
const CURVE := .48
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

static func distance(m: Dictionary, alpha: float) -> float:
	var along := (float(m.elapsed)+alpha)/Party.TILE_TICKS
	return m.route.size()-1-along if m.stage=="back" else along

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
		"caravan": return rail(m,index,true)
		"offer": return Vector2(28 if index else (-28 if home else -37),26)
	return field(index,-1,0)

static func count(m: Dictionary) -> int:
	if m.choice in Party.MATCHES:
		return m.crew.size()
	if m.choice=="caravan":
		return 1+int(m.pack.mule)
	return 2 if m.stage=="back" and m.choice=="offer" else 1

static func gate(m: Dictionary, index: int) -> Vector2:
	if m.choice=="caravan":
		return rail(m,index,false)
	return Vector2(-12 if index else 12,22)

# Leave the returning trader between the two mules. Mirror both lines
# into the direction of the path, including the slope through the gate.
static func rail(m: Dictionary, index: int, host: bool) -> Vector2:
	var v := approach(m,host).sign()
	var gap: int = ORDER[index]
	return Vector2(v.x*((-13 if host else 12)+37*gap),26+v.y*16*gap)

# Extrapolate beyond the path to accommodate a group longer than a short
# road. Blend toward the courtyard line as the centre reaches the gate.
static func train(m: Dictionary, index: int, pos: float, length: float) -> Transform2D:
	var gap: int = ORDER[index]
	var along := pos+TRAIN_GAP*gap
	var pose := sample(m.route,along)
	var at_door := 1.0-smoothstep(0,minf(length,1.35),pos)
	var at_host := 1.0-smoothstep(0,minf(length,1.35),length-pos)
	pose.origin += Vector2(0,14)
	if at_door>0:
		var first := approach(m,false)*G.HALF.length()
		pose.origin += first*minf(0,along)
		pose.origin += (gate(m,index)-first*(gap*TRAIN_GAP)-Vector2(0,14))*at_door
	if at_host>0:
		var last := approach(m,true)*G.HALF.length()
		pose.origin += last*maxf(0,along-length)
		pose.origin += (meeting(m,index,true)-last*(gap*TRAIN_GAP)-Vector2(0,14))*at_host
	if m.stage=="back":
		pose.x *= -1
		pose.y *= -1
	return pose

# Sample every pair independently. Late rows start later and have their
# own heading, even when the leader is already around the next corner.
static func member(s: Dictionary, m: Dictionary, index: int, alpha: float) -> Transform2D:
	var length: float = m.route.size()-1
	var home: bool = m.stage=="back"
	var pos := distance(m,alpha)
	if m.choice=="caravan":
		return train(m,index,pos,length)
	var travel := length-pos if home else pos
	var crew: bool = m.choice in Party.MATCHES
	var row := floori(index*.5) if crew else index
	var last := floori((m.crew.size()-1)*.5) if crew else count(m)-1
	var delay := minf(SPACING,length*.13)
	var phase := clampf(travel/length*(length+delay*last)-row*delay,0,length)
	var along := length-phase if home else phase
	var pose := sample(m.route,along)
	var offset := (index%2*24.0-12.0) if crew and (index%2 or index+1<m.crew.size()) else 0.0
	var across := G.unproject(pose.x).normalized().orthogonal()
	pose.origin += Vector2(0,14)+G.project(across)*(offset/64.0)
	if home:
		pose.x *= -1
		pose.y *= -1
	var reach := minf(.98,length*.45)
	if along < reach:
		var start := gate(m,index)
		if crew and not s.is_empty():
			var roster := Guard.roster(s,m.post)
			var slot := roster.find_custom(func(g): return g.id == m.crew[index])
			if slot>=0:
				start = POSTS[s.sites[m.post].kind][slot]
		pose.origin = (G.pos(m.post)+start).lerp(pose.origin,smoothstep(0,reach,along))
	if length-along < reach:
		var finish := G.pos(m.cell)+meeting(m,index,home)
		pose.origin = finish.lerp(pose.origin,smoothstep(0,reach,length-along))
	if phase==0 or phase==length:
		pose.x = Vector2.ZERO
	return pose
