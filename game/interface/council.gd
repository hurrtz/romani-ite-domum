extends "paint.gd"

const Watch = preload("../core/garrison.gd")
const People = preload("../core/communities.gd")
var game
var sim
var totals := {}

func garrison_panel() -> void:
	var cell: int = game.selected
	var b: Dictionary = sim.s.sites[cell]
	var box := Rect2(size/2-Vector2(470,342),Vector2(940,684))
	window(box,Book.NAMES[b.kind]+"   ·   The watch")
	var x := box.position.x
	var y := box.position.y
	var cap: int = Book.GARRISONS[b.kind].capacity
	var here := Watch.roster(sim.s,cell)
	var assigned := Watch.roster(sim.s,cell,true)
	Pen.house(self,b.kind,Vector2(x+87,y+187),0.97)
	write("%d of %d beds filled" % [here.size(),cap],x+158,y+111,21,IVORY,display)
	write("%d on the way   ·   %d at the Hall" % [assigned.size()-here.size(),Watch.roster(sim.s,G.HOME).size()],x+158,y+142,16,FAINT)
	write("Reach   %.1f plots now   /   %.1f at full strength" % [Watch.radius(b.kind,here.size()),Watch.radius(b.kind,cap)],x+158,y+176,16,MINT,heavy)
	write("REQUESTED GUARDS",x+648,y+111,14,GOLD,heavy)
	button(Rect2(x+648,y+128,54,48),"−","staff/-1",false,"Recall a guard to the Hall","",22)
	centered(str(b.beds),Rect2(x+706,y+128,82,48),24,IVORY,display)
	button(Rect2(x+792,y+128,54,48),"+","staff/1",false,"Ask for another guard","",22)
	var left := x+27
	var top := y+208
	for i in cap:
		var row := Rect2(left,top+i*55,540,51)
		plate(row,OCEAN if i < b.beds else INK)
		if i >= assigned.size():
			var vacant := "Waiting for a recruit" if i < b.beds else "Empty bed"
			Pen.icon(self,"shield",row.position+Vector2(30,26),23)
			write(vacant,left+60,row.position.y+32,15,FAINT)
			continue
		var g: Dictionary = assigned[i]
		var rank := Watch.rank(g)
		var traveling: bool = not g.path.is_empty()
		Pen.person(self,sim.s.culture,11,0,Pen.Pose.WALK if traveling else Pen.Pose.IDLE,2,row.position+Vector2(29,43),1.12)
		write(People.citizen(sim.s.culture,g.id),left+60,row.position.y+23,16,IVORY,heavy)
		write("Wins  %d   ·   Practice  %d" % [g.wins,g.trained],left+60,row.position.y+41,13,FAINT)
		write("On the road" if traveling else Watch.RANKS[rank],left+292,row.position.y+31,15,MINT if traveling else GOLD,heavy)
		write("Rank %d   ·   %d XP" % [rank+1,g.xp],left+414,row.position.y+23,14,IVORY)
		progress_bar(Rect2(left+414,row.position.y+31,104,7),1.0 if g.xp == Watch.MAX_XP else float(g.xp%Watch.RANK_STEP)/Watch.RANK_STEP)
	if cap <= 4:
		var y2: float = top+cap*55+6
		var text_x := left+202
		var span := 375-cap*55
		plate(Rect2(left,y2,540,span),INK)
		var present := Watch.radius(b.kind,here.size())
		var map_center := Vector2(left+100,y2+span/2)
		for n in G.near(cell,6.6):
			if not sim.s.land.has(n):
				continue
			var dot := map_center + (G.pos(n)-G.pos(cell))*0.145
			var tint := Color("46624e")
			if sim.territory.has(n):
				tint = Color("7d964c")
			if G.offset(cell).distance_to(G.offset(n)) <= present and present > 0.0:
				tint = Color("c69444")
			draw_rect(Rect2(dot-Vector2(5,3),Vector2(10,6)),tint)
		Pen.house(self,b.kind,map_center+Vector2(0,8),0.38)
		var ty := y2+span/2
		write("Frontier",text_x,ty-38,19,GOLD,display)
		lines("Gold marks land within reach. Each guard after the first adds half a plot. Keep enough staff to cover roads and buildings.",text_x,ty-10,307,15,IVORY,20)
	var right := x+591
	plate(Rect2(right,top,322,381),OCEAN)
	Pen.icon(self,"coin",Vector2(right+34,top+36),35)
	write("Paid practice",right+61,top+44,20,IVORY,display)
	lines("Spend one gold coin for 45 seconds of practice. The least experienced guard gains 1 XP.",right+22,top+83,277,15,IVORY,20)
	var lesson := "Off"
	if b.train:
		if Watch.pupil(sim.s,cell).is_empty():
			lesson = "Waiting for an eligible guard"
		elif sim.amount(cell,"coin") == 0:
			lesson = "Coin on the road" if sim.incoming(cell,"coin") else "Waiting for a coin"
		else:
			lesson = "%d s left" % ceili(Watch.TRAIN_SECONDS-b.drill)
	write(lesson,right+22,top+174,15,GOLD,heavy)
	progress_bar(Rect2(right+22,top+187,277,8),b.drill/Watch.TRAIN_SECONDS)
	button(Rect2(right+21,top+211,280,45),"Stop practice" if b.train else "Start practice","train",b.train)
	lines("Each victory gives every participant 4 XP. Four points earn a new rank, up to Captain.",right+22,top+293,276,15,FAINT,21)
	button(Rect2(x+27,y+612,279,46),"Recruit at barracks","recruit",false,"Find existing barracks or choose a site","shield")
	button(Rect2(x+324,y+612,278,46),"Find coins","stock/coin",false,"See the mint's supply chain","coin")
	button(Rect2(x+621,y+612,292,46),"Return to the island","close",true)
