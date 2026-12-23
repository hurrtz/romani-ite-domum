extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const T=preload("terrain.gd")

# Six triangles meet at a point; triangle i lies between the edges
# FAN[i-1] and FAN[i].
func faces() -> void:
	var cell:=G.at(3,-2)
	var seen:={}
	for i in 6:
		var f:=T.face(cell,i)
		assert(not seen.has(f))
		seen[f]=true
		var corners:=T.corners(f)
		assert(corners.has(cell) and corners.has(cell+G.FAN[posmod(i-1,6)]) and corners.has(cell+G.FAN[i]),str([i,corners]))
		var middle:=(G.offset(cell)+G.offset(cell+G.FAN[posmod(i-1,6)])+G.offset(cell+G.FAN[i]))/3.
		assert(T.centre(f).is_equal_approx(middle))
	print("PASS six faces around a point in fan order")

# RttR TerrainDesc (Greenland) and PathConditionHuman.
func rules() -> void:
	var s:={"land":{},"terrain":PackedByteArray()}
	s.terrain.resize(2*G.COUNT)
	for n in G.near(G.HOME,4.):s.land[n]=""
	for f in s.terrain.size():s.terrain[f]=T.MEADOW
	var c:=G.HOME
	assert(T.quality(s,c)==T.Point.BUILD and T.passable(s,c))
	for code in [T.MOUNTAIN,T.DESERT,T.SWAMP,T.WATER]:
		s.terrain[T.face(c,0)]=code
		assert(T.quality(s,c)==T.Point.FLAG and T.passable(s,c),T.NAMES[code])
		s.terrain[T.face(c,0)]=T.MEADOW
	for code in [T.LAVA,T.SNOW]:
		s.terrain[T.face(c,3)]=code
		assert(T.quality(s,c)==T.Point.NOTHING and not T.passable(s,c))
		# The edge beside a dangerous triangle is closed, the others open.
		assert(not T.crossing(s,c,c+G.FAN[2]) and not T.crossing(s,c,c+G.FAN[3]))
		assert(T.crossing(s,c+G.FAN[0],c+G.FAN[1]))
		s.terrain[T.face(c,3)]=T.MEADOW
	for i in 6:s.terrain[T.face(c,i)]=T.MOUNTAIN
	assert(T.quality(s,c)==T.Point.MINE and T.mountain(s,c))
	for i in 6:s.terrain[T.face(c,i)]=T.SWAMP
	assert(T.quality(s,c)==T.Point.NOTHING and not T.walkable(s).has(c))
	# Two swamp triangles close their shared edge; one swamp beside meadow
	# leaves it open.
	assert(not T.crossing(s,c,c+G.FAN[2]))
	assert(T.crossing(s,c+G.FAN[2],c+G.FAN[2]+G.FAN[2]))
	print("PASS meadow, mountain, desert, swamp, lava and snow follow the Settlers II table")

# Every passable point of a new island can be reached on foot from the
# Hall; the open heart and the first claim stay clear.
func islands() -> void:
	var sim:=Town.new()
	var options:=Town.Options.STANDARD.duplicate()
	var seen:=[0,0,0,0,0,0,0]
	for region in 5:
		G.Options.choose_coast(options,region)
		for scale in 3:
			options["size"]=scale
			for i in 3:
				sim.begin(i*331+57,"village",0,options)
				var s:=sim.s
				assert(T.valid(s) and s.terrain==T.paint(s))
				for f in s.terrain.size():seen[s.terrain[f]]+=1
				var reach:={G.HOME:true}
				var queue:=[G.HOME]
				var k:=0
				while k<queue.size():
					var here:int=queue[k]
					k+=1
					for d in G.STEPS:
						var n:int=here+d
						if reach.has(n) or not T.passable(s,n) or not T.crossing(s,here,n):continue
						reach[n]=true
						queue.append(n)
				for cell in s.land:
					if T.passable(s,cell) and not T.touches(s,cell,T.WATER):
						assert(reach.has(cell),str([s.seed,region,scale,G.offset(cell)]))
					if G.hops(cell,G.HOME)<=T.OPEN_CLAIM:
						assert(not T.touches(s,cell,T.DESERT) and not T.touches(s,cell,T.SWAMP))
					if s.land[cell]=="tree":
						assert(T.around(s,cell).all(func(t):return t==T.MEADOW or t==T.WATER))
	for code in [T.MEADOW,T.MOUNTAIN,T.DESERT,T.SWAMP,T.SNOW]:assert(seen[code]>0,T.NAMES[code])
	print("PASS 45 islands: terrain saved, reachable, open around the Hall; triangles by kind %s"%str(seen))

# A road follows the shore but never runs through the water between two
# shore points.
func shore() -> void:
	var sim:=Town.new()
	var wet:=0
	var detours:=0
	for i in 4:
		sim.begin(i*37+144,"village",0,{"size":2,"resources":2,"supplies":1})
		var s:=sim.s
		var ground:=T.walkable(s)
		var tried:=0
		for a in ground:
			for d in G.FORWARD:
				var b:int=a+d
				if not ground.has(b):continue
				var swims:=G.awash(s,a,b)
				assert(swims==G.awash(s,b,a))
				if not swims:continue
				wet+=1
				assert(not T.crossing(s,a,b))
				if tried==12:continue
				tried+=1
				var path:=G.path(a,b,ground,{},false,{},null,s)
				for k in range(1,path.size()):assert(not G.awash(s,path[k-1],path[k]))
				if path.size()>2:detours+=1
				for n in [a,b]:
					sim.territory[n]=true
					sim.border.erase(n)
					sim.open_land[n]=true
				s.markers[a]=true
				assert(sim.Streets.warning(sim,[a,b],false)=="The road cannot cross water",str([s.seed,G.offset(a),G.offset(b)]))
				s.markers.erase(a)
	assert(wet>40 and detours>12,str([wet,detours]))
	print("PASS %s stretches through water refused, %s led around the shore"%[wet,detours])

func _init() -> void:
	faces()
	rules()
	islands()
	shore()
	quit()
