extends SceneTree

const Town=preload("../core/voyage.gd")
const G=Town.G
const Lens=preload("lens.gd")
const Life=preload("life.gd")
const Errands=Life.Errands
const Doors=Life.Doors
const Way=Errands.Way
const LIMIT:=28.
var steps:=0
var yards:=0
var guards:=0
var phases:={}
var widest:=0.
var verge:=0.
var roadside:=0
var lent:=0

func vertex(s:Dictionary, cell:int) -> Vector2:
	return Lens.pos(cell)+(Doors.entry(s,cell) if s.sites.has(cell) else Vector2.ZERO)

# Compare the foot to the painted street, independently of the curve
# sampler. Use the private yard only at the two ends of the journey.
func inspect(town, path:Array, foot:Vector2, u:float, crew:={}, left:={}) -> void:
	var s:Dictionary=town.s
	var last:=path.size()-1
	var i:=clampi(floori(u),0,last-1)
	var distance:=INF
	for k in range(maxi(0,i-1),mini(last,i+2)):
		var a:int=path[k]
		var b:int=path[k+1]
		assert(town.sections.owner.has(G.edge(a,b)))
		if s.sites.has(a):assert(k==0 and town.front(a)==b)
		if s.sites.has(b):assert(k+1==last and town.front(b)==a)
		var point:=Geometry2D.get_closest_point_to_segment(foot,vertex(s,a),vertex(s,b))
		distance=minf(distance,point.distance_to(foot))
	# A road crew waits on the verge beside its road and a pack animal
	# behind the file. The walk joins and leaves the lane there.
	if crew and minf(u,last-u)<1.5:
		for k in crew.line.size()-1:
			var point:=Geometry2D.get_closest_point_to_segment(foot,vertex(s,crew.line[k]),vertex(s,crew.line[k+1]))
			distance=minf(distance,point.distance_to(foot))
		# Lent to another road, a carrier sets out from the verge of
		# the road that they leave.
		if left and u<1.5:
			for k in left.line.size()-1:
				var point:=Geometry2D.get_closest_point_to_segment(foot,vertex(s,left.line[k]),vertex(s,left.line[k+1]))
				distance=minf(distance,point.distance_to(foot))
			lent+=1
		assert(distance<LIMIT,str([path,u,foot,distance]))
		verge=maxf(verge,distance)
		roadside+=1
		return
	var cell:=Lens.pick(foot)
	if s.sites.has(cell) and cell not in path:
		var offset:=Lens.unproject(foot-Lens.pos(cell)).abs()
		assert(maxf(offset.x,offset.y)>.35,str([path,cell,u,foot,offset]))
	assert(distance<9.5,str([path,u,foot,distance]))
	widest=maxf(widest,distance)
	steps+=1

func travellers(town, fraction:float) -> void:
	var s:Dictionary=town.s
	for p in s.people.values()+s.mules:
		if p.path.is_empty() or p.since>s.tick:continue
		# One Settlers II pace for people and donkeys alike.
		var pace:=Errands.Residents.PACE
		var u:=Errands.Residents.distance(s,p,fraction,pace)
		var foot:=Errands.locate(s,p,fraction)
		phases[p.phase]=true
		# Everybody lives in a Hall; a worker's walk ends in his yard.
		if p.duty!="flag" and p.site!=G.HOME and p.site in [p.path.front(),p.path.back()]:
			var d:float=u if p.site==p.path.front() else p.path.size()-1-u
			if d<.86:
				var station:=Errands.station(s,p)
				var door:=vertex(s,p.site)
				var line:=Way.yard(s,p.site,station)
				assert(door==line[0] and line[-1]==Lens.pos(p.site)+station)
				# In a side view an axial entrance spans 128 pixels. Check
				# the actual approach through the door and around the yard.
				var gate:=Lens.pos(town.front(p.site))
				var gap:=foot.distance_to(Geometry2D.get_closest_point_to_segment(foot,gate,door))
				for i in range(1,line.size()):
					gap=minf(gap,foot.distance_to(Geometry2D.get_closest_point_to_segment(foot,line[i-1],line[i])))
				assert(gap<3.,str([gap,station,p.path,Lens.turn])) # Allow the rounded turn at the flag.
				for i in range(1,line.size()-1):
					assert((line[i]-Lens.pos(p.site)).length()>=28.)
				yards+=1
				continue
		var left:={}
		if p.has("stood"):
			for lane in s.carriers:
				if lane.badge==p.road: left=lane
		if p.has("turn") and u==p.path.size()-1 and p.turn.flag==p.path.back():
			var exact:=Errands.turn(p,Errands.crew(s,p),p.turn.flag)
			assert(foot.is_equal_approx(Lens.pos(p.turn.flag)+exact))
			continue
		inspect(town,p.path,foot,u,Errands.crew(s,p) if p.get("duty")=="flag" or p.home==G.HOME else {},left)
	for g in s.guards:
		if g.path:
			inspect(town,g.path,Life.Watch.road(s,g,fraction),G.walk(s,g.path,g.position,fraction*G.PACE))
			guards+=1

func _init() -> void:
	for i in G.STEPS.size():
		var town:=Town.new()
		town.begin(144,"village",i%Town.Communities.NAMES.size())
		# The nearest village plot that takes a watch post facing all six ways.
		var plot:=G.at(6,4)
		assert(town.build(plot,"post",true,G.STEPS[i])=="")
		for tick in 1600:
			town.advance()
			# One resident per road. Inspect opposite halves of each
			# actual step as well as the different approach directions.
			for turn in 4:
				Lens.turn=turn
				travellers(town,(tick%9)/18.)
				travellers(town,.5+(tick%9)/18.)
		assert(town.Garrison.roster(town.s,plot).size()==town.Book.GARRISONS.post.capacity)
	# A new tool is collected inside the Hall; nobody walks to fetch one.
	assert(phases.has_all(["out","post","back"]))
	assert(steps>14000 and roadside>1000 and yards>100 and guards>160,str([steps,roadside,yards,guards]))
	assert(lent==0) # Each street keeps its own Hall carrier.
	print("PASS %d street positions within %.1f pixels, %d roadside steps within %.1f, %d of them setting out from a road just left, %d yard steps, %d guard steps and all six gate directions"%[steps,widest,roadside,verge,lent,yards,guards])
	quit()
