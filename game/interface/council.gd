extends "paint.gd"

const Partners = preload("partners.gd")
const Watch = preload("../core/garrison.gd")
const Calendar = preload("../core/calendar.gd")
const People = preload("../core/communities.gd")
var game
var sim
var totals := {}

func garrison_panel() -> void:
	var cell: int = game.selected
	var b: Dictionary = sim.s.sites[cell]
	# The nine rows of a fortress need a taller window.
	var tall := 28 if Book.GARRISONS[b.kind].capacity>7 else 0
	var box := Rect2(size/2-Vector2(470,342+tall/2.),Vector2(940,684+tall))
	window(box,Book.NAMES[b.kind]+"   ·   Staffing and ranks")
	var x := box.position.x
	var y := box.position.y
	var cap: int = Book.GARRISONS[b.kind].capacity
	var here := Watch.roster(sim.s,cell)
	var assigned := Watch.roster(sim.s,cell,true)
	Pen.house(self,b.kind,Vector2(x+87,y+187),sim.s.culture,0.97)
	write("%d of %s filled" % [here.size(),Book.numbered(cap,"bed")],x+158,y+111,21,IVORY,display)
	var change := Watch.incoming(sim.s,cell)
	var waiting := "%d on the way   ·   %d in reserve" % [assigned.size()-here.size(),Watch.standby(sim,cell).size()]
	if not change.is_empty():
		waiting = "Relief on the way  ·  "+Watch.full_name(sim.s,change)
	write(waiting,x+158,y+142,16,FAINT)
	write("Reach   %d plots now   /   %d from the first guard" % [Watch.radius(b.kind,here.size()),Watch.radius(b.kind,cap)],x+158,y+176,16,MINT,heavy)
	write("GUARDS WANTED",x+648,y+111,14,GOLD,heavy)
	button(Rect2(x+648,y+128,54,48),"−","staff/-1",false,"Send a guard home","",22)
	centered(str(b.beds),Rect2(x+706,y+128,82,48),24,IVORY,display)
	button(Rect2(x+792,y+128,54,48),"+","staff/1",false,"Ask for another guard","",22)
	if b.has("fixed"):button(Rect2(x+782,y+88,130,32),"As ordered","unfix",false,"Follow the town orders again","",15)
	else:button(Rect2(x+782,y+88,130,32),"Town orders","priorities/military",false,"How full the garrisons of the town are","",15)
	var left := x+27
	var top := y+208
	var pitch:=mini(55,floori((398.+tall)/cap))
	for i in cap:
		var row := Rect2(left,top+i*pitch,540,pitch-3)
		plate(row,OCEAN if i < b.beds else INK)
		if i >= assigned.size():
			var vacant := "Waiting for a recruit" if i < b.beds else "Empty bed"
			Pen.icon(self,"shield",row.position+Vector2(30,26),23)
			write(vacant,left+60,row.position.y+32,15,FAINT)
			continue
		var g: Dictionary = assigned[i]
		var rank := Watch.rank(g)
		var deployed: bool = game.sim.s.mission.get("stage","packing")!="packing" and g.id in sim.s.mission.get("crew",[])
		var traveling: bool = not g.path.is_empty() or deployed
		Pen.person(self,g.get("origin",sim.s.culture),Pen.WATCH[Watch.identity(sim.s,g)%Pen.WATCH.size()],0,Pen.Pose.WALK if traveling else Pen.Pose.IDLE,2,row.position+Vector2(29,43),1.12)
		Pen.icon(self,g.get("arm","sword"),row.position+Vector2(268,16),23)
		write(Watch.full_name(sim.s,g),left+60,row.position.y+23,16,IVORY,heavy)
		var biography := Book.numbered(g.wins,"win")
		if g.get("medals",0)>0:
			biography += " · "+Book.numbered(g.medals,"medal")
		if g.get("origin",sim.s.culture) != sim.s.culture:
			biography = Atlas.NAMES[g.origin+Atlas.CULTURE]+"  ·  "+biography
		write(biography,left+60,row.position.y+41,12 if length_of(biography,13)>223 else 13,FAINT)
		write(Watch.title(sim.s,g),left+288,row.position.y+31,13 if Watch.title(sim.s,g).length()>14 else 15,GOLD,heavy)
		var status := ("On mission" if deployed else "On the road") if traveling else "On duty"
		write(status,left+426,row.position.y+23,14,MINT if traveling else IVORY)
		# One stud for each coin that raised this guard.
		for step in Watch.TOP:
			var stud := Vector2(left+431+step*15,row.position.y+35)
			draw_circle(stud,5,GOLD if step<g.rank else INK)
			draw_arc(stud,5,0,TAU,20,BRASS if step<g.rank else LINE,1.2,true)
	if cap <= 4:
		var y2: float = top+cap*pitch+6
		var text_x := left+202
		var span := 375-cap*pitch
		plate(Rect2(left,y2,540,span),INK)
		var present := Watch.radius(b.kind,here.size())
		var map_center := Vector2(left+100,y2+span/2)
		for n in G.within(cell,6):
			if not sim.s.land.has(n):
				continue
			var dot := map_center + (G.pos(n)-G.pos(cell))*0.145
			var tint := Color("46624e")
			if sim.territory.has(n):
				tint = Color("7d964c")
			if G.hops(cell,n) <= present and present > 0:
				tint = Color("c69444")
			draw_rect(Rect2(dot-Vector2(5,3),Vector2(10,6)),tint)
		Pen.house(self,b.kind,map_center+Vector2(0,8),sim.s.culture,0.38)
		var ty := y2+span/2
		write("Frontier",text_x,ty-38,19,GOLD,display)
		var advice := "Gold marks land within reach. The first guard claims all of it, counted in steps. Keep a guard here to hold roads and buildings."
		if b.kind=="picket":
			advice = "Gold marks land claimed by the first sentry. One of them always stays."
		lines(advice,text_x,ty-10,307,15,IVORY,20)
	var right := x+591
	plate(Rect2(right,top,322,381),OCEAN)
	Pen.icon(self,"coin",Vector2(right+34,top+36),35)
	write("Coins and ranks",right+61,top+44,20,IVORY,display)
	lines("Each coin promotes one guard of every rank below %s."%Watch.highest(sim.s),right+22,top+83,277,15,IVORY,20)
	var held: int = sim.available(cell,"coin")
	var lesson := ""
	var pupils := Watch.pupils(sim.s,cell)
	if b.has("promotion"):
		lesson = "%s in %d s" % [Book.numbered(pupils.size(),"promotion"),ceili((b.promotion.at-sim.s.tick)*Calendar.REAL_SECONDS/Calendar.HZ)]
	elif held:
		lesson = "Nobody here can rise further"
	elif not b.coins:
		lesson = "Deliveries stopped"
	else:
		lesson = "Coin on the road" if sim.incoming(cell,"coin") else "Waiting for a coin"
	write(lesson,right+22,top+152,15,GOLD,heavy)
	progress_bar(Rect2(right+22,top+162,277,6),Watch.lesson(sim.s,b))
	for i in Watch.COINS[b.kind]:
		var slot := Vector2(right+34+i*30,top+189)
		if i<held:Pen.icon(self,"coin",slot,25)
		else:draw_arc(slot,9,0,TAU,28,LINE,1.4,true)
	button(Rect2(right+21,top+211,280,45),"Stop coins" if b.coins else "Accept coins","coins",b.coins,"Send no more coins here" if b.coins else "Let carriers bring coins here")
	if EngineHouse.platform(b):
		button(Rect2(right+21,top+276,280,45),"Catapult" if b.has("engine") else "Build catapult","catapult",false,"Open the siege engine at this garrison","stone")
		write(EngineHouse.ready(sim,cell) if b.has("engine") else "Requires a stationed guard",right+24,top+350,14,FAINT)
	else:
		lines("This building keeps %s in store. A promotion takes 5 to 20 seconds."%Book.numbered(Watch.COINS[b.kind],"coin"),right+22,top+293,276,15,FAINT,21)
	button(Rect2(x+27,y+612+tall,222,46),"Train recruits","recruit",false,"Find the drill hall or choose a site for one","shield")
	button(Rect2(x+260,y+612+tall,172,46),"Find coins","stock/coin",false,"See the mint's supply chain","coin")
	button(Rect2(x+443,y+612+tall,224,46),"Change of watch","change",false,"Swap a guard with a reserve from the Hall","person")
	button(Rect2(x+678,y+612+tall,234,46),"Return to the island","close",true)

