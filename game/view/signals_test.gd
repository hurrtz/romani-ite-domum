extends "../tests/play_scene.gd"

const Pen = preload("brush.gd")
const Work = preload("../audio/work.gd")
const Calendar = Work.Calendar

func run() -> void:
	start()
	var panel:=Vector2(1440,900)
	var sounds:=0
	for culture in 4:
		var town=game.Sim.new()
		town.begin(144,"shore",culture)
		town.s.sites[town.of_kind("terrace")].paused=true
		var focus:=G.pos(G.HOME)+Vector2(0,-38)
		game.replace_game(town,focus,3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var fx:=Work.new()
		fx.tick=0
		var stride:=1+2*culture
		assert(Pen.swing(0)==16 and Pen.swing(1)==16)
		for k in range(1,1595,stride):
			while town.s.tick<k:
				town.advance()
			var cue:=fx.nearby(town,G.HOME,focus,3.2,panel)
			var t:=float(k)/Calendar.HZ
			var pose:=Pen.swing(t)
			assert(pose>=0 and pose<Pen.BELL.COLUMNS*Pen.BELL.ROWS)
			if k==730 or (k>739 and k<=774 and k%4==2):
				await frame("arc%d-%d"%[culture,k])
			if not cue.is_empty():
				assert(cue.clip=="belfry" and cue.featured)
				assert((k-4)%750<stride and k>=754 and pose>16)
				assert(fx.nearby(town,-1,Vector2(1400,800),3.2,panel).is_empty())
				sounds+=1
				var label:="bell%d-%d"%[culture,sounds]
				await frame(label)
				await restore_shot(label,label+"-load")
				town=game.sim
			fx.tick=k
		assert(town.day()==2 and Pen.swing(159)==16)
	assert(sounds==8)
	print("PASS bell at dusk and dawn in four ports, audible by the tower and silent offshore")
	await finish()
