extends "../tests/play_scene.gd"

const Modest = preload("../tests/modest.gd")
const Watch=preload("watch.gd")
const Guard=Watch.Guard
const Party=preload("../core/expedition.gd")
const Atlas=preload("../core/landmarks.gd")
const Visits=preload("visits.gd")
var steps:=0
var ranks:=0
var peak:=0.

func prepare(sim,kind:String,facing:int) -> int:
	var site:=-1
	var closest:=INF
	for plot in sim.open_land:
		if sim.can_build(plot,kind,true,facing):continue
		for cell in sim.s.landmarks:
			if sim.s.landmarks[cell].id<Atlas.CULTURE:continue
			var distance:=G.offset(cell).distance_to(G.offset(plot))
			if distance<closest:
				closest=distance
				site=plot
	assert(site>=0 and sim.build(site,kind,true,facing)=="")
	sim.s.sites[site].ready=true
	# Four guards wait at the Hall; allies of the other three cultures
	# fill the larger garrisons (a citadel holds nine).
	for i in maxi(0,sim.Book.GARRISONS[kind].capacity-4):Guard.recruit(sim.s,site,[],(sim.s.culture+i%3+1)%4)
	for k in 187:sim.advance()
	assert(Guard.roster(sim.s,site).size()==sim.Book.GARRISONS[kind].capacity)
	return site

func dispatch(sim,site:int) -> void:
	var crew:=[]
	var seats:=Guard.positions(Guard.roster(sim.s,site))
	for id in seats:
		if seats[id]!=(2 if seats.size()>2 else 1):crew.append(id)
	sim.s.sites[site].stock.ration=crew.size()
	Modest.full(sim)
	Modest.quiet(sim)
	for cell in sim.s.landmarks:
		if sim.s.landmarks[cell].id<Atlas.CULTURE:continue
		if not Party.begin(sim,cell,site,"battle",crew.size(),crew):break
	assert(sim.s.mission.get("post")==site and sim.s.mission.stage=="packing")
	sim.advance()
	assert(sim.s.mission.rally==0 and sim.s.mission.elapsed==0 and sim.s.sites[site].stock.ration==0)
	assert(Party.valid(sim.s) and Party.cancel(sim)!="")

func follow(sim,site:int,save:bool,label:String) -> void:
	var m:Dictionary=sim.s.mission
	var seats:=Guard.positions(Guard.roster(sim.s,site))
	var span:=Party.assembly_ticks(sim.s,m)
	var back:bool=sim.s.sites[site].facing<0
	var sill:=G.pos(site)+Watch.Doors.entry(sim.s,site)
	var here:={}
	var left:={}
	for invalid in [span,-1,false,.5]:
		m.rally=invalid
		assert(not Party.valid(sim.s))
	m.rally=0
	for k in span:
		assert(m.rally==k and m.elapsed==0 and Party.distance(m,.8)==0 and Party.valid(sim.s))
		for j in 6:
			for id in m.crew:
				var g:Dictionary=sim.s.guards[id]
				var spot:=Watch.gather(sim,g,seats[id],j/6.)
				if not spot:
					left[id]=true
					continue
				assert(not left.has(id))
				var p:Vector2=G.pos(site)+spot.point
				if not here.has(id):
					assert(k==0 and j==0)
					var delta:float=spot.point.distance_to(Watch.duty(sim,g,seats[id],0.).point)
					assert(delta<.001,str([label,id,delta]))
				else:
					var d:float=p.distance_to(here[id])
					peak=maxf(peak,d)
					assert(d<=Watch.Rounds.PACE/60.+.002)
					steps+=1
				here[id]=p
		if save and k==5:
			await frame(label)
			await restore_shot(label,label+"-again")
			sim=game.sim
			m=sim.s.mission
			assert(m.rally==5)
		if back and save and k==span/2:await frame(label+"-around")
		sim.advance()
	assert(not m.has("rally") and m.elapsed==0 and left.size()==m.crew.size())
	for id in m.crew:
		var kind:String=sim.s.sites[site].kind
		if seats[id] not in Watch.LEVELS and Watch.shown(kind,seats[id]):
			# Within one sampled step of the gate at the walking pace.
			assert(here[id].distance_to(sill)<Watch.Rounds.PACE/60.+.1,str([label,seats[id],here[id],sill]))
	var emerged:={}
	for k in 30:
		if m.stage!="out":break
		for j in 6:
			for i in m.crew.size():
				var pose:=Visits.March.member(sim.s,m,i,j/6.)
				if pose.y.is_zero_approx():
					assert(pose.origin==sill and not emerged.has(i))
				elif not emerged.has(i):
					# One sixth of a tick from the gate at the Settlers II pace.
					assert(pose.origin.distance_to(sill)<3.*12./Party.TILE_TICKS)
					emerged[i]=true
					ranks+=1
		sim.advance()
	assert(emerged.size()==m.crew.size())

func run() -> void:
	start()
	for kind in ["post","fort","citadel"]:
		for n in 4:
			for i in 4:
				var sim=game.Sim.new()
				sim.begin(144,"village",n)
				var site:=prepare(sim,kind,G.STEPS[i])
				game.replace_game(sim,G.pos(site)+Vector2(0,-29),3.2)
				game.set_speed(0)
				game.hidden_ui=true
				dispatch(sim,site)
				var label:="%s-%d-%d"%[kind,n,i]
				await follow(sim,site,i==n,label)
	# Every soldier but one leaves: 2 of 3, 5 of 6 and 8 of 9 in 16 yards each.
	assert(ranks==240,str(ranks))
	print("PASS assembly in 48 yards, %d foot positions, %.2f maximum step and %d departures through the gate"%[steps,peak,ranks])
	await finish()
