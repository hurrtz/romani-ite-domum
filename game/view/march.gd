extends RefCounted

const Lens=preload("lens.gd")

const Doors = preload("doors.gd")
const G = preload("../core/grid.gd")
const Party = preload("../core/expedition.gd")
const SMALL := preload("../core/approach.gd").FOLK_SIZE
const CURVE := .22
const SPACING := .64
const TRAIN_GAP := .68
const YARD_BLEND := 1.75
const ORDER := [0,-1,1]

# The two axes are forward and across. Round just the bend so even a
# guard on the outside of a corner keeps walking through the turn.
static func sample(path: Array, distance: float, bend:=CURVE,unit:=true) -> Transform2D:
	var along := clampf(distance,0.0,path.size()-1)
	var corner := roundi(along)
	var p: Vector2
	var v: Vector2
	if corner > 0 and corner < path.size()-1 and absf(along-corner)<bend:
		var t := (along-corner+bend)/(2*bend)
		var b := Lens.pos(path[corner])
		var start := b.lerp(Lens.pos(path[corner-1]),bend)
		var end := b.lerp(Lens.pos(path[corner+1]),bend)
		var a := start.lerp(b,t)
		var c := b.lerp(end,t)
		p = a.lerp(c,t)
		v = (c-a)/bend
	else:
		var i := mini(floori(along),path.size()-2)
		var a := Lens.pos(path[i])
		var b := Lens.pos(path[i+1])
		p = a.lerp(b,along-i)
		v = b-a
	if unit:v=v.normalized()
	return Transform2D(v,v.orthogonal(),p)

static func field(index: int, side: int, clash: float) -> Vector2:
	var row := floori(index/3.0)
	var x := side*(35.0+index%3*17.0+row*8.0-23*clash)
	return Vector2(x,34.0-index%3*6.0-row*21.0)

static func approach(m: Dictionary, arrival: bool) -> Vector2:
	var i: int = m.route.size()-1 if arrival else 1
	return (Lens.pos(m.route[i])-Lens.pos(m.route[i-1])).normalized()

# The digger stands before the left end of the cairn, a spade away.
const DIG:=Vector2(-37,5)

# Where a member stands at the meeting, from the place itself. The scenes
# around it are drawn small in one plane.
static func arrival(s: Dictionary, m: Dictionary, index: int, home: bool) -> Vector2:
	if Party.Cairn.covers(s,m.cell):return DIG*SMALL
	return meeting(m,index,home)*SMALL

# An army halts before the place it is sent against.
static func goal(m: Dictionary) -> int:
	return m.route.back() if m.choice=="battle" else m.cell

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
	var flag := Lens.pos(m.route[1])-Lens.pos(m.route[0])
	var start := Doors.entry(s,m.post) if s.get("sites",{}).has(m.post) else flag*.375
	if m.choice=="caravan":
		return start+flag*(.58*ORDER[index])
	return start

# At the outpost leave the trader between the two mules.
static func rail(m: Dictionary, index: int) -> Vector2:
	var v := approach(m,true)
	var gap: int = ORDER[index]
	return Vector2(-10*v.x,18)+v*(39.*gap)

# Differentiate the gate blend along with the curve. The animal
# turns toward its final place in the file as it reaches the yard.
static func blend_speed(u:float,length:float) -> float:
	if length==1:return 1.
	var t:=u/YARD_BLEND
	return 6.*t*(1.-t)/YARD_BLEND

# Extrapolate beyond the path to accommodate a group longer than a short
# road. Blend toward the courtyard line as the centre reaches the gate.
static func train(s: Dictionary, m: Dictionary, index: int, pos: float, length: float) -> Transform2D:
	var gap: int = ORDER[index]
	var along := pos+TRAIN_GAP*gap
	var pose := sample(m.route,along,.28,false)
	var at_door := 1.-pos if length==1 else 1.0-smoothstep(0,YARD_BLEND,pos)
	var at_host := pos if length==1 else 1.0-smoothstep(0,YARD_BLEND,length-pos)
	if at_door>0:
		var first := Lens.pos(m.route[1])-Lens.pos(m.route[0])
		pose.origin += first*minf(0,along)
		var delta:=gate(s,m,index)-first*(gap*TRAIN_GAP)
		pose.origin+=delta*at_door
		pose.x-=delta*blend_speed(pos,length)
	if at_host>0:
		var last := Lens.pos(m.route[-1])-Lens.pos(m.route[-2])
		pose.origin += last*maxf(0,along-length)
		var delta:=arrival(s,m,index,true)-last*(gap*TRAIN_GAP)
		pose.origin+=delta*at_host
		pose.x+=delta*blend_speed(length-pos,length)
	pose.x=pose.x.normalized()
	pose.y=pose.x.orthogonal()
	if m.stage=="back":
		pose.x *= -1
		pose.y *= -1
	return pose

