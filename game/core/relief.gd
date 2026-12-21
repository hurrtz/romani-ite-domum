extends RefCounted

const G=preload("grid.gd")
const Plans=preload("blueprints.gd")
const Terrain=preload("terrain.gd")
# Heights in isometric world pixels. Rows of the lattice are 27.7 pixels
# apart and a third of a row is 9.2. Leave clearance even if both lots
# are levelled and only the centre third between their terraces remains
# sloping, so no drawn triangle folds over. The island is drawn at 0.7
# of its former size since 2026-12-21; heights keep that proportion.
const SCALE:=.7
const MAX_STEP:=9
# Mountains: RttR keeps no limit between neighbours (BQCalculator.h:95-101
# needs more than three steps to leave a flag). Below 27.7 pixels a row in
# front never rises over the row behind, so no drawn triangle folds.
const STEEP:=24
const FOOT:=8
const CLIMB:=15.
const CRAG:=8.
const SUMMIT:=160
const SUBDIVISIONS:=3
const FULL:=255
const OFFSETS:=[-G.SIDE-1,-G.SIDE,-G.SIDE+1,-1,0,1,G.SIDE-1,G.SIDE,G.SIDE+1]

static func noise(number:int,frequency:float) -> FastNoiseLite:
	var source:=FastNoiseLite.new()
	source.seed=number
	source.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency=frequency
	source.fractal_type=FastNoiseLite.FRACTAL_FBM
	source.fractal_octaves=3
	source.fractal_gain=.47
	return source

# Settlers II meadows are low waves in grass, about one height step from
# point to point, so most of them take houses. A mountain is a terrain
# (terrain.gd): its rim stays at the height of the meadow beside it, so
# the meadow is flat right up to a steep, flag-only edge, and every ring
# further inside climbs three to five steps. Keep the water's edge and
# the Hall at sea level. No trees, roads or stamps affect this pass.
static func form(s:Dictionary) -> PackedByteArray:
	var heights:=PackedByteArray()
	heights.resize(G.COUNT)
	var rough:=noise(s.seed^0x7d13,.166)
	var crag:=noise(s.seed^0x2c41,.31)
	var depth:={}
	if s.has("terrain"):depth=Terrain.depths(s,s.terrain)
	for cell in s.land:
		if G.coast(s.land,cell):continue
		var p:=G.ground(G.offset(cell))
		var d:=p.length()
		if d<=1.5:continue
		var small:=rough.get_noise_2dv(p)
		var hills:=5.+12.*smoothstep(-.46,.65,small)
		var apron:=smoothstep(3.,6.1,d) if s.get("hinterland",false) else smoothstep(1.5,6.1,d)
		var value:float=(hills+3.*small)*apron*SCALE
		var inside:int=depth.get(cell,0)
		if inside>0:value+=FOOT+(inside-1)*(CLIMB+CRAG*(.5+crag.get_noise_2dv(p)))
		heights[cell]=clampi(roundi(value),0,SUMMIT)
	# Relax the high side of every excessively steep edge. All three
	# directions of the lattice have the same length on the ground. Only
	# edges between two points on a mountain may be steep.
	var rock:={}
	if s.has("terrain"):
		for cell in s.land:
			if Terrain.touches(s,cell,Terrain.MOUNTAIN) or Terrain.touches(s,cell,Terrain.SNOW) or Terrain.touches(s,cell,Terrain.LAVA):rock[cell]=true
	var order:Array=s.land.keys()
	order.sort()
	for pass_no in 2:
		for direction in [1,-1]:
			for cell in order:
				var bound:=heights[cell]
				for back in [direction,G.SIDE*direction,(1+G.SIDE)*direction]:
					var limit:=STEEP if rock.has(cell) and rock.has(cell-back) else MAX_STEP
					bound=mini(bound,heights[cell-back]+limit)
				heights[cell]=bound
			order.reverse()
	return heights

static func flat() -> PackedByteArray:
	var soil:=PackedByteArray()
	soil.resize(9)
	soil.fill(FULL)
	return soil

# Each plot owns its nine inner samples. All neighbouring triangles
# reference the very same samples along the shared edges.
static func vertex(s:Dictionary,cell:int,k:int) -> float:
	var centre:int=s.rise[cell]
	if k==4:return centre
	var amount:int=s.earth[cell][k] if s.earth.has(cell) else 0
	if amount==FULL:return centre
	var delta:int=OFFSETS[k]
	var step:int=s.rise[cell+delta]-centre
	if k==2 or k==6:
		var dir:=1 if k==2 else -1
		step=s.rise[cell+dir]+s.rise[cell-G.SIDE*dir]-2*centre
	return centre+step*(FULL-amount)/(3.*FULL)

static func sample(s:Dictionary,i:int,j:int) -> float:
	var x:=floori((i+1)/3.)
	var y:=floori((j+1)/3.)
	if absi(x)>=G.CENTER or absi(y)>=G.CENTER:return 0.
	return vertex(s,G.HOME+x+G.SIDE*y,4+(i-x*3)+3*(j-y*3))

static func ground(s:Dictionary,p:Vector2) -> float:
	if not s.has("rise"):return 0.
	var q:=p*SUBDIVISIONS
	var x:=floori(q.x)
	var y:=floori(q.y)
	var u:=q.x-x
	var v:=q.y-y
	var top:=sample(s,x,y)
	var bottom:=sample(s,x+1,y+1)
	var third:=sample(s,x+1,y) if u>v else sample(s,x,y+1)
	return (1.-maxf(u,v))*top+minf(u,v)*bottom+absf(u-v)*third

