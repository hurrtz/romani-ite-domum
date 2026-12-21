extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Doors=preload("doors.gd")

func run() -> void:
	start()
	# The nearest village plot that takes a watch post facing every way.
	var plot:=G.at(6,4)
	for n in 4:
		for i in 4:
			var town=game.Sim.new()
			town.begin(144,"village",n)
			var side:int=G.STEPS[i]
			assert(town.build(plot,"post",true,side)=="")
			var site:Dictionary=town.s.sites[plot]
			game.replace_game(town,G.pos(plot)-Vector2(0,66),2.85)
			game.set_speed(0)
			game.hidden_ui=true
			assert(Shift.until(town,func():return site.ready,2300))
			var entry:=Doors.entry(town.s,plot)
			assert(town.front(plot)==plot+side)
			assert(entry.dot(G.pos(plot+side)-G.pos(plot))>0)
			assert(Shift.until(town,func():return town.on_watch(plot)==2,900))
			var label:="post-%d-%d"%[n,i]
			for j in 35:town.advance()
			await frame(label)
			if i==n:
				await restore_shot(label,label+"-restored")
	print("PASS guard arrivals and measured watch posts on four shores in all directions")
	await finish()
