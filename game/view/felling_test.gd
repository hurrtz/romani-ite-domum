extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Cutter = preload("forestry.gd")
const Trees = Cutter.Wood
const Sound = preload("../audio/work.gd")

func run() -> void:
	start()
	game.hidden_ui=true
	game.magnification=3.2
	var strikes:=0
	var worst:=0.0
	for culture in 4:
		var town=game.sim
		town.begin(144,"village",culture)
		var home:int=town.of_kind("lodge")
		var b:Dictionary=town.s.sites[home]
		assert(Shift.until(town,func():return b.has("harvest"),300))
		var p:=Cutter.root(town.s,b.harvest.tree)
		game.center=p+Vector2(12,-29)
		var limit:=Trees.times(b.harvest)
		for stage in [Trees.Phase.CUT,Trees.Phase.TRIM]:
			var step:=Trees.swing(stage)
			var start_time:float=limit[stage-1]
			var cut:bool=stage==Trees.Phase.CUT
			for i in Trees.STROKES:
				var when:=start_time+(i+Trees.IMPACT)*step
				for sign_value in [-1,1]:
					var anchor:=Vector2(G.pos(b.harvest.trail[-2]).x+sign_value*56,p.y)
					b.progress=when+.00001
					var work:=Cutter.job(town,home,anchor,0)
					assert(work.stroke==15 and work.side==sign_value)
					assert(Sound.timber(b,when-.001)=="chop")
					var blade:Vector2=Cutter.CHOP.EDGE[work.stroke+(0 if cut else 24)]*Cutter.Pen.Frames.SMALL
					var end:Vector2=blade+(work.pos-anchor)*Vector2(work.side,1)
					if cut:
						assert(absf(end.x)<1.5 and absf(end.y+6)<1)
					else:
						assert(end.x>7 and end.x<44)
						var h:float=absf(end.y+6-.14*(end.x-2))
						worst=maxf(h,worst)
						assert(h<1.1,str(end))
						assert(Cutter.falling_frame(work)==10+2*i)
					b.progress=when-.001
					work=Cutter.job(town,home,anchor,0)
					assert(work.stroke==14 and Sound.timber(b,when-.002)=="")
					if not cut:assert(Cutter.falling_frame(work)==9+2*i)
					strikes+=1
				b.progress=when+.027
				await frame("%s%d-%d"%["fell" if cut else "lop",culture,i])
		b.progress=limit[Trees.Phase.CUT]+.37
		await frame("clear%d"%culture)
	print("PASS %d timed strikes on both sides, a %.2f unit peak gap at the log and matched cutting sounds"%[strikes,worst])
	await finish()
