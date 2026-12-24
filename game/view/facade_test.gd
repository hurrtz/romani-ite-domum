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
				# The door is in the wall towards the flag, seen from the middle
				# of the walls. Only a Hall does not stand on its plot.
				var middle:Vector2=Pen.Approach.middle(culture,kind,art)
				assert((sill-middle).dot(flag)>0)
				var wall:=G.wall(art)
				assert((sill-middle).distance_to(wall)<wall.length())
				assert(sill.distance_to(Doors.landing(s,G.HOME))<flag.length())
				assert(sill==Errands.stop(s,{"home":G.HOME,"id":2},G.HOME))
				if art>0 and gates:
					var v:=Doors.place(culture,kind)
					assert(sill==Vector2(v.x,v.y)*Pen.direction(culture,kind,art)+Pen.Approach.seat(culture,kind,art))
				if art<0:assert(sill.y<0)
				assert(Doors.landing(s,G.HOME).distance_to(flag)<27)
				checked+=1
			assert(views.size()==4)
	print("Checked %d workshops, homes and garrison orientations"%checked)

# Settlers II has no homes: build a small workshop instead. Take the
# nearest plot to the old one that takes it and its flag on every side.
func any_side(town,around:int,kind:String) -> int:
	for plot in G.near(around,5.):
		if G.STEPS.all(func(side):return town.can_build(plot,kind,true,side)==""):return plot
	assert(false,kind+" plot missing")
	return -1

func run() -> void:
	openings()
	start()
	const KIND:="well"
	var plot:=-1
	for culture in game.Sim.Communities.NAMES.size():
		for i in G.STEPS.size():
			var town=game.Sim.new()
			town.begin(144,"village",culture)
			if plot<0:plot=any_side(town,G.at(4,6),KIND)
			var side:int=G.STEPS[i]
			assert(town.build(plot,KIND,true,side)=="")
			var site:Dictionary=town.s.sites[plot]
			game.replace_game(town,G.pos(plot)-Vector2(0,20),2.85)
			game.set_speed(0)
			game.hidden_ui=true
			var label:="well-%d-%d"%[culture,i]
			var wall:=false
			for tick in 1400:
				town.advance()
				if not wall and not site.ready and town.Blueprint.built(KIND,site.progress)>.65:
					wall=true
					if not culture:await frame(label+"-walls")
				if site.ready:break
			assert(wall and site.ready and town.front(plot)==plot+side,str([label,town.status(plot)]))
			await frame(label)
			if i==culture:await restore_shot(label,label+"-restored")
	print("PASS each placement direction through construction in each community")
	await finish()