# Sample every pair independently. Late rows start later and have their
# own heading, even when the leader is already around the next corner.
static func member(s: Dictionary, m: Dictionary, index: int, alpha: float, slot:=-1) -> Transform2D:
	if slot<0:slot=index
	if m.has("columns"):
		var id:int=m.crew[index]
		m=Party.column(m,s.guards[id].station)
		index=m.crew.find(id)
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
	var exit := minf(.23+.13*(index%2),length*.23) if crew else 0.0
	var u := clampf((along-exit)/(1.-exit),0.,1.) if along<1. else along
	var pose := sample(m.route,u,.15)
	var offset := (index%2*13.0-6.5) if crew and (index%2 or index+1<m.crew.size()) else 0.0
	# Turn the file over a whole stride. The inside soldier would
	# otherwise double back on the tighter bends of a triangular road.
	var tangent:=pose.x
	var corner:=roundi(u)
	if offset and corner>0 and corner<length:
		var at:=Lens.pos(m.route[corner])
		var before:=(at-Lens.pos(m.route[corner-1])).normalized()
		var after:=(Lens.pos(m.route[corner+1])-at).normalized()
		if absf(u-corner)<.42:tangent=before.slerp(after,smoothstep(-.42,.42,u-corner))
		# The tilted view folds a sharp turn into a narrow wedge. The pair
		# swings out there: the inner soldier keeps to the middle of the
		# road, or he would walk through the inner soldier of the next row.
		var sharp:=smoothstep(.5,-.6,before.dot(after))*(1.-smoothstep(.22,.5,absf(u-corner)))
		var inside:=signf(tangent.orthogonal().dot(after-before))
		offset=lerpf(offset,offset*.77-inside*5.8,sharp)
	var across:=tangent.orthogonal()
	pose.origin += across*offset*smoothstep(0,.34,u)
	if home:
		pose.x *= -1
		pose.y *= -1
	var reach := minf(.98,length*.45)
	if along < 1.:
		pose.origin += gate(s,m,index)*(1.-u)
		# A zero cross axis reserves the member's place inside the gate.
		if crew and along<=exit:
			pose.x=Vector2.ZERO
			pose.y=Vector2.ZERO
	if length-along < reach:
		var finish := Lens.pos(goal(m))+arrival(s,m,slot,home)
		pose.origin = finish.lerp(pose.origin,smoothstep(0,reach,length-along))
	if phase==0 or phase==length:
		pose.x = Vector2.ZERO
	return pose

# The armies of the town that is on (life.gd), on their way to another town
# or home again. Every column has a road of its own and they all end at the
# flag of the building they are sent against, where each soldier has the
# place `post()` gives. What happens there is not drawn here.
static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for m in Doors.marches(s):
		if m.stage not in ["out","back"]:continue
		for post in m.columns:
			var file := column(s,m,post)
			for i in file.crew.size():
				var pose := member(s,file,i,on.fraction,m.crew.find(file.crew[i]))
				var key := Vector3i(0,s.get("seat",0),file.crew[i])
				# Between the road and the fight nobody jumps.
				if m.stage=="back":pose.origin=on.fray.settle(key,pose.origin,on.model.s.tick+on.fraction)
				elif pose.y!=Vector2.ZERO:on.fray.follow(key,pose.origin,on.model.s.tick+on.fraction,s.guards[file.crew[i]])
				if pose.y==Vector2.ZERO or not on.visible_area.has_point(pose.origin):continue
				objects.append([pose.origin.y+2,"party",pose.origin,file,pose.x,i])

# One column with those of its soldiers who are still alive.
static func column(s: Dictionary, m: Dictionary, post: int) -> Dictionary:
	var file := Party.column(m,post)
	file.choice = "battle"
	file.goal = file.route.back()
	file.crew = file.crew.filter(func(id):return not s.guards[id].has("dead"))
	return file

# Where the soldier in this place of `m.crew` stands before the enemy's gate.
static func post(m: Dictionary, slot: int) -> Vector2:
	var route: Array = m.columns.values().front().route
	return Lens.pos(route.back())+meeting({"choice":"battle"},slot,false)*SMALL
