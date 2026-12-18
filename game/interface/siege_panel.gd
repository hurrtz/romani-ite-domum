extends RefCounted

const Siege=preload("../core/siege.gd")
const Fleet=preload("../view/fleet.gd")
const Pen=preload("../view/brush.gd")
const Muster=preload("muster.gd")
const Ruin=preload("../art/ruins.png")

static func status(town) -> String:
	var m:Dictionary=town.s.siege
	match m.stage:
		"duel":return "Guards   %d  –  %d"%[m.rounds.count(true),m.rounds.count(false)]
		"ruins":return "Stores in the ruins"
		"claimed":return "Stores recovered"
	var job:Dictionary=(town.s if Siege.won(town.s) else town.rival.s).salvage
	match job.stage:
		"call":return job.problem if job.problem and job.person<0 else "Calling a scout"
		"deposit":return "Unloading at the Hall"
	return ("Sailing out" if job.stage=="out" else "Sailing home")+"   %d%%"%floori(job.elapsed*100./Siege.CROSSING)

static func card(on,p:Vector2,side,ours:bool,m:Dictionary) -> void:
	var power:int=m.attack if ours else m.defence
	var count:int=m.ours.size() if ours else m.theirs.size()
	var box:=Rect2(p,Vector2(306,172))
	on.plate(box,on.OCEAN)
	var art:=Rect2(p+Vector2(81,11),Vector2(144,102))
	if Siege.fallen(side.s):on.draw_texture_rect(Ruin,art,false)
	else:Pen.miniature(on,"hall",side.s.culture,art)
	on.centered("Your Hall" if ours else "Gullhaven",Rect2(p+Vector2(0,108),Vector2(306,27)),19,on.IVORY,on.display)
	on.centered("%d %s   ·   %d strength"%[count,"guard" if count==1 else "guards",power],Rect2(p+Vector2(0,137),Vector2(306,24)),15,on.GOLD)

static func draw(on) -> void:
	var town=on.game.sim
	var s:Dictionary=town.s
	var fresh:=not s.has("siege")
	var m:Dictionary=Siege.plan(town) if fresh else s.siege
	var box:=Rect2((on.size-Vector2(690,466))/2,Vector2(690,466))
	on.window(box,"Challenge Gullhaven" if fresh else ("Battle of the Halls" if m.stage=="duel" else town.winner()))
	var p:=box.position
	card(on,p+Vector2(27,80),town,true,m)
	card(on,p+Vector2(357,80),town.rival,false,m)
	Pen.icon(on,"sword",p+Vector2(345,164),45)
	var message:String
	var title:String
	var action:="close"
	var label:="Return to the island"
	if fresh:
		var reason:=Siege.reason(town)
		title=reason if reason else Muster.chance(m.attack,m.defence)
		message="One loaf commits your Hall guards. First to three victories wins the race. The losing Hall falls, its island becomes read-only and the winner can take all the Hall’s goods and relics."
		if not on.game.watching and not reason:
			action="challenge"
			label="Stake my Hall"
	elif m.stage=="duel":
		title=status(town)
		message="Each side keeps one sentry at home. The rest fight in pairs when a swordsman and a bowman are available. The winning guards earn a combat promotion."
		label="Resume the battle"
	else:
		var ours:=Siege.won(s)
		var loser:Dictionary=town.rival.s if ours else s
		var b:Dictionary=loser.sites[Siege.G.HOME]
		title=status(town)
		if m.stage=="ruins":
			var count:=0
			for n in b.stock.values():count+=n
			title="%d goods   ·   %d relics in the ruins"%[count,Siege.relics(loser).size()]
			message="Send a scout with a bow to collect the stores by ship. Only the scout’s return to your Hall puts the goods and relics at your disposal." if ours else "Gullhaven will send a ship for your stores. You can still visit both islands and inspect their buildings."
			if ours:
				label="Send recovery ship"
				action="recover"
		elif m.stage=="claimed":
			message="The scout has returned the bow and delivered the stores. Look under Relics in the winning Hall. Two copies of a relic share one benefit."
		else:
			var job:Dictionary=(s if ours else town.rival.s).salvage
			if job.stage in ["out","back"]:
				var ratio:float=job.elapsed/float(Siege.CROSSING)
				var right:bool=ours==(job.stage=="out")
				var x:=lerpf(160.,530.,ratio if right else 1.-ratio)
				var point:=p+Vector2(x,231)
				on.draw_set_transform(point,0,Vector2(1 if right else -1,1))
				Pen.Frames.draw(on,Fleet.FLEETS[s.culture],Fleet.Stage.TRADER*16+job.elapsed%8,Vector2.ZERO,.76)
				on.draw_set_transform(Vector2.ZERO)
			message="The stores stay in the ruins until the ship arrives. On the return trip, cargo counts as goods in transit until the scout checks in at the Hall."
	on.write(title,p.x+27,p.y+289,19,on.MINT,on.heavy)
	on.lines(message,p.x+27,p.y+323,626,17,on.IVORY,24)
	if action!="close":
		on.button(Rect2(p+Vector2(27,394),Vector2(274,46)),"Keep racing" if fresh else "Later","close")
	on.button(Rect2(p+Vector2(356,394),Vector2(307,46)),label,action,true,"","shield" if fresh else "home")