const Atlas = preload("../core/landmarks.gd")
const Allies = preload("../core/allies.gd")
const Party = preload("../core/expedition.gd")

func council_panel() -> void:
	var box := Rect2(size/2-Vector2(526,363),Vector2(1052,726))
	window(box,"Council of the four shores")
	var x := box.position.x
	var y := box.position.y
	var s: Dictionary = sim.s
	var state = game.council
	var joined := Atlas.joined(s)
	button(Rect2(x+457,y+13,201,39),"Treasury    %d / %d" % [sim.relics.size(),s.landmarks.size()],"treasury",false,"Inspect your relics and the benefits they bring","chest")
	Pen.icon(self,"treaty",Vector2(x+700,y+34),33)
	write("United on day %d" % Calendar.day(s.united_tick) if joined == 3 else "%d / 3 neighbours united" % joined,x+725,y+41,18,MINT if joined==3 else GOLD,heavy)
	write("%d guards   ·   %d in reserve" % [s.guards.size(),s.guards.filter(func(g):return G.hub(s,g.station) and g.path.is_empty()).size()],x+27,y+99,16,IVORY,heavy)
	var status := "Unite the four shores by agreement or battle."
	if not s.mission.is_empty():
		status = "%s   ·   %s" % [Atlas.NAMES[s.landmarks[s.mission.cell].id],Party.status(s.mission)]
	elif s.has("report"):
		status = s.report.label
	write(status,x+380,y+99,16,GOLD,heavy)
	var i := 0
	for key in s.landmarks:
		var place: Dictionary = s.landmarks[key]
		var unknown: bool = place.found < 0
		var cache: bool = place.id < Atlas.CULTURE
		var row := Rect2(x+25,y+122+i*84,325,78)
		var focus: bool = key == state.cell
		var hot := register(row,"landmark/%d" % key)
		plate(row,GOLD if focus else LINE)
		plate(row.grow(-1),JADE if focus or hot else OCEAN)
		var desc := Atlas.direction(key)
		var title: String = Atlas.NAMES[place.id]
		var pos := row.position
		if unknown:
			title = "Buried cache" if cache else "Distant lights"
			Pen.icon(self,"chest" if cache else "home",pos+Vector2(37,39),36)
			desc += "   ·   Rumour"
		else:
			if cache:
				Pen.cache(self,place.id,9 if place.resolved>=0 else 0,pos+Vector2(40,56 if place.id==Atlas.TRADE else 46),.68)
			else:
				Pen.miniature(self,"outpost",place.id-Atlas.CULTURE,Rect2(pos+Vector2(9,8),Vector2(62,62)),1.0)
			if key == s.mission.get("cell"):
				desc = Party.status(s.mission)
			elif place.resolved >= 0:
				desc = Atlas.RELICS[place.id] if cache else "Trade or play games"
			else:
				desc += "   ·   Discovered"
		write(title,pos.x+80,pos.y+32,18,GOLD if focus else IVORY,display)
		write(desc,pos.x+80,pos.y+56,15,FAINT)
		if place.resolved >= 0:
			Pen.relic(self,place.id,pos+Vector2(293,39),50)
		i += 1
	var panel := Rect2(x+372,y+122,654,498)
	plate(panel,LINE)
	plate(panel.grow(-1),OCEAN)
	if s.landmarks[state.cell].found < 0:
		rumour(panel.position,state)
	else:
		contact(panel.position,state,s.landmarks[state.cell])
	button(Rect2(x+25,y+649,325,50),"Train recruits","recruit",false,"Find the drill hall or choose a site for one","shield")
	button(Rect2(x+372,y+649,303,50),"Build a guardhouse","choose/post",false,"Extend your border","home")
	button(Rect2(x+690,y+649,336,50),"Return to the island","close",true)

