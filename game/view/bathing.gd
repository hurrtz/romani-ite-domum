extends RefCounted

# What goes on at a bathhouse: the fire in its furnace, the keeper who feeds it
# or fills the pool, and the people of the neighbourhood who come to bathe.
# Everything follows from the clock of the town and the piece that is in use.
const Lens=preload("lens.gd")
const Climate=preload("../core/climate.gd")
const Approach=preload("../core/approach.gd")
const Pen=preload("brush.gd")
const Way=preload("walkway.gd")
const Doors=preload("doors.gd")
const Freight=preload("freight.gd")
const FIRE=preload("../art/bathfire_atlas.gd")
const G=Climate.G

const PLACES=Pen.Measurements.BATHS
const ROLE:=6
# Ticks to pick something up or to let go of it, as at a flag.
const LIFT:=3.
# Now and then the keeper bends down to the fire.
const TURN:=46.
const RAKE:=14.

# ---- The fire ------------------------------------------------------------

# How long the piece in use has been burning, in ticks.
static func age(s:Dictionary,b:Dictionary,alpha:float) -> float:
	return s.tick+alpha-(b.lit-Climate.BURN)

static func heated(town,b:Dictionary) -> bool:
	return town.air==Climate.Air.COLD and Climate.lit(town.s,b) and not b.closing

# It burns down towards the end of a piece and flares up with the next one.
static func blaze(town,b:Dictionary,alpha:float) -> float:
	if not heated(town,b):return 0.
	var t:=age(town.s,b,alpha)
	return lerpf(.45,1.,smoothstep(LIFT*2.,LIFT*2.+5.,t)*(1.-smoothstep(Climate.BURN*.7,Climate.BURN,t)))

static func fire(on,cell:int,p:Vector2) -> void:
	var s:Dictionary=on.model.s
	var b:Dictionary=s.sites[cell]
	var power:=blaze(on.model,b,on.fraction)
	if power<=0.:return
	var walls:int=Pen.style(s,b)
	var light:Color=on.modulate
	var flip:=Pen.reflected(walls,b.kind,Lens.side(b.facing))
	var frame:int=walls*FIRE.COLUMNS+posmod(floori(on.elapsed*9.)+cell,FIRE.COLUMNS)
	if flip:Pen.reflect(on,p)
	Pen.Frames.draw(on,FIRE,frame,p,1.,Color(power/light.r,power/light.g,power/light.b))
	if flip:Pen.Frames.transform(on,Vector2.ZERO)

# The walls of a workplace out in the cold are pale with rime, more so while
# the snow lies.
const RIME:=Color("a9c4e6")
static func chill(town,cell:int) -> Color:
	if town.air!=Climate.Air.COLD or not Climate.hardship(town,cell):return Color.WHITE
	return RIME

# ---- The keeper ----------------------------------------------------------

# The way round the building from the furnace to the door, on the ground.
static func yard(walls:int,axis:Vector2) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for p in PLACES[walls].way:points.append(p*axis)
	return points

# The round with a new piece: go for it, pick it up, bring it, let go, go back.
# → where, which way, whether walking, what is in the arms and how far down.
static func motion(way:PackedVector2Array,rest:int,from:int,to:int,good:String,t:float) -> Dictionary:
	var stay:=PackedVector2Array()
	var steps:=[[leg(way,rest,from),"",0],[stay,good,1],[leg(way,from,to),good,0],[stay,good,-1],[leg(way,to,rest),"",0]]
	var at:=way[rest]
	for step in steps:
		var line:PackedVector2Array=step[0]
		var time:float=LIFT if step[2] else Approach.span(line)/Approach.DISTANCE_PER_TICK
		if line:at=line[-1]
		if t>=time:
			t-=time
			continue
		if step[2]:return {"at":at,"good":good,"down":1.-t/time if step[2]>0 else t/time,"lifting":step[2]>0}
		var here:=Approach.along(line,t/time)
		var ahead:=Approach.along(line,minf(1.,t/time+.03))-Approach.along(line,maxf(0.,t/time-.03))
		return {"at":here,"good":step[1],"walked":Approach.span(line)*t/time,"toward":ahead}
	return {"at":way[rest],"since":t}

static func leg(way:PackedVector2Array,a:int,b:int) -> PackedVector2Array:
	var line:=way.slice(mini(a,b),maxi(a,b)+1)
	if a>b:line.reverse()
	return line

