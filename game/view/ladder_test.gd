extends "../tests/play_scene.gd"

const Jobs = preload("construction.gd")
const Plans = preload("../core/blueprints.gd")
const Book = preload("../core/catalog.gd")

func run() -> void:
	start()
	var touched:={}
	var hands:=0
	var largest:=0.0
	for kind in Plans.PLANS:
		var data:={"duration":Plans.assembly(kind),"grade":Plans.grade(kind),"workers":Plans.crew(kind)}
		for culture in 4:
			var id := Jobs.Pen.Approach.frame(kind)
			var row := Jobs.scaffold(kind,Jobs.Sockets.HEIGHTS[culture][id])
			data.row = row
			data.culture = culture
			for side in [-1,1]:
				if side==1 and data.workers<4:
					continue
				if side<0 and data.workers in [4,5]:
					continue
				var window:=Jobs.Assembly.window(kind)
				var last := Vector2.INF
				var start_pos := Vector2(side*(Jobs.WIDTHS[row]+2),Jobs.Layout.HEEL)
				var summit := start_pos+Vector2(-side*Jobs.Layout.LEAN,-Jobs.LEVELS[row])
				var changes:=[]
				var motion:=""
				for f in 1+data.duration*60:
					data.time=data.grade+float(f)/60
					var work:=Jobs.ascent(data,side)
					var age:float=float(f)/(data.duration*60)
					if side==1 and age>=window.x and age<window.y:
						assert(work.up)
					var now:="top" if work.up else ("base" if work.pose<0 else ("down" if work.returning else "up"))
					if motion!=now:
						changes.append(now)
						motion=now
					if work.pose>=0:
						assert(f>data.duration*60*.04 and f<data.duration*60*.94)
						assert(work.pose>=culture*Jobs.CLIMBERS.PER_BANK and work.pose<(culture+1)*Jobs.CLIMBERS.PER_BANK)
						touched[work.pose]=true
					elif work.up:
						assert(work.pos==summit)
					else:
						assert(work.pos==start_pos)
					if last!=Vector2.INF:
						largest=maxf(largest,last.distance_to(work.pos))
						assert(largest<=2.25,str([kind,row,side,work,largest]))
					last=work.pos
				assert(changes==["base","up","top","down","base"],str([kind,side,changes]))
				hands+=1
	for c in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",c)
		# The nearest plot of the prepared village that takes a citadel.
		var cell:=G.at(6,4)
		assert(sim.build(cell,"citadel")=="")
		var here:Dictionary=sim.s.sites[cell]
		here.stock=Book.COST.citadel.duplicate()
		if c==2:
			sim.s.tick=9390
		game.replace_game(sim,G.pos(cell)+Vector2(0,-29),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var phases:={}
		for i in 460+sim.Blueprint.seconds(here.kind)*sim.HZ:
			sim.advance()
			if here.ready:break
			var data:=Jobs.plan(sim,cell,0)
			if data.progress<=0:continue
			var left:=Jobs.ascent(data,-1)
			var right:=Jobs.ascent(data,1)
			if left.pose>=0 and right.pose>=0:
				if absf(left.pos.y+23)<3:
					var tag:="down" if left.returning else "up"
					if not phases.has(tag):
						phases[tag]=true
						await frame(tag+str(c))
						game.selected=cell
						game.close_up=true
						await frame("focus"+tag+str(c))
						game.reset_tools()
						if not left.returning:
							await restore_shot(tag+str(c),"again"+str(c))
							sim=game.sim
							here=sim.s.sites[cell]
							assert(Jobs.ascent(Jobs.plan(sim,cell,0),-1)==left)
			elif left.up and right.up and not phases.has("top"):
				phases.top=true
				await frame("top"+str(c))
		assert(here.ready and phases=={"up":true,"top":true,"down":true})
	print("PASS %d round trips, %d distinct poses, %.2f px peak at 60 Hz. Both ladders and a reload over the rungs"%[hands,touched.size(),largest])
	await finish()
