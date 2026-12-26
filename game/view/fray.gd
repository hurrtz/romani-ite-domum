extends RefCounted

# Every fight on the island as it is seen: who waits, who fights, who falls
# and what is left lying there. The rules are core/skirmish.gd; this only
# finds the place of everybody and walks them there.
const Lens:=preload("lens.gd")
const Pen:=preload("brush.gd")
const Way:=preload("walkway.gd")
const Doors:=preload("doors.gd")
const March:=preload("march.gd")
const Duels:=preload("duels.gd")
const Fallen:=preload("fallen.gd")
const Watch:=preload("watch.gd")
const Errands:=preload("errands.gd")
const Invasion:=preload("../core/invasion.gd")
const Raid:=preload("../core/counterattack.gd")
const Party:=Invasion.Party
const Skirmish:=Invasion.Skirmish
const Downfall:=Invasion.Downfall
const Duel:=Skirmish.Duel
const Guard:=Party.Watch
const G:=Party.G
# A little faster than on the march, in lengths of a link per tick.
const PACE:=.4
# A bolt from the wall: how many ticks it flies, from how high, and where it
# hits.
const FLIGHT:=preload("../art/flight_atlas.gd")
const FLY:=2.5
# How long trodden grass shows where somebody has fallen.
const RECOVER:=900.
const WALL:=44.
const CHEST:=16.
# Whom a key means: a guard of a town, a host in a village, a raider.
enum {OURS,HOST,RAIDER}

# Everybody outdoors in a fight, where they were drawn last.
var last:={}
var clock:=-1.
# Where a gate is attacked: the building → the ground they fight on.
var alarm:={}
var island

static func seat(s:Dictionary) -> int:
	return s.get("seat",0)

# All fights of the moment. sides are those of core/skirmish.gd.
static func fights(town) -> Array:
	var list:=[]
	var s:Dictionary=town.s
	if s.get("mode")=="battle":
		var players:Array=[town]+town.rivals
		for t in players:
			for m in t.s.get("marches",[]):
				if not m.has("fight"):continue
				var enemy=Invasion.target(players,m.cell)
				if enemy==null:continue
				list.append({"flag":enemy.front(m.cell),"fight":m.fight,"post":m.cell,"home":enemy.s,"age":m.elapsed,
					"entering":m.stage=="enter","ours":t==town or enemy==town,"march":m,
					"keys":[Vector2i(OURS,seat(t.s)),Vector2i(OURS,seat(enemy.s))],
					"sides":[Skirmish.side(t,m.crew),Skirmish.side(enemy,Invasion.defence(enemy,m.cell))]})
	var party:Dictionary=s.mission
	if party.has("fight"):
		list.append({"flag":party.yard,"fight":party.fight,"post":party.cell,"home":{},"age":party.elapsed,"entering":false,"ours":true,
			"party":party,"keys":[Vector2i(OURS,seat(s)),Vector2i(HOST,party.cell)],"sides":Party.sides(town,party,s.landmarks[party.cell])})
	var raid:Dictionary=s.get("raid",{})
	if raid.has("fight"):
		list.append({"flag":town.front(raid.post),"fight":raid.fight,"post":raid.post,"home":s,"age":raid.elapsed,"entering":raid.stage=="enter",
			"ours":true,"keys":[Vector2i(RAIDER,raid.camp),Vector2i(OURS,seat(s))],"sides":Raid.sides(town,raid)})
	return list

# A point on the ground around a flag, in lengths of a link.
static func place(flag:int,at:Vector2) -> Vector2:
	return Lens.pos(flag)+Lens.project(G.lattice(at))

static func stand(flag:int,at:Vector2,side:int) -> Vector2:
	return place(flag,at)+Vector2(side*Duels.APART,0)

static func door(f:Dictionary) -> Vector2:
	return Lens.pos(f.post)+(Doors.entry(f.home,f.post) if f.home else Vector2(0,16))

# Where an attacker was at the end of the march.
static func arrival(f:Dictionary,id:int,s:Dictionary) -> Vector2:
	if f.has("march"):return March.post(f.march,f.march.crew.find(id))
	if f.has("party"):
		var column:=Party.column(f.party,s.guards[id].station)
		return Lens.pos(March.goal(column))+March.arrival(s,column,f.party.crew.find(id),false)
	return Lens.pos(f.flag)

