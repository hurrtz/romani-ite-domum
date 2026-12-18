extends SceneTree

const Town=preload("../core/voyage.gd")
const G=Town.G
const Life=preload("life.gd")
const Errands=Life.Errands
const Doors=Life.Doors
const Way=Errands.Way
var steps:=0
var yards:=0
var guards:=0
var phases:={}
var widest:=0.

func vertex(s:Dictionary, cell:int) -> Vector2:
	return G.pos(cell)+(Doors.entry(s,cell) if s.sites.has(cell) else Vector2.ZERO)

# Compare the foot to the painted street, independently of the curve
# sampler. Use the private yard only at the two ends of the journey.
func inspect(town, path:Array, foot:Vector2, u:float) -> void:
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
	# A spot on the rail is part of the flag. On horizontal streets the
	# very tip of a neighbouring plot can also touch the centre line.
	for n in [0,last]:
		var cell:int=path[n]
		if s.markers.has(cell) and absf(n-u)<.58 and foot.distance_to(G.pos(cell))<46.:return
	var cell:=G.pick(foot)
	if s.sites.has(cell) and cell not in path:
		var offset:=G.unproject(foot-G.pos(cell)).abs()
		assert(maxf(offset.x,offset.y)>.35,str([path,cell,u,foot,offset]))
	assert(distance<9.5,str([path,u,foot,distance]))
	widest=maxf(widest,distance)
	steps+=1

func travellers(town, fraction:float) -> void:
	var s:Dictionary=town.s
	for p in s.people.values()+s.mules:
		if p.path.is_empty() or p.since>s.tick:continue
		var pace:=1.7 if p.home==G.HOME else Errands.Residents.PACE
		var u:=Errands.Residents.distance(s,p,fraction,pace)
		var foot:=Errands.locate(s,p,fraction)
		phases[p.phase]=true
		if p.home!=G.HOME and p.duty!="flag" and p.site in [p.path.front(),p.path.back()]:
			var d:float=u if p.site==p.path.front() else p.path.size()-1-u
			if d<.86:
				var station:=Errands.station(s,p)
				var door:=vertex(s,p.site)
				var line:=Way.yard(s,p.site,station)
				assert(door==line[0] and line[-1]==G.pos(p.site)+station)
				assert(foot.distance_to(G.pos(p.site))<85.)
				for i in range(1,line.size()-1):
					assert((line[i]-G.pos(p.site)).length()>=28.)
				yards+=1
				continue
		inspect(town,p.path,foot,u)
	for g in s.guards:
		if g.path:
			inspect(town,g.path,Life.Watch.road(s,g,fraction),G.walk(s,g.path,g.position,fraction))
			guards+=1

func _init() -> void:
	for i in 4:
		var town:=Town.new()
		town.begin(144,"village",i)
		var plot:=G.at(3,3)
		assert(town.build(plot,"post",true,G.STEPS[i])=="")
		for tick in 1600:
			town.advance()
			travellers(town,(tick%9)/9.)
		assert(town.Garrison.roster(town.s,plot).size()==2)
	assert(phases.has_all(["fetch","out","post","back"]))
	assert(steps>18000 and yards>100 and guards>160,str([steps,yards,guards]))
	print("PASS %d street positions within %.1f pixels, %d yard steps, %d guard steps and all four gate directions"%[steps,widest,yards,guards])
	quit()