func rumour(p: Vector2, state) -> void:
	var x := p.x
	var y := p.y
	var cell: int = state.cell
	var origin := p + Vector2(327,134)
	var goal := G.pos(cell).normalized()
	draw_circle(origin,105,DEEP)
	for i in 16:
		var dir := Vector2.from_angle(PI*i/8)
		draw_line(origin+dir*(72 if i%4==0 else 85),origin+dir*94,BRASS,2)
	draw_arc(origin,95,0,TAU,90,BRASS,1.5,true)
	draw_arc(origin,73,0,TAU,90,LINE,1,true)
	centered("N",Rect2(origin-Vector2(16,123),Vector2(32,26)),15,GOLD)
	var side := goal.orthogonal()
	draw_colored_polygon(PackedVector2Array([origin+goal*78,origin+side*14,origin-side*14]),GOLD)
	draw_colored_polygon(PackedVector2Array([origin-goal*61,origin+side*14,origin-side*14]),Color("bf6841"))
	draw_circle(origin,8,INK)
	draw_circle(origin,5,IVORY)
	centered("Explore the "+Atlas.direction(cell).to_lower(),Rect2(x+20,y+250,614,36),24,IVORY,display)
	lines("Bring this place inside your border by staffing a barracks, guardhouse, watchtower or fortress. The first guard claims land on arrival.",x+50,y+319,558,17,IVORY,24)
	var hint := "No clear approach. Open a path or extend an existing claim."
	var title := "Plan a guardhouse"
	if not state.suggestion.is_empty():
		var plan: Dictionary = state.suggestion
		hint = "%s   ·   %d guard%s needed" % [Book.NAMES[plan.kind],plan.staff,"" if plan.staff == 1 else "s"]
		title = "Inspect this garrison" if plan.placed else "Show suggested site"
	centered(hint,Rect2(x+15,y+378,624,30),16,GOLD)
	button(Rect2(x+150,y+423,354,48),title,"frontier",true)