# → the one who fights on a side and whether they have fallen by now.
static func duel_of(f:Dictionary,side:int,id:int) -> Dictionary:
	for d in f.fight.duels:
		if d["a" if side<0 else "b"]==id:return d
	return {}

func collect(on,objects:Array) -> void:
	var town=on.model
	var s:Dictionary=town.s
	var now:float=s.tick+on.fraction
	if town!=island or now<clock-.001 or now-clock>40.:last.clear()
	island=town
	clock=now
	graves(on,objects,now)
	strays(on,objects,now)
	var busy:={}
	alarm.clear()
	for f in fights(town):
		alarm[f.post]=Lens.pos(f.flag)
		if not f.ours and not town.sees(f.flag):continue
		if not on.visible_area.has_point(Lens.pos(f.flag)):continue
		scene(on,objects,f,now,busy)
	retire(on,objects,now,busy)

func scene(on,objects:Array,f:Dictionary,now:float,busy:={}) -> void:
	var gate:=door(f)
	var middle:=Lens.pos(f.flag)
	var plans:={}
	# How long ago somebody of each side has won, for those who look on.
	var cheers:=[INF,INF]
	for d in f.fight.duels:
		var plan:=Skirmish.plan(f.sides[0],f.sides[1],d)
		plans[d]=plan
		var past:float=now-d.since-Duel.deadly(plan)
		if past>=0.:cheers[int(plan.winner>0)]=minf(cheers[int(plan.winner>0)],past)
		var ground:=place(f.flag,d.at)
		objects.append([ground.y-9,"show",ground,Duels.trodden.bind(on,ground,(now-d.since-4.)/60.,d.key)])
	for side in [-1,1]:
		var who:Dictionary=f.sides[int(side>0)]
		for id in who.crew:
			var g:Dictionary=who.guards[id]
			var d:=duel_of(f,side,id)
			var spot:=Skirmish.spot_of(f.fight,side,id)
			if not d and not spot.is_finite():continue
			var target:=stand(f.flag,d.at if d else spot,side)
			var leads:bool=f.entering and side<0 and id==who.crew.front()
			if leads:target=gate
			var of:Vector2i=f.keys[int(side>0)]
			var key:=Vector3i(of.x,of.y,id)
			busy[key]=true
			var start:=Vector2.INF
			if d and now-d.since<3. and side>0 and not d.out.is_finite():start=gate
			elif f.age<3 and not f.entering:start=arrival(f,id,on.model.s) if side<0 else gate
			var walk:=step(key,target,now,start)
			walk.guard=g
			walk.origin=g.get("origin",who.s.culture)
			walk.face=Guard.identity(who.s,g)
			walk.door=gate if side>0 or f.entering else Vector2.INF
			if f.home:swing(on,f.home,f.post,walk.at,gate)
			if side<0 and f.fight.has("shot") and f.fight.shot[0]==id and now-f.fight.shot[1]<FLY:
				objects.append([walk.at.y+30,"show",walk.at,bolt.bind(on,gate-Vector2(0,WALL),walk.at-Vector2(0,CHEST),(now-f.fight.shot[1])/FLY)])
			if walk.at!=target:
				objects.append([walk.at.y+2,"show",walk.at,stride.bind(on,walk)])
			elif d:
				var plan:Dictionary=plans[d]
				objects.append([target.y,"show",target,fighter.bind(on,target,walk,plan,now-d.since,side)])
				if side>0:objects.append([target.y+20,"show",target,Duels.contact.bind(on,place(f.flag,d.at),plan,Duel.beat(plan,now-d.since),1.)])
			else:
				# They look at the duel next to them.
				var sight:=middle
				for other in f.fight.duels:
					var there:=place(f.flag,other.at)
					if sight==middle or there.distance_squared_to(target)<sight.distance_squared_to(target):sight=there
				objects.append([target.y,"show",target,idle.bind(on,target,walk,target.x>sight.x,now,cheers[int(side>0)])])

