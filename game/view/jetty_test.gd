extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Errands=preload("errands.gd")
const Berths=Errands.Berths
const Way=Errands.Way
const Approach=preload("../core/approach.gd")

func approaches(town) -> void:
	var plots:=0
	var directions:={}
	for seed_value in [144,118,9,431]:
		town.begin(seed_value,"village")
		for cell in town.s.land:
			if town.s.land[cell]!="" or town.s.sites.has(cell) or not G.coast(town.s.land,cell):continue
			for kind in Berths.JOBS:
				town.put(cell,kind,true,false)
				var pier:Dictionary=Berths.survey(town.s).docks[cell]
				var planks:PackedVector2Array=pier.planks
				var heading:Vector2=pier.axis
				directions[heading.sign()]=true
				for side in G.STEPS:
					if town.s.land.get(cell+side)!="" or town.s.sites.has(cell+side):continue
					town.s.sites[cell].facing=side
					var door:=Way.Doors.entry(town.s,cell)
					for i in Berths.PLACES[kind].size():
						var path:=Berths.path(town.s,cell,i,door)
						assert(path[0]==G.pos(cell)+door and path[-3].is_equal_approx(planks[0]))
						assert(path[-2]==planks[1] and path[-1]==pier.places[i])
						assert(Geometry2D.get_closest_point_to_segment(path[-1],planks[1],planks[2]).distance_to(path[-1])<.001)
						if i:assert(path[-1].distance_to(pier.places[i-1])>32.)
				town.s.sites.erase(cell)
			plots+=1
	assert(plots>100 and directions.size()==4)
	print("%d coastal plots with four channel directions"%plots)

func walk(town,cell:int,reverse:bool,label:String) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	var dock:Dictionary=Berths.survey(s).docks[cell]
	var planks:PackedVector2Array=dock.planks
	var door:=G.pos(cell)+Way.Doors.entry(s,cell)
	var first:Dictionary=s.people[b.crew[0]]
	var group:Array=b.crew.duplicate()
	var passage:={}
	var checks:=0
	var captured:=false
	# A sixth of a tick at the Settlers II yard pace (formerly 7.1 px a tick).
	var pace:=Approach.DISTANCE_PER_TICK/7.1
	var stride:=1.42*pace
	for tick in 330:
		var end:={}
		for id in group:
			var p:Dictionary=s.people[id]
			if p.path.size()<2:continue
			var out:bool=p.path.back()==cell and p.position>=p.path.size()-2
			var back:bool=p.path.front()==cell and p.position<1.
			if not out and not back:continue
			var prev:=Errands.locate(s,p,0.)
			for k in range(1,7):
				var point:=Errands.locate(s,p,k/6.)
				assert(prev.distance_to(point)<stride,str([tick,p,point,prev]))
				if point==door:passage[[id,out]]=true
				prev=point
				checks+=1
			end[id]=prev
		Shift.step(town)
		for id in end:
			assert(Errands.locate(s,s.people[id],0.).distance_to(end[id])<.002)
		var point:=Errands.locate(s,first,0.)
		if not captured and point.distance_to(planks[0].lerp(planks[1],.6))<5.*pace:
			captured=true
			if reverse:
				# Settlers II: only giving the building up sends its crew
				# back; the walk turns on the boards.
				assert(town.retire(cell,false)=="")
				assert(first.phase=="back" and Errands.locate(s,first,0.).distance_to(point)<.002)
			await frame(label)
			await restore_shot(label,label+"-resume")
			game.replace_game(town,game.center,game.magnification)
			game.set_speed(0)
			game.hidden_ui=true
		if not reverse and town.Assignments.ready(b):
			await frame(label+"-staffed")
			for id in group:
				var p:Dictionary=s.people[id]
				var place:Vector2=dock.places[p.seat]
				assert(Errands.locate(s,p,0.)==place)
				if DisplayServer.get_name()!="headless":
					var key:=Vector3i(cell,Errands.role(b.kind,p.seat,0),0)
					assert(game.world.life.staff.feet[key]==place)
			# A pause keeps the crew at their places.
			b.paused=true
			town.Assignments.hire(town,town.Hiring.new(s))
			assert(b.crew==group and first.phase=="ready")
			assert(town.retire(cell,false)=="")
			assert(not b.has("crew") and first.phase=="back")
		if group.all(func(id):return s.people[id].phase=="idle"):break
	assert(captured and checks>400/pace and passage.size()==group.size()*2,str([label,captured,checks,passage]))
	for id in group:assert(s.people[id].phase=="idle")

func run() -> void:
	start()
	approaches(game.Sim.new())
	var cell:=G.at(4,2)
	for kind in Berths.JOBS:
		for n in 4:
			var town=game.Sim.new()
			town.begin(144,"village",n)
			if kind=="yard":
				town.s.chapter=7
				town.s.ribbon=true
			town.put(cell,kind,true)
			town.reindex()
			var b:Dictionary=town.s.sites[cell]
			b.stock=town.needs(b).duplicate()
			assert(town.Assignments.offer(town,town.Hiring.new(town.s),cell,b))
			game.replace_game(town,G.pos(cell).lerp(Berths.survey(town.s).docks[cell].centre,.5)-Vector2(0,30),2.8)
			game.set_speed(0)
			game.hidden_ui=true
			await walk(town,cell,n%2==1,kind+str(n))
	print("PASS pier walk, stop at the entrance, reversal on the boards, full crew, saved walk and return")
	await finish()