func contact(p: Vector2, state, e: Dictionary) -> void:
	var x := p.x
	var y := p.y
	var m: Dictionary = sim.s.mission
	var village: bool = e.id >= Atlas.CULTURE
	var byline: String = People.NAMES[e.id-Atlas.CULTURE] if village else "Buried treasure"
	if village:
		Pen.miniature(self,"outpost",e.id-Atlas.CULTURE,Rect2(p+Vector2(14,11),Vector2(121,104)))
	else:
		Pen.cache(self,e.id,9 if e.resolved>=0 else 0,p+Vector2(76,94 if e.id==Atlas.TRADE else 78),1.18)
	write(Atlas.NAMES[e.id],x+150,y+54,24,IVORY,display)
	write(byline+"   ·   "+Atlas.direction(state.cell),x+150,y+84,15,FAINT)
	button(Rect2(x+477,y+35,152,42),"Show on map","showland",false,"Centre the camera here")
	if village and e.resolved>=0:
		write(Allies.status(sim,state.cell),x+150,y+107,15,MINT if Allies.linked(sim,state.cell) else ORANGE)
		Partners.standing(self,p,e)
		if not m.is_empty():
			in_progress(p,state,m)
		elif not state.posts.is_empty():
			Partners.prepare(self,p,state,e)
		else:
			outside_border(p,"No garrison of yours reaches this village. Staff one near it to send a caravan or a team.")
		return
	plate(Rect2(x+20,y+127,614,104),DEEP)
	Pen.relic(self,e.id,p+Vector2(73,178),100)
	write(Atlas.RELICS[e.id],x+125,y+(157 if village else 164),19,GOLD,heavy)
	write(Atlas.description(e.id),x+125,y+(190 if village else 206),15,IVORY)
	if village:write("Its people also bring %s to your flag."%Allies.wares(e),x+125,y+215,15,IVORY)
	var gift: Dictionary = Atlas.REWARDS[e.id]
	var index := 0
	for good in gift:
		var pos := p+Vector2(408+index*73,157)
		Pen.icon(self,good,pos,27)
		write("+%d" % gift[good],pos.x+18,pos.y+6,15,MINT,heavy)
		register(Rect2(pos-Vector2(16,16),Vector2(66,32)),"stock/"+good,Book.GOODS[good])
		index += 1
	if e.resolved >= 0:
		var result := "Treasure recovered"
		centered(result,Rect2(x+10,y+263,634,42),23,MINT,display)
		var note := "Your community keeps this relic for the rest of the voyage."
		lines(note,x+53,y+345,554,17,IVORY,24)
		button(Rect2(x+49,y+419,270,48),"Inspect supplies","ledger")
		button(Rect2(x+333,y+419,270,48),"See this relic","treasury",true,"","chest")
	elif not m.is_empty():
		in_progress(p,state,m)
	elif state.post<0:
		outside_border(p)
	else:
		prepare_party(p,state,e,village)

func outside_border(p: Vector2, why := "This place is outside your border. Bring it within reach of a staffed garrison before sending anyone.") -> void:
	lines(why,p.x+47,p.y+306,550,18,IVORY,25)
	button(Rect2(p.x+154,p.y+414,346,48),"Plan the frontier","frontier",true)

