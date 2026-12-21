extends "../tests/play_scene.gd"

const Doors=preload("doors.gd")
const Pen=Doors.Pen
const Errands=preload("errands.gd")

func openings() -> void:
	var checked:=0
	var site:={"kind":"","facing":1,"ready":true}
	var s:={"culture":0,"sites":{G.HOME:site}}
	for culture in 4:
		s.culture=culture
		for kind in Doors.Book.NAMES:
			site.kind=kind
			var gates:=Doors.list(culture,kind)
			assert(gates.size()<=1)
			var views:={}
			for side in G.STEPS:
				site.facing=side
				# Six lattice steps share the four drawn walls.
				var art:=G.side(side,0)
				var profile:=Pen.profile(culture,art)
				var flip:=Pen.reflected(culture,kind,art)
				views[Vector2i(profile,int(flip))]=true
				var sill:=Doors.entry(s,G.HOME)
				var flag:=G.pos(G.HOME+side)
				assert(sill.dot(flag)>0)
				var wall:=G.wall(art)
				assert(sill.distance_to(wall)<wall.length())
				assert(sill.distance_to(Doors.landing(s,G.HOME))<flag.length())
				assert(sill==Errands.stop(s,{"home":G.HOME,"id":2},G.HOME))
				if art>0 and gates:
					var v:=Doors.place(culture,kind)
					assert(sill==Vector2(v.x,v.y)*Pen.direction(culture,kind,art))
				if art<0:assert(sill.y<0)
				assert(Doors.landing(s,G.HOME).distance_to(flag)<27)
				checked+=1
			assert(views.size()==4)
	print("Checked %d workshops, homes and garrison orientations"%checked)

func run() -> void:
	openings()
	start()
	# The prepared farm stands on (3,3). This plot takes a house and its
	# flag in all six directions in every community.
	var plot:=G.at(4,6)
	for culture in game.Sim.Communities.NAMES.size():
		for i in G.STEPS.size():
			var town=game.Sim.new()
			town.begin(144,"village",culture)
			var side:int=G.STEPS[i]
			assert(town.build(plot,"house",true,side)=="")
			var site:Dictionary=town.s.sites[plot]
			game.replace_game(town,G.pos(plot)-Vector2(0,20),2.85)
			game.set_speed(0)
			game.hidden_ui=true
			var label:="home-%d-%d"%[culture,i]
			var wall:=false
			for tick in 1400:
				town.advance()
				if not wall and not site.ready and town.Blueprint.built("house",site.progress)>.65:
					wall=true
					if not culture:await frame(label+"-walls")
				if site.ready:break
			assert(wall and site.ready and town.front(plot)==plot+side,str([label,town.status(plot)]))
			assert(site.family.size()==4)
			for id in site.family:
				assert(Errands.locate(town.s,town.s.people[id],0.)==G.pos(plot)+Doors.entry(town.s,plot))
			await frame(label)
			if i==culture:await restore_shot(label,label+"-restored")
	print("PASS each placement direction through construction and the arrival of four people in each community")
	await finish()
