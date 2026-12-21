extends "../tests/play_scene.gd"

const Jobs = preload("construction.gd")
const Assembly = Jobs.Assembly
const Plans = Assembly.Plans

func run() -> void:
	start()
	var sections := 0
	var poses:={}
	for kind in Plans.PLANS:
		var duration := float(Plans.assembly(kind))
		var last := 0.0
		for i in Assembly.sections(kind):
			var window := Assembly.framing(kind,i)
			assert(window.x>last and window.y-window.x<=6.601)
			var start := 96+i*96
			for f in Assembly.PICKS+1:
				var work := Jobs.walls(kind,lerpf(window.x,window.y,(f+.07)/94.2))
				assert(work.active==start+f,str([kind,f,work]))
				poses[work.active]=true
			var done := Jobs.walls(kind,window.y)
			assert(done.active<0 and done.fitted.back()==[start+95,1.0])
			last=window.y
			sections+=1
		assert(Jobs.walls(kind,duration)=={"active":-1,"fitted":[]})
		var id := Jobs.Pen.Approach.frame(kind)
		for culture in 4:
			var height: int=Jobs.Sockets.HEIGHTS[culture][id]
			var visible:=0.0
			for tick in 201:
				var progress:=tick*.005
				var next:=Jobs.built_height(kind,height,progress)
				assert(next>=visible and next<=1)
				if progress<last/duration and Assembly.sections(kind)==2:
					assert(next*(height+20)<44.0)
				visible=next
			assert(visible==1.0)
			var last_frame := Assembly.framing(kind,Assembly.sections(kind)-1).y/duration
			var count := 0
			for j in 121:
				var progress := lerpf(last_frame,1.,j/120.)
				var trusses := Jobs.trusses(kind,progress)
				if not j:assert(trusses.is_empty())
				assert(trusses.size()>=count)
				count=trusses.size()
				for i in count:
					if i<count-1:assert(trusses[i]==Jobs.PITCHES-1)
					assert(trusses[i] in range(Jobs.PITCHES))
			assert(count==3)
			assert(Jobs.deck(.0,-1)==0 and Jobs.deck(.058,1)==1)
			assert(Jobs.deck(.92,-1)==1 and Jobs.deck(.92,1)==1)
			assert(Jobs.deck(.999,-1)==0 and Jobs.deck(.999,1)==0)
	assert(poses.size()==190)
	var sim=game.Sim.new()
	sim.begin(144,"village")
	# The nearest plot of the prepared village that takes a brewery.
	var cell:=G.at(1,2)
	assert(sim.build(cell,"brew")=="")
	game.replace_game(sim,G.pos(cell)-Vector2(0,21),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	var taken:={}
	for tick in 1200:
		sim.advance()
		var b:Dictionary=sim.s.sites[cell]
		if b.ready:break
		if b.progress<=Plans.grade("brew"):continue
		var completion := Plans.built("brew",b.progress)
		for at in [70,76,82,96]:
			if int(completion*100)!=at or taken.has(at):continue
			taken[at]=true
			await frame("timber-"+str(at))
			if at==76:
				await restore_shot("timber-76","timber-restored")
				sim=game.sim
		var stage:=Jobs.walls("brew",b.progress-Plans.grade("brew"))
		if stage.active<0:continue
		for key in [11,27,42,58,74,89]:
			if absi(stage.active%96-key)>1:continue
			var label:="wall%d-%d"%[floori(stage.active/96.0),key]
			if taken.has(label):continue
			taken[label]=true
			await frame(label)
			if key==58:
				await restore_shot(label,label+"-again")
				sim=game.sim
	assert(taken.size()==16 and sim.s.sites[cell].ready,str(taken))
	print("PASS %d timber sections across every building, 190 poses, both turns restored before the roof goes on"%sections)
	await finish()
