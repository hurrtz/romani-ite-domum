extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Activity=preload("activity.gd")
const Quarry=Activity.Quarry
const Pen=Quarry.Pen
const Sounds=preload("../audio/work.gd")

var aim:=0
var peak:=0.
var reach:=0.
var lift:=0.

func inspect_job(sim,cell:int) -> void:
	var site:Dictionary=sim.s.sites[cell]
	var home:=G.pos(cell)
	# The stonemason is only out on a shift with a chosen face.
	site.rest_until=sim.s.tick
	assert(sim.Granite.begin(sim,cell))
	var face:int=site.cutting.trail[-1]
	var tip:=Quarry.head(sim.s,cell)
	var path:=Activity.tour(sim,cell)
	assert(Sounds.source_point(sim,cell,"winch")==home+tip)
	assert(Sounds.source_point(sim,cell,"granite")==G.pos(face))
	var seconds:float=sim.work_seconds(site)
	var last:=path[0]
	var stone:=Vector2.INF
	var lowered:=0.
	var leaving:=false
	var returned:=false
	for i in 1561:
		var ratio:=i/1560.
		site.progress=seconds*ratio
		var act:=Quarry.job(sim,cell,path,0.)
		var p:Vector2=act.pos
		peak=maxf(peak,last.distance_to(p))
		last=p
		if not act.visible:
			assert(p.distance_to(path[0])<.001)
			if leaving:returned=true
			continue
		leaving=true
		assert(not returned)
		if act.pose==Pen.Pose.STRIKE:
			var delta:=G.pos(face)-p
			assert(delta.x*act.facing.x>0)
			if act.frame==5:
				var pick:=Quarry.pick_points(p,act.frame,int(act.facing.x),Pen.Frames.SMALL)
				assert(pick[3].distance_to(G.pos(face))<2.,str([pick,G.pos(face)]))
				assert(pick[1].distance_to(G.pos(face))>3.)
				aim+=1
		if act.phase>=Quarry.HAUL and act.phase<Quarry.FASTEN:
			assert(act.pose==Pen.Pose.LADEN)
			var held:=Pen.in_hands(null,sim.s.culture,p,act.facing,act.frame,10)
			var target:=home+Quarry.ground(tip)+Quarry.SLAB
			var shift:Vector3=act.handoff
			if act.phase<Quarry.YARD:
				assert(shift==Vector3.ZERO)
				reach=maxf(reach,p.distance_to(held))
			else:
				assert(Vector2(shift.x,shift.y)==target)
				assert(shift.z>=lowered)
				lowered=shift.z
			stone=held.lerp(target,shift.z)
	assert(lowered>.998 and stone.distance_to(home+Quarry.ground(tip)+Quarry.SLAB)<.03 and returned)
	for size in sim.LOCAL_LIMIT:
		var previous:=Quarry.ground(tip)
		for i in range(804,1001):
			var at:=Quarry.lift(tip,size,i/1000.)
			lift=maxf(lift,previous.distance_to(at))
			assert(at.y>tip.y+11.5)
			previous=at
		assert(previous==Quarry.stack(tip,size))


func racks() -> void:
	for made in range(0,2*Quarry.STACK.size()+1):
		for n in Quarry.STACK.size():
			var places:={}
			for i in Quarry.STACK.size():
				if Quarry.occupied(made,n,i):places[i]=true
			var target:=made%Quarry.STACK.size()
			assert(places.size()==n and target not in places)
			for i in places:
				assert(Quarry.occupied(made+1,n+1,i))
				assert(Quarry.occupied(made,n-1,i) or i==posmod(made-n,Quarry.STACK.size()))
			assert(Quarry.occupied(made+1,n+1,target))

func run() -> void:
	racks()
	start()
	for nation in game.Sim.Communities.NAMES.size():
		var sim=game.Sim.new()
		sim.begin(144,"village",nation)
		var cell:int=sim.of_kind("quarry")
		var site:Dictionary=sim.s.sites[cell]
		Shift.staff(sim,cell)
		# Settlers II: the stonemason waits until his stones have left.
		assert(Shift.until(sim,func():return sim.amount(cell,"stone")==0,900))
		var old:int=site.facing
		for side in G.STEPS:
			site.facing=side
			inspect_job(sim,cell)
		site.facing=old
		sim.Granite.release(sim,site,false)
		site.progress=0.
		assert(Quarry.STACK.size()==sim.LOCAL_LIMIT)
		var path:=Activity.tour(sim,cell)
		var stock:int=sim.amount(cell,"stone")
		var output:int=site.output
		var effects:=Sounds.new()
		var hits:=0
		var winding:=0
		game.replace_game(sim,G.pos(cell)+Vector2(12,-20),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		# Rested: the stonemason heads out at once.
		site.rest_until=sim.s.tick
		for i in 160:
			var before:float=site.progress
			sim.work(cell)
			if site.output>output:break
			assert(sim.amount(cell,"stone")==stock)
			var job:=Quarry.job(sim,cell,path,0.)
			var fx:=Sounds.work(sim,cell,before)
			if fx:
				effects.history[cell]=before
				var source:=G.pos(sim.Granite.path(sim,cell)[-1]) if fx=="granite" else G.pos(cell)+Quarry.head(sim.s,cell)
				var nearby:=effects.nearby(sim,cell,source,3.2,Vector2(1440,900))
				assert(nearby.clip==fx and nearby.featured and nearby.pos==Vector2(720,450),str([fx,nearby]))
			if fx=="granite":
				hits+=1
				assert(job.frame in [5,6] and job.pose==Pen.Pose.STRIKE)
			if fx=="winch":
				winding+=1
				assert(job.phase>=Quarry.FASTEN and job.phase<Quarry.RETURN)
			for flag in [.16,.32,.49,.59,.65,.735,.79,.832,.867,.908,.942,.978]:
				if not before<flag*sim.work_seconds(site) or site.progress<flag*sim.work_seconds(site):continue
				game.selected=cell
				game.close_up=flag<.75
				if not game.close_up:game.center=G.pos(cell)+Vector2(0,-18)
				await frame("stone-%d-%d"%[nation,roundi(flag*1000)])
		assert(hits==4 and winding==1 and site.output==output+1)
		assert(sim.amount(cell,"stone")==stock+1)
		game.reset_tools()
		game.center=G.pos(cell)+Vector2(0,-18)
		await frame("stored"+str(nation))
		site.stock.stone=sim.LOCAL_LIMIT
		await frame("full"+str(nation))
		site.stock.stone=stock+1
		assert(Shift.until(sim,func():return site.has("cutting") and sim.Granite.phase(site.cutting,site.progress)>.9,900))
		site.paused=true
		var job:=Quarry.job(sim,cell,path,0.)
		assert(job==Quarry.job(sim,cell,path,.91))
		await frame("held"+str(nation))
		await restore_shot("held"+str(nation),"held-again"+str(nation))
	print("Aim %d, feet %.2f, grip %.2f, crane %.2f"%[aim,peak,reach,lift])
	assert(aim>500 and peak<1.6 and reach>5. and reach<=24.01 and lift<1.9)
	print("PASS stonecutters face the seam, one block from cut to crane, four blows and an exact suspended reload on all shores")
	await finish()