# The bolt from the wall that meets the first attacker (core/skirmish.gd).
static func bolt(on,from:Vector2,to:Vector2,u:float) -> void:
	var at:=func(k:float) -> Vector2:return from.lerp(to,k)-Vector2(0,6.*sin(PI*k))
	var tip:Vector2=at.call(u)
	var way:Vector2=tip-at.call(u-.05)
	Pen.Frames.transform(on,tip,way.angle() if way.x>0 else (-way).angle(),Vector2(1 if way.x>0 else -1,1))
	Pen.Frames.draw(on,FLIGHT,0,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

# Nobody jumps: whoever has a new place walks there.
func step(key:Vector3i,target:Vector2,now:float,start:=Vector2.INF) -> Dictionary:
	var one:Dictionary=last.get(key,{})
	if not one:
		one={"at":start if start.is_finite() else target,"tick":now,"way":Vector2.ZERO,"walked":0.}
		last[key]=one
	var gap:Vector2=target-one.at
	var length:=Vector2(gap.x,gap.y/G.SQUASH).length()/G.EDGE
	var reach:float=PACE*(now-one.tick)
	one.tick=now
	if length<=maxf(reach,.004):one.at=target
	else:
		var move:Vector2=gap*(reach/length)
		one.at+=move
		one.walked+=move.length()
		one.way=gap.normalized()
	return one

# After a fight the column forms again. → where one of them is by now.
func settle(key:Vector3i,target:Vector2,now:float) -> Vector2:
	if not last.has(key):return target
	var one:=step(key,target,now)
	if one.at==target:last.erase(key)
	return one.at

# Where somebody on the march was drawn last. A fight, or the way back,
# begins there.
func follow(key:Vector3i,at:Vector2,now:float,guard:Dictionary) -> void:
	last[key]={"at":at,"tick":now,"way":Vector2.ZERO,"walked":0.,"guard":guard,"door":Vector2.INF}

# Those who held the gate go in again, and so do those who took it.
func retire(on,objects:Array,now:float,busy:Dictionary) -> void:
	for key in last.keys():
		if busy.has(key):continue
		var one:Dictionary=last[key]
		var g:Dictionary=one.get("guard",{})
		if g.has("dead") or not g or now-one.tick>4.:
			last.erase(key)
			continue
		if g.has("away"):continue
		if not one.door.is_finite():
			last.erase(key)
			continue
		step(key,one.door,now)
		if one.at==one.door:last.erase(key)
		else:objects.append([one.at.y+2,"show",one.at,stride.bind(on,one)])

# Whether a guard is still on the way in and so not at their post.
func outdoors(s:Dictionary,g:Dictionary) -> bool:
	return g.has("outside") or last.has(Vector3i(OURS,seat(s),g.id))

static func swing(on,home:Dictionary,post:int,at:Vector2,gate:Vector2) -> void:
	var near:=1.-smoothstep(12.,34.,at.distance_to(gate))
	if near>0.:Doors.open_gate(on,post,near,home)

static func role(face:int) -> int:
	return Pen.WATCH[face%Pen.WATCH.size()]

static func stride(on,one:Dictionary) -> void:
	Watch.campaigner(on,one.at,one.origin,one.face,Guard.rank(one.guard),Pen.Face.of(one.way),floori(one.walked*8./Way.cycle(role(one.face))))

# Those who wait their turn look on, weapon in hand. Now and then somebody
# beats the blade on the shield, and all cheer when one of them has won.
const DRUM:=34
static func pastime(id:int,now:float,won:float) -> Array:
	var late:=won-1.-id%3
	if late>=0. and Duels.along("hail",late)<Duels.SHEET.COUNT.hail:return ["hail",Duels.along("hail",late)]
	var spell:=floori((now+id*37)/DRUM)
	var into:=fposmod(now+id*37,DRUM)
	if absi(hash([id,spell]))%3==0 and Duels.along("drum",into)<Duels.SHEET.COUNT.drum:return ["drum",Duels.along("drum",into)]
	return ["wait",Duels.along("wait",into)%Duels.SHEET.COUNT.wait]

static func idle(on,p:Vector2,one:Dictionary,left:bool,now:float,won:float) -> void:
	var pose:=pastime(one.guard.id,now,won)
	Pen.Frames.small(on,p.round())
	Pen.shade(on,p,1.4)
	Duels.figure(on,one.origin,one.face,int(left),pose[0],pose[1],p)
	Duels.beads(on,p,Guard.rank(one.guard))
	Pen.Frames.full(on)

static func fighter(on,p:Vector2,one:Dictionary,plan:Dictionary,age:float,side:int) -> void:
	var beat:=Duel.beat(plan,age)
	var end:=Duel.deadly(plan)
	if side!=plan.winner and age>=end:
		Fallen.draw(on,p,{"origin":one.origin,"face":one.face,"side":side,"since":0,"bones":1000000,"gone":2000000},age-end)
		return
	var foot:=p+Vector2(Duels.drift(plan,beat,side),0)
	Pen.Frames.small(on,foot.round())
	var pose:=Duels.stance(plan,beat,side)
	Pen.shade(on,foot,1.4)
	Duels.figure(on,one.origin,one.face,side,pose[0],pose[1],foot)
	Duels.beads(on,foot,Guard.rank(one.guard))
	Pen.Frames.full(on)

static func graves(on,objects:Array,now:float) -> void:
	var town=on.model
	var s:Dictionary=town.s
	# A town keeps the record of its own people who perish.
	var bodies:Array=s.get("graves",[]).duplicate()
	if s.get("mode")=="battle":
		for other in town.rivals:bodies.append_array(other.s.get("graves",[]))
	for body in bodies:
		# Whoever dropped lies where they stood, and not on the ground of a duel.
		var p:=place(body.cell,body.at) if body.has("trade") else stand(body.cell,body.at,body.side)
		if not on.visible_area.has_point(p) or not town.sees(body.cell):continue
		# Somebody has built there since.
		var cell:=G.pick(G.project(G.offset(body.cell)+G.lattice(body.at)))
		if s.sites.has(cell) or town.footprints.has(cell) or s.get("foreign",{}).get(cell,false):continue
		objects.append([p.y-4,"show",p,Fallen.draw.bind(on,p,body,now)])
		# The grass stands up again after a while.
		var left:float=1.-(now-body.since)/RECOVER
		if left>0. and not body.has("trade"):objects.append([p.y-9,"show",p,Duels.trodden.bind(on,place(body.cell,body.at),left,body.since)])

# The people of a fallen town come out of its doors one after the other and
# run, until they can only walk, and then they drop (graves).
static func strays(on,objects:Array,now:float) -> void:
	for one in on.model.s.get("strays",[]):
		if now<one.since:continue
		var u:=Downfall.along(one,now)
		var pose:=March.sample(one.path,u)
		if u<1.:pose.origin+=leave(on,one,pose.origin,u)
		if not on.visible_area.has_point(pose.origin) or not on.model.sees(Lens.pick(pose.origin)):continue
		objects.append([pose.origin.y+2,"show",pose.origin,runaway.bind(on,one,pose,u)])

# The first steps of somebody who was indoors lead from the door to the flag.
# Where the house burns already, they come from under its eaves.
static func leave(on,one:Dictionary,at:Vector2,u:float) -> Vector2:
	var cell:int=one.path[0]
	var s:Dictionary=on.model.s
	var home:={}
	for t in [on.model]+(on.model.rivals if s.get("mode")=="battle" else []):
		if t.s.sites.has(cell):home=t.s
	if not home and not s.get("burns",{}).has(cell):return Vector2.ZERO
	var flag:=Lens.pos(one.path[1])-Lens.pos(cell)
	var sill:=Doors.entry(home,cell) if home else flag*.375
	var aside:=sill*clampf(1.-u/(1.-March.CURVE),0.,1.)
	if home:swing(on,home,cell,at+aside,Lens.pos(cell)+sill)
	return aside

static func runaway(on,one:Dictionary,pose:Transform2D,u:float) -> void:
	var p:=pose.origin
	var look:=Fallen.look(one.who)
	Pen.Frames.small(on,p.round())
	Pen.Frames.draw(on,Pen.sheet(one.origin,look),Pen.body(look,Pen.Face.of(pose.x),Pen.Pose.WALK,Way.beat(one.path,u,false,Way.cycle(look))),p)
	Pen.Frames.full(on)