func in_progress(p: Vector2, state, m: Dictionary) -> void:
	var x := p.x
	var y := p.y
	var site: Dictionary = sim.s.landmarks[m.cell]
	var line: String = Party.TITLES[m.choice]+"   ·   "+Party.status(m)
	if m.cell != state.cell:
		line = "Party committed to " + Atlas.NAMES[site.id]
	centered(line,Rect2(x+15,y+251,624,41),21,IVORY,display)
	if m.stage == "packing":
		var missing: Dictionary = Party.missing(sim)
		var status:String=Party.progress(sim.s) if m.has("scout") else ("Ready to go" if missing.is_empty() else "Waiting for "+Book.label(missing))
		centered(status,Rect2(x+20,y+304,614,30),16,GOLD)
		var i := 0
		for good in missing:
			button(Rect2(x+28+i*201,y+350,193,40),Book.GOODS[good],"stock/"+good,false,"Follow this supply",good)
			i+=1
		button(Rect2(x+24,y+422,284,48),"Cancel order","recall")
		button(Rect2(x+320,y+422,307,48),"See departure point","inspect/%d"%m.post,true)
	else:
		var desc := "The party will bring the result back to its post."
		if m.choice=="search":desc="The relic takes effect when the chest reaches the Hall."
		if m.choice=="caravan":
			desc = ("Bringing home    " if m.stage=="back" else "Travelling    ")+Book.label(m.pack)
			Partners.goods(self,p+Vector2(26,365),m.pack)
		if m.has("rally"):
			desc = "The guards are gathering at the gate."
		elif m.choice in Party.MATCHES:
			desc = "Rounds won    %d  –  %d" % [Party.score(m),m.rounds.count(false)]
		centered(desc,Rect2(x+15,y+311,624,41),17,MINT)
		button(Rect2(x+156,y+421,342,48),"Follow the party","journey",true)

func prepare_party(p: Vector2, state, e: Dictionary, village: bool) -> void:
	var x := p.x
	var y := p.y
	var b: Dictionary = sim.s.sites[state.post]
	var source: String = Book.NAMES[b.kind] + "   ·   " + Atlas.direction(state.post)
	if state.approach=="battle":
		var n:int=state.force.paths.size()
		write("%d available   ·   %d nearby garrison%s"%[state.maximum(),n,"" if n==1 else "s"],x+26,y+264,16,IVORY,heavy)
	else:
		write("From   "+source,x+26,y+264,16,IVORY,heavy)
	if state.approach!="battle" and state.posts.size()>1:
		button(Rect2(x+441,y+238,185,36),"Next garrison","switchpost")
	if not village:
		lines("A carrier walks straight to the cache and brings the chest home. The relic takes effect on arrival.",x+44,y+326,554,17,IVORY,24)
		button(Rect2(x+156,y+421,342,48),"Send carrier","send",true,"Collect the chest from the founding Hall","chest")
		return
	var battle: bool = state.approach == "battle"
	button(Rect2(x+26,y+286,295,41),"Persuade","approach/offer",not battle,"Send a gift to the village","treaty")
	button(Rect2(x+331,y+286,295,41),"Battle","approach/battle",battle,"Send guards to win the village","shield")
	if not battle:
		write("An agreement also brings one new guard.",x+27,y+359,16,IVORY)
		var index := 0
		var cost := Party.cost(e.id,"offer",0)
		for good in cost:
			button(Rect2(x+26+202*index,y+373,193,39),"%d %s" % [cost[good],Book.GOODS[good]],"stock/"+good,false,"Follow this supply",good,15)
			index+=1
		button(Rect2(x+156,y+431,342,46),"Send an offer","send",true)
	elif state.squad < 1:
		lines("No guards have an open route. Check the roads or wait for the change of watch.",x+31,y+362,574,16,IVORY)
		button(Rect2(x+156,y+419,342,46),"Inspect garrison","inspect/%d"%state.post,true)
	else:
		var strength := Party.strength(sim.s,state.selected())
		var defence:=Party.opponent(e,"battle")
		write("Strength   %d vs %d" % [strength,defence],x+28,y+364,17,MINT if strength >= defence else ORANGE,heavy)
		button(Rect2(x+338,y+342,46,38),"−","squad/-1")
		centered("%d guard%s" % [state.squad,"" if state.squad==1 else "s"],Rect2(x+388,y+342,183,38),16)
		button(Rect2(x+580,y+342,46,38),"+","squad/1")
		write("Coins at the post raise ranks and strength.",x+27,y+406,15,IVORY)
		var total:int=state.maximum()
		var steps:=mini(total,4)
		var w:=294./steps
		for i in range(1,steps+1):
			var count:=floori(float(i*total)/steps)
			var label:="All" if count==total else str(count)
			button(Rect2(x+338+(i-1)*w,y+388,w-6,33),label,"party/%d"%count,state.squad==count,"Select %d of %d guards"%[count,total],"",15)
		button(Rect2(x+26,y+431,239,46),Book.quantity("ration",state.squad),"stock/ration",false,"Follow this supply","ration")
		button(Rect2(x+278,y+431,348,46),"Review expedition","send",true)

