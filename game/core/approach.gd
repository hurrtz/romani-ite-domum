extends RefCounted

const G=preload("grid.gd")
const Measurements=preload("../art/sockets.gd")
const TOWN := ["hall","lodge","saw","quarry","house","farm","mill","oven","pier","fold","loom","wharf","post","light","site","","yard",
	"hull","rig","skylark","well","brew","ranch","tanner","stable","kiln","mine","foundry","smith",
	"pan","mint","apiary","pantry","inn","market","barracks","fort","citadel","cache","outpost",
	"claypit","potter","saltern","dairy","cheese","orchard","press","kitchen",
	"forester","hunter","catapult","","saddler","joiner","fitter","glassworks",
	"sandpit","olive","oil","store","terrace","factor","picket","quartermaster","stall","court"]
const CIVIC_SLOTS := ["civic_1","civic_2"]
# The coal, gold and granite mines and the harbour came last; the rest of
# their row is free.
const PITS := ["coalpit","goldpit","granitepit","harbour","","","","","","","","","","",""]
const TYPES = TOWN + Measurements.FRONTIER + CIVIC_SLOTS + PITS

# The four corners of a plot, just inside the boundary. A route from
# the back gate to a front workbench goes round the wall of the house.
const CORNERS:=[Vector2(0,29),Vector2(-58,0),Vector2(0,-29),Vector2(58,0)]

# Finish the bend at the first street flag before forgetting a walk.
const FOLK_SIZE:=.625
const JOIN:=1.08
const HOLD:=2.2
# Yard walks keep the Settlers II street pace: one edge in EDGE_TICKS.
const DISTANCE_PER_TICK:=G.EDGE/G.EDGE_TICKS

static func ticks(s:Dictionary,cell:int,walk:PackedVector2Array,indoor:=true) -> float:
	var flag:=G.pos(cell+s.sites[cell].facing)
	return (HOLD if indoor else 0.)+(flag.distance_to(walk[0])+span(walk))/DISTANCE_PER_TICK

static func side_of(p: Vector2) -> int:
	return (0 if p.x>=0 else 1) if p.y>=0 else (3 if p.x>=0 else 2)

static func around(points: PackedVector2Array, centre: Vector2, first: int, last: int) -> void:
	var turn:=posmod(last-first,4)
	if not turn:return
	var clockwise:=turn==1
	if turn==2:
		# Walk along two edges, choosing the closer first corner.
		var a:=points[-1]-centre
		clockwise=a.distance_squared_to(CORNERS[first])<a.distance_squared_to(CORNERS[posmod(first-1,4)])
	while first!=last:
		points.append(centre+CORNERS[first if clockwise else posmod(first-1,4)])
		first=posmod(first+(1 if clockwise else -1),4)

static func span(points: PackedVector2Array) -> float:
	var length:=0.0
	for i in range(1,points.size()):
		length+=points[i-1].distance_to(points[i])
	return length

static func along(points: PackedVector2Array, ratio: float) -> Vector2:
	var left:=span(points)*clampf(ratio,0,1)
	for i in range(1,points.size()):
		var span:=points[i-1].distance_to(points[i])
		if span>0 and left<=span:
			return points[i-1].lerp(points[i],left/span)
		left-=span
	return points[-1]

# A resident on a part-finished walk retraces the same corners. The
# endpoint uses exactly the same distance and interpolation as along().
static func first(points:PackedVector2Array,ratio:float) -> PackedVector2Array:
	if ratio>=1.:return points.duplicate()
	if ratio<=0.:return points.slice(0,1)
	var left:=span(points)*ratio
	for i in range(1,points.size()):
		var length:=points[i-1].distance_to(points[i])
		if length>0. and left<=length:
			var walked:=points.slice(0,i)
			walked.append(points[i-1].lerp(points[i],left/length))
			return walked
		left-=length
	return points.duplicate()

# A finished front elevation has a measured threshold. Workers going
# to a bench, a rock face or a grove follow the same sill as a carrier.
# Each community uses just two frames for its own pair. The simulation
# retains eight distinct identifiers for names, prices and effects.
static func frame(kind:String) -> int:
	if kind in Measurements.CIVIC:return TYPES.find(CIVIC_SLOTS[0])+Measurements.CIVIC[kind]
	return TYPES.find(kind)

static func key(culture:int,kind:String) -> int:
	return culture*TYPES.size()+frame(kind)

static func reflected(culture: int, kind: String, side: int) -> bool:
	if not side:return false
	var gates: Array=Measurements.DOORS.get(key(culture,kind),[])
	var right: bool=not gates or gates[0].x>=0
	return (absi(side)==1)!=right

static func direction(culture: int, kind: String, side: int) -> Vector2:
	return Vector2(-1,1) if reflected(culture,kind,side) else Vector2.ONE

static func entry(s:Dictionary,cell:int,turn:=0,finished:=false) -> Vector2:
	var b:Dictionary=s.sites[cell]
	var face:=G.side(b.facing,turn)
	if (b.ready or finished) and face>0:
		# A captured building keeps the walls of those who built it.
		var style:int=b.get("origin",s.culture)
		var doors:Array=Measurements.DOORS.get(key(style,b.kind),[])
		if doors:
			var gate:Vector3i=doors.front()
			return Vector2(gate.x,gate.y)*direction(style,b.kind,face)
	return G.wall(face)*.375

static func landing(s:Dictionary,cell:int,turn:=0) -> Vector2:
	return G.pos(G.HOME+s.sites[cell].facing,turn)*.64

# Whoever sets a good down stands just before the middle of the flag's
# plot and reaches over to the pile.
const SHORT:=13.
static func flagside(s:Dictionary,cell:int,turn:=0) -> Vector2:
	var way:=G.pos(G.HOME+s.sites[cell].facing,turn)
	return way-way.normalized()*SHORT

# The way back from a place on the land ends at the building's flag.
static func homeward(s:Dictionary,path:Array,target:Vector2,turn:=0) -> PackedVector2Array:
	var steps:=PackedVector2Array([G.pos(path[0],turn)+flagside(s,path[0],turn)])
	for i in range(2,path.size()-1):steps.append(G.pos(path[i],turn))
	steps.append(target)
	return steps

# A walk off the road leaves by the door and the building's flag, even
# when the nearest tree or outcrop is behind the workshop.
static func trail(s:Dictionary, path:Array, start:Vector2, target:Vector2,turn:=0) -> PackedVector2Array:
	var steps:=PackedVector2Array([G.pos(path[0],turn)+start])
	for i in range(1,path.size()-1):steps.append(G.pos(path[i],turn))
	steps.append(target)
	return steps

static func through(centre:Vector2,direction:int,gate:Vector2,station:Vector2) -> PackedVector2Array:
	var points:=PackedVector2Array([centre+gate])
	if gate!=station:
		var side:=G.AXES.find(direction)
		var end:=side_of(station)
		if side!=end:
			around(points,centre,side,end)
		points.append(centre+station)
	return points