static func keep(on,cell:int,p:Vector2) -> void:
	var town=on.model
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	if not town.Assignments.ready(b) or b.closing:return
	var walls:int=Pen.style(s,b)
	var axis:=Pen.direction(walls,b.kind,Lens.side(b.facing))
	var spot:Dictionary=PLACES[walls]
	var way:=yard(walls,axis)
	var role:=Pen.dressed(b.kind,ROLE)
	var coals:Vector2=spot.fire*axis
	var act:={"at":way[spot.rest],"since":0.}
	var target:=coals
	var source:Vector2=spot.logs*axis
	if Climate.lit(s,b) and town.air:
		var t:=age(s,b,on.fraction)
		if town.air==Climate.Air.COLD:act=motion(way,spot.rest,spot.pile,spot.rest,"log",t)
		else:
			target=spot.basin*axis
			source=way[-1]
			act=motion(way,spot.rest,way.size()-1,spot.pool,"water",t)
	var foot:Vector2=p+act.at
	on.staff.place(ROLE,foot)
	if act.has("down"):
		var point:=source if act.lifting else target
		var dir:=Pen.Face.of(point-act.at if point!=act.at else Vector2(-axis.x,-1))
		var f:=roundi(4.*smoothstep(0.,1.,act.down))
		Pen.shade(on,foot)
		Freight.bring(on,s.culture,role,act.good,foot,dir,7+f if f else 0,Vector3((p+point).x,(p+point).y,smoothstep(.5,1.,act.down)))
		return
	Pen.shade(on,foot)
	if act.has("toward"):
		var dir:=Pen.Face.of(act.toward)
		var beat:=posmod(floori(act.walked*8./Way.cycle(role)),8)
		if act.good:Freight.bring(on,s.culture,role,act.good,foot,dir,beat)
		else:Pen.person(on,s.culture,role,dir,Pen.Pose.WALK,beat,foot)
		return
	var dir:=Pen.Face.of(coals-act.at)
	var pause:=fmod(act.since,TURN)
	var raking:bool=heated(town,b) and pause>TURN-RAKE
	if raking:Pen.person(on,s.culture,role,dir,Pen.Pose.STIR,posmod(floori((pause-TURN+RAKE)*8./(RAKE*.5)),8),foot)
	else:Pen.person(on,s.culture,role,dir,Pen.Pose.IDLE,posmod(floori(on.elapsed*2.6)+cell,8),foot)

# ---- The bathers ---------------------------------------------------------

# Somebody sets out every so many ticks, stays for a while and walks home.
const EVERY:=64
const STAY:=70.
const FAR:=16
# One list for each town: when its fire was first seen, and who is under way.
static var rounds:={}

static func book(s:Dictionary) -> Dictionary:
	var seat:int=s.get("seat",0)
	var known:Dictionary=rounds.get(seat,{})
	if not known or not is_same(known.sites,s.sites) or s.tick<known.tick or s.tick>known.tick+90:
		known={"sites":s.sites,"tick":s.tick,"open":{},"trips":{},"fresh":true}
		rounds[seat]=known
	return known

static func length(line:Array) -> float:
	return Way.covered(line,line.size()-1)

# From which house, and by which road.
static func trip(town,cell:int,k:int) -> Dictionary:
	var s:Dictionary=town.s
	var homes:Array=s.sites.keys().filter(func(n):
		var b:Dictionary=s.sites[n]
		return n!=cell and b.ready and not b.closing and not b.get("ruined",false) and b.kind!=Climate.KIND and G.hops(n,cell)<=Climate.reach(s,cell) and town.connected(n))
	if not homes:return {}
	homes.sort()
	var pick:=absi(hash([cell,k,s.seed]))
	var line:Array=town.route(homes[pick%homes.size()],cell)
	if line.size()<3 or line.size()>FAR:return {}
	return {"line":line,"who":Pen.PORTERS[(pick/97)%Pen.PORTERS.size()],"side":3.+pick%3}

static func collect(on,objects:Array,cell:int) -> void:
	var town=on.model
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var known:=book(s)
	known.tick=s.tick
	var open:bool=town.air!=Climate.Air.MILD and Climate.lit(s,b) and not b.closing and not b.paused
	if not open:known.open.erase(cell)
	elif not known.open.has(cell):known.open[cell]=s.tick if known.trips.has(cell) or not known.fresh else s.tick-100000
	var trips:Dictionary=known.trips.get_or_add(cell,{})
	var shift:=posmod(cell*37,EVERY)
	var now:int=floori(float(s.tick+shift)/EVERY)
	for k in range(now-4,now+1):
		var start:int=k*EVERY-shift
		if start<0 or start>s.tick:continue
		if not trips.has(k):trips[k]=trip(town,cell,k) if open and start>=known.open[cell] else {}
		var one:Dictionary=trips[k]
		if one:bather(on,objects,cell,one,s.tick+on.fraction-start)
	for k in trips.keys():
		if k<now-4:trips.erase(k)

static func bather(on,objects:Array,cell:int,one:Dictionary,t:float) -> void:
	var s:Dictionary=on.model.s
	var line:Array=one.line
	# Somebody has torn up the road or the house in the meantime.
	if not line.all(func(n):return s.roads.has(n) or s.sites.has(n)):
		one.clear()
		return
	var time:=length(line)/Approach.DISTANCE_PER_TICK
	var there:=t<time
	if not there:
		t-=time+STAY
		if t<0. or t>=time:return
	var u:=reach(line,t/time if there else 1.-t/time)
	var from:=Doors.entry(s,line[0])
	var to:=Doors.entry(s,line[-1])
	var side:float=one.side if there else -one.side
	var at:=Way.street(line,u,from,to,side)
	var stride:=Way.street(line,minf(u+.03,line.size()-1.),from,to,side)-Way.street(line,maxf(u-.03,0.),from,to,side)
	if not there:stride=-stride
	for i in [0,-1]:
		var d:float=u if not i else line.size()-1-u
		if d<1.05:Doors.open_gate(on,line[i],1.-smoothstep(.18,.8,d))
	if not on.visible_area.has_point(at):return
	objects.append([at.y+2.,"bather",at,one.who,stride,Way.beat(line,u,not there,Way.cycle(one.who))])

# The place on the street after this share of its length.
static func reach(line:Array,share:float) -> float:
	var left:=length(line)*share
	for i in line.size()-1:
		var step:=Way.link(line,i)
		if left<=step:return i+left/step
		left-=step
	return line.size()-1.

static func draw(on,obj:Array) -> void:
	Pen.shade(on,obj[2])
	Pen.person(on,on.model.s.culture,obj[3],Pen.Face.of(obj[4]),Pen.Pose.WALK,obj[5],obj[2])