func relief_panel() -> void:
	var s: Dictionary = sim.s
	var state = game.council
	var here := Watch.roster(s,game.selected)
	var standby := Watch.standby(sim,game.selected)
	var rows := clampi(maxi(here.size(),standby.size()),3,state.PAGE)
	if here.is_empty() or standby.is_empty():
		rows = state.PAGE
	var height: float = 714 - (state.PAGE-rows)*55
	var box := Rect2(size/2-Vector2(490,height*.5),Vector2(980,height))
	var x := box.position.x
	var y := box.position.y
	var station: String = s.sites[game.selected].kind
	var pages := ceili(standby.size()/float(state.PAGE))
	window(box,"Change of watch","garrison")
	write("Choose who goes home and who takes over. Your border stays where it is.",x+27,y+96,17,IVORY)
	write(Book.NAMES[station]+"   ·   "+str(here.size())+" on duty",x+27,y+146,19,GOLD,display)
	write("In reserve   ·   "+str(standby.size())+" available",x+504,y+146,19,GOLD,display)
	if pages>1:
		button(Rect2(x+787,y+115,40,40),"‹","page/-1",false,"Previous reserves","",22)
		centered("%d / %d" % [state.reserve_page+1,pages],Rect2(x+830,y+115,80,40),16)
		button(Rect2(x+913,y+115,40,40),"›","page/1",false,"Next reserves","",22)
	var skip: int = state.reserve_page*state.PAGE
	draw_line(Vector2(x+490,y+119),Vector2(x+490,box.end.y-165),LINE)
	guard_list(Vector2(x+27,y+165),here,"depart",state.outgoing)
	guard_list(Vector2(x+504,y+165),standby.slice(skip,skip+state.PAGE),"reserve",state.reserve)
	if here.is_empty():
		Pen.house(self,station,Vector2(x+252,y+340),s.culture,1.15)
		centered("Request guards in Staffing and ranks.",Rect2(x+26,y+390,450,42),16,FAINT)
	if standby.is_empty():
		Pen.house(self,"hall",Vector2(x+730,y+340),s.culture,1.15)
		lines("No guards are waiting at the Hall. Train recruits at the drill hall or reduce the requested guard count at another post.",x+563,y+406,340,16,IVORY,22)
	var issue := Watch.relief_issue(sim,game.selected,state.outgoing,state.reserve)
	var instruction := issue
	if issue=="":
		instruction = "%s will return when %s arrives." % [Watch.full_name(s,s.guards[state.outgoing]),Watch.full_name(s,s.guards[state.reserve])]
	y = box.end.y-714
	plate(Rect2(x+26,y+565,928,46),INK)
	centered(instruction,Rect2(x+26,y+565,928,46),17,MINT if issue=="" else GOLD)
	button(Rect2(x+27,y+634,264,52),"Staffing and ranks","garrison")
	button(Rect2(x+303,y+634,276,52),"Train recruits","recruit",false,"","shield")
	var confirm := Rect2(x+591,y+634,362,52)
	if issue=="":
		button(confirm,"Send replacement","relieve",true,"The current guard leaves only after relief arrives")
	else:
		plate(confirm,INK)
		centered("Send replacement",confirm,16,LINE)