static func lift(s:Dictionary,flat_point:Vector2,turn:=0) -> Vector2:
	if not flat_point.is_finite():return flat_point
	return flat_point-Vector2(0,ground(s,G.unproject(flat_point,turn)))

static func pos(s:Dictionary,cell:int,turn:=0) -> Vector2:
	return G.pos(cell,turn)-Vector2(0,s.rise[cell]) if s.has("rise") and cell>=0 and cell<G.COUNT else G.pos(cell,turn)

# A vertical ray never leaves one map diagonal. The slope limit makes
# the projected mesh strictly increasing along it, even between terraces.
static func flatten(s:Dictionary,screen:Vector2,turn:=0) -> Vector2:
	if not s.has("rise") or not screen.is_finite():return screen
	if is_zero_approx(ground(s,G.unproject(screen,turn))):return screen
	var minimum:=screen.y
	var maximum:=minimum+SUMMIT
	for i in 17:
		var y:float=(minimum+maximum)*.5
		var at:=Vector2(screen.x,y)
		var distance:=lift(s,at,turn).y-screen.y
		if absf(distance)<.0005:return at
		if distance>0.:maximum=y
		else:minimum=y
	return Vector2(screen.x,(minimum+maximum)*.5)

# The same passes guide the shoveller and apportion their work across
# the footprint. Work reaches the nearest ground first, on tool contact.
static func stroke(index:int,count:int) -> Vector2:
	var lanes:=1 if count<=4 else 2
	var plates:=ceili(count/float(lanes))
	var back:=index<plates
	var span:=plates if back else count-plates
	var k:=index if back else index-plates
	var ratio:=float(k)/maxi(1,span-1)
	var half:=24. if lanes==1 else 28.
	var shift:=0 if lanes==1 else (-8 if back else 8)
	return Vector2((ratio*2-1)*half*(1 if back else -1),shift).round()

# The surveyor walks between dig points, then returns to the crew
# meeting place. Reserve the walking time before dividing up shovel work.
const MEETING:=Vector2(-26,23)
const STRIDE:=72.
static var rounds:={}

static func circuit(count:int) -> Array:
	if rounds.has(count):return rounds[count]
	var feet:=PackedVector2Array([MEETING])
	for i in count:
		var flip:=count>4 and 2*i>=count
		feet.append(stroke(i,count)+Vector2(14 if flip else -14,0))
	feet.append(MEETING)
	var travel:=0.
	for i in count+1:travel+=feet[i].distance_to(feet[i+1])/STRIDE
	var work:=(count-travel)/count
	assert(work>.25)
	var t:=0.
	var steps:=[]
	for i in count+1:
		var a:=feet[i]
		var b:=feet[i+1]
		var arrive:=t+a.distance_to(b)/STRIDE
		var finish:=arrive+work if i<count else arrive
		steps.append({"a":a,"b":b,"start":t,"arrive":arrive,"finish":finish,
			"strike":arrive+work*.44,"flip":count>4 and 2*i>=count})
		t=finish
	rounds[count]=steps
	return steps

static func surveyor(count:int,time:float) -> Dictionary:
	for step in circuit(count):
		if time<step.arrive:
			return {"foot":step.a.move_toward(step.b,(time-step.start)*STRIDE),"direction":step.b-step.a,"frame":-1}
		if time<step.finish:
			var phase:=inverse_lerp(step.arrive,step.finish,time)
			return {"foot":step.b,"direction":Vector2.ZERO,"frame":int(phase*16)+(16 if step.flip else 0)}
	return {"foot":MEETING,"direction":Vector2.ZERO,"frame":0}

static func grade(s:Dictionary,cell:int,count:int,elapsed:float) -> void:
	if elapsed>=count:
		s.earth[cell]=flat()
		return
	var soil:PackedByteArray=s.earth.get(cell,PackedByteArray())
	if soil.is_empty():soil.resize(9)
	var worked:=0
	var steps:=circuit(count)
	for k in 9:
		var at:=G.project(G.offset(G.HOME+OFFSETS[k])/3.)
		var share:=0.
		var total:=0.
		for i in count:
			var d:=(at-stroke(i,count))*Vector2(1.,1.75)
			var weight:=1./pow(1.+d.length_squared()/264.,2)
			total+=weight
			var step:Dictionary=steps[i]
			share+=weight*smoothstep(.26,.63,inverse_lerp(step.arrive,step.finish,elapsed))
		soil[k]=maxi(soil[k],roundi(FULL*share/total))
		worked+=soil[k]
	if worked:s.earth[cell]=soil

static func start(s:Dictionary) -> void:
	s.rise=form(s)
	s.earth={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.ready:s.earth[cell]=flat()
		elif Plans.PLANS.has(b.kind):grade(s,cell,Plans.grade(b.kind),b.progress)

static func valid(s:Dictionary) -> bool:
	if s.has("hinterland") and not s.hinterland is bool:return false
	if not s.get("earth") is Dictionary or not s.get("rise") is PackedByteArray:return false
	if s.rise.size()!=G.COUNT or s.rise!=form(s):return false
	for cell in s.earth:
		if not cell is int or not s.land.has(cell):return false
		var soil=s.earth[cell]
		if not soil is PackedByteArray or soil.size()!=9:return false
	return true
