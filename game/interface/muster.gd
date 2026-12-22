extends RefCounted

const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")
const Pen = preload("../view/brush.gd")

static func chance(own: int,other: int) -> String:
	var p := Party.estimate(own,other)
	if p==0.0:
		return "Cannot win at this strength"
	if p==1.0:
		return "Enough to win every round"
	var number := "<1%" if p<.01 else (">99%" if p>.99 else "%d%%" % roundi(p*100))
	return "Estimated win chance   "+number

static func draw(on) -> void:
	var state = on.game.council
	var s: Dictionary = on.sim.s
	var e: Dictionary = s.landmarks[state.cell]
	var games: bool = state.approach=="games"
	var vs := Party.opponent(e,state.approach)
	var crew: Array = state.selected()
	var roster:Array=Party.muster(s,state.post) if games else state.force.ids
	var pages:=ceili(roster.size()/float(state.PAGE))
	var first:int=state.company_page*state.PAGE
	var visible:=roster.slice(first,first+state.PAGE)
	var power := Party.strength(s,crew,not games)
	var count := crew.size()
	var h := 718.0-maxi(0,7-maxi(4,roster.size()))*42
	var page := Rect2(on.size/2-Vector2(508,h/2),Vector2(1016,h))
	var back := "review"
	on.window(page,("Play at %s?" if games else "March to %s?") % Atlas.NAMES[e.id],back)
	var x := page.position.x
	var y := page.position.y
	var floor_y := page.end.y
	var advice:="Choose your party. Leave at least one sentry at the post." if games else "Choose soldiers from any nearby garrison."
	var risk:Array=[] if games else state.exposed(s)
	if risk:
		var names:=[]
		for post in risk.slice(0,2):names.append(Book.NAMES[s.sites[post].kind]+" · "+Atlas.direction(post))
		advice="Exposed to capture    "+", ".join(names)+("  +%d more"%(risk.size()-2) if risk.size()>2 else "")
	on.write(advice,x+27,y+104,16,on.ORANGE if risk else on.IVORY)
	if games:
		on.button(Rect2(x+747,y+76,241,40),"Most experienced","strongest",false,"Restore the strongest available party","shield",15)
	else:
		on.button(Rect2(x+618,y+76,181,40),"Veterans first","strongest",false,"Send the highest ranks, nearest first at a tie","",15)
		on.button(Rect2(x+807,y+76,181,40),"Recruits first","recruits",false,"Keep veterans at home and train new guards","",15)
	var left := x+27
	var right := x+618
	var span := h-219
	on.plate(Rect2(right,y+132,371,span),on.OCEAN)
	var home: String = Book.NAMES[s.sites[state.post].kind] if games else "Nearby"
	on.write("%s   ·   %d going, %d staying" % [home,count,roster.size()-count],left,y+158,19,on.GOLD,on.display)
	if pages>1:
		on.button(Rect2(left+412,y+128,39,39),"‹","company/-1")
		on.centered("%d / %d"%[state.company_page+1,pages],Rect2(left+452,y+128,78,39),15)
		on.button(Rect2(left+531,y+128,39,39),"›","company/1")
	for i in visible.size():
		var id:int=visible[i]
		var g: Dictionary = s.guards[id]
		var at := Vector2(left,y+179+i*64)
		var tile := Rect2(at,Vector2(570,59))
		var going := crew.has(id)
		var hot: bool = on.register(tile,"crew/%d"%id,"Stay at the post" if going else "Send this guard")
		on.plate(tile,on.GOLD if hot else on.BRASS if going else on.LINE)
		on.plate(tile.grow(-1),on.JADE if going else on.OCEAN)
		var role: int = Pen.WATCH[Guard.identity(s,g)%Pen.WATCH.size()]
		Pen.person(on,g.get("origin",s.culture),role,0,Pen.Pose.IDLE,0,at+Vector2(29,51),1.29)
		on.write(Guard.full_name(s,g),at.x+64,at.y+25,17,on.IVORY,on.heavy)
		on.write("%s   ·   %d XP"%[Guard.title(s,g),g.xp],at.x+64,at.y+46,14,on.FAINT)
		on.write(Party.unit(g),at.x+270,at.y+25,16,on.IVORY)
		on.write(Book.NAMES[s.sites[g.station].kind]+" · "+Atlas.direction(g.station),at.x+270,at.y+46,13,on.FAINT)
		on.write("Going" if going else "Staying",at.x+424,at.y+35,16,on.GOLD if going else on.FAINT,on.heavy)
		var toggle := at+Vector2(538,30)
		on.draw_circle(toggle,11,on.INK)
		on.draw_arc(toggle,10,0,TAU,32,on.GOLD if going else on.LINE,1.3,true)
		if going:
			on.draw_polyline(PackedVector2Array([toggle+Vector2(-5,0),toggle+Vector2(-1,4),toggle+Vector2(6,-4)]),on.GOLD,2.4,true)
	if roster.size()<=4:
		var low := y+183+roster.size()*64
		var height := floor_y-low-88
		on.plate(Rect2(left,low,570,height),on.INK)
		var art := Rect2(left+10,low+4,108,height-9)
		Pen.miniature(on,s.sites[state.post].kind,s.culture,art,1.08)
		on.lines("Keep a sentry at the games post." if games else "Take every guard if you wish. An opponent can claim an empty post before the company returns.",left+127,low+height*.5-12,426,15,on.FAINT,21)
	var col := right+22
	var top := y+171
	on.write("Strength    %d    to    %d" % [power,vs],col,top,21,on.IVORY,on.display)
	var percent := Party.estimate(power,vs)
	var tint: Color = on.MINT if percent>=.5 else on.ORANGE
	on.progress_bar(Rect2(col,top+18,327,10),percent if count else 0)
	on.write(chance(power,vs) if count else "Select at least one guard",col,top+60,16,tint,on.heavy)
	on.lines("First to three rounds wins. Either side can gain or lose up to two points per round. Your party wins ties.",col,top+96,328,16,on.IVORY,22)
	Pen.icon(on,"ration",Vector2(col+20,top+178),31)
	on.write(Book.quantity("ration",count),col+44,top+184,17,on.GOLD,on.heavy)
	if games:
		Pen.icon(on,"meal",Vector2(col+20,top+216),29)
		Pen.icon(on,"cider",Vector2(col+58,top+216),31)
		on.write("1 meal and 1 cider",col+88,top+222,16,on.GOLD,on.heavy)
		on.lines("Food is spent on departure. Win for a medal and 2 XP each up to %s."%Guard.highest(on.sim.s),col,top+260,326,16,on.IVORY,22)
	else:
		var ours:=Party.support(s,crew)
		var theirs:=Party.pairs(Party.defenders(e))
		on.write("Sword & bow pairs     %d vs %d"%[ours,theirs],col,top+221,16,on.MINT,on.heavy)
		on.lines("Pairs from the same post add 1 strength. Each post packs its own food. Victory earns 4 XP each.",col,top+249,325,15,on.IVORY,21)
	if roster.size()>=6:
		Pen.miniature(on,"outpost",e.id-Atlas.CULTURE,Rect2(col,top+322,328,span-370),1.35)
	on.button(Rect2(x+27,floor_y-71,303,46),"Back to council",back)
	on.button(Rect2(x+342,floor_y-71,255,46),"See provisions","stock/ration",false,"Open supply and demand","ration")
	var confirm := Rect2(right,floor_y-71,371,46)
	if count>0:
		on.button(confirm,"Send %d guard%s"%[count,"" if count==1 else "s"],"send",true)
	else:
		on.plate(confirm,on.OCEAN)
		on.centered("Select guards to continue",confirm,16,on.FAINT)