func guard_list(at: Vector2, guards: Array, action: String, chosen: int) -> void:
	for i in guards.size():
		var g: Dictionary = guards[i]
		var row := Rect2(at+Vector2(0,i*55),Vector2(449,51))
		var hot := register(row,action+"/"+str(g.id))
		var picked: bool = chosen==g.id
		plate(row,GOLD if picked else (BRASS if hot else LINE))
		plate(row.grow(-1),JADE if picked else OCEAN)
		var origin: int = g.get("origin",sim.s.culture)
		var role: int = Pen.WATCH[Watch.identity(sim.s,g)%Pen.WATCH.size()]
		Pen.person(self,origin,role,0,Pen.Pose.IDLE,2,row.position+Vector2(30,44),1.1)
		write(Watch.full_name(sim.s,g),at.x+60,row.position.y+23,16,IVORY,heavy)
		write(Party.unit(g)+"  ·  "+People.NAMES[origin],at.x+60,row.position.y+41,13,FAINT)
		write(Watch.title(sim.s,g),at.x+272,row.position.y+23,13 if Watch.title(sim.s,g).length()>14 else 15,MINT,heavy)
		write(Book.numbered(g.wins,"win"),at.x+272,row.position.y+41,14,FAINT)
		draw_circle(row.position+Vector2(419,25),9,INK)
		if picked:
			draw_circle(row.position+Vector2(419,25),6,GOLD)

const EngineHouse=preload("../core/catapult.gd")
const Onager=preload("../view/onager.gd")

func catapult_panel() -> void:
	var cell:int=game.selected
	var b:Dictionary=sim.s.sites[cell]
	var box:=Rect2(size/2-Vector2(374,295),Vector2(748,590))
	window(box,Book.NAMES[b.kind]+"   ·   Catapult")
	var p:=box.position
	plate(Rect2(p+Vector2(24,83),Vector2(700,123)),OCEAN)
	Onager.engine(self,p+Vector2(102,169),2.15,1.,1.,true)
	var reason:=EngineHouse.ready(sim,cell)
	write(reason if reason else "Loaded and ready",p.x+182,p.y+121,21,GOLD,display)
	lines("One stone per shot   ·   Range 13 plots   ·   70% chance to hit. Firing provokes a counterattack.",p.x+182,p.y+152,513,16,IVORY,22)
	if not b.has("engine"):
		write("Materials",p.x+38,p.y+260,22,IVORY,display)
		var x:=p.x+54
		for good in EngineHouse.COST:
			Pen.icon(self,good,Vector2(x,p.y+306),32)
			write(Book.quantity(good,EngineHouse.COST[good]),x+30,p.y+313,17,IVORY,heavy)
			x+=202
		lines("A stationed guard assembles the frame when supplies arrive. Each hit weakens the defenders or frees a captured garrison.",p.x+38,p.y+381,642,17,FAINT,25)
		button(Rect2(p+Vector2(387,511),Vector2(335,51)),"Order catapult","engine",true,"Request materials and assemble the engine","stone")
	else:
		var list:=EngineHouse.targets(sim.s,cell)
		write("Visible targets",p.x+30,p.y+243,21,IVORY,display)
		if b.engine.work<EngineHouse.BUILD:
			progress_bar(Rect2(p+Vector2(212,232),Vector2(288,10)),float(b.engine.work)/EngineHouse.BUILD)
		if list.is_empty():
			lines("No enemy positions in sight. A scout or a lookout can reveal targets beyond your border.",p.x+33,p.y+319,640,17,FAINT,25)
		if game.battery_page:button(Rect2(p+Vector2(591,214),Vector2(58,38)),"‹","aimpage/-1")
		var first:int=game.battery_page*4
		if list.size()>first+4:button(Rect2(p+Vector2(659,214),Vector2(58,38)),"›","aimpage/1")
		for i in mini(4,list.size()-first):
			var dest:int=list[first+i]
			var e:Dictionary=sim.s.landmarks.get(dest,{})
			var text:String="Free "+Book.NAMES[sim.s.sites[dest].kind] if not e else "%s  ·  Defence %d"%[Atlas.NAMES[e.id],Party.opponent(e,"battle")]
			var row:=p+Vector2(28,263+i*57)
			plate(Rect2(row,Vector2(692,52)),INK)
			write(text,row.x+16,row.y+34,16,IVORY,heavy)
			write("%.1f plots"%EngineHouse.Response.distance(cell,dest),row.x+350,row.y+34,15,FAINT)
			if not reason:button(Rect2(row+Vector2(490,5),Vector2(192,42)),"Fire","fire/"+str(dest),true,"Launch one stone","stone")
		button(Rect2(p+Vector2(387,511),Vector2(335,51)),"Return to the island","close",true)
	button(Rect2(p+Vector2(26,511),Vector2(332,51)),"Staffing and ranks","garrison")
