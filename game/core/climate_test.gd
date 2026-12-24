extends SceneTree

# Seasons that matter: who is cold and when, what a bathhouse burns, how
# much slower everybody gets, and how soldiers bear the weather.
const Town=preload("voyage.gd")
const Climate=preload("climate.gd")
const Clash=preload("clash.gd")
const Skirmish=preload("skirmish.gd")
const Mettle=Skirmish.Mettle
const Planner=preload("planner.gd")
const Shift=preload("../tests/shift.gd")
const Crews=preload("../tests/crews.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const Book=Town.Book
const Air=Climate.Air
const DAY:=Climate.DAY

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(land:=0,seasons:=true) -> RefCounted:
	var options:Dictionary=Town.Options.STANDARD.duplicate()
	if land:options.landscape=land
	if seasons:options.seasons=true
	var sim:=Town.new()
	sim.begin_free(144,"village",0,options)
	return sim

func at(sim,day:int) -> void:
	sim.s.tick=day*DAY
	Climate.refresh(sim)

func calendar() -> void:
	# Two days to a season. "." is mild, "c" cold, "h" hot.
	var years:=["......cc...h..cc",".....ccc.....ccc","..........hh....","......cc...h..cc","......cc...h..cc"]
	for land in 5:
		var line:=""
		for day in 16:line+=".ch"[Climate.air_on(land,day)]
		assert(line==years[land],line)
	var sim=town()
	at(sim,7)
	assert(Climate.air(sim.s)==Air.COLD and Climate.coming(sim.s)==Air.COLD)
	at(sim,4)
	assert(Climate.air(sim.s)==Air.MILD and Climate.coming(sim.s)==Air.COLD)
	at(sim,3)
	assert(Climate.coming(sim.s)==Air.MILD)
	at(sim,9)
	assert(Climate.coming(sim.s)==Air.HOT)
	for day in 16:
		var noon:=(day+.5)*Climate.Calendar.DAY
		var air:int=Climate.Calendar.air_at(Climate.year(sim.s),noon)
		assert((air==Air.COLD)==(day%8>=6) and (air==Air.HOT)==(day==11))
	# Without the option nothing changes, whatever the season.
	var old=town(0,false)
	at(old,7)
	assert(Climate.air(old.s)==Air.MILD and Climate.year(old.s)==Climate.Calendar.ALIKE)
	assert(old.can_build(G.at(-5,-1),"bath")!="" and valid(old.s))
	assert(not Town.Options.valid(Town.Options.STANDARD.merged({"seasons":false})) and Town.Options.valid(sim.s.options))

# Snow falls on cold days and nowhere else, and not a drop in a heatwave.
func showers() -> void:
	const Year:=Climate.Calendar
	for island in [144,31]:
		for land in range(-1,5):
			var year:=Vector3i(land,0,2)
			var seen:={}
			for t in range(0,4*8*150):
				var number:=int(Year.cycle(island,t).x)
				var air:=Year.air_at(year,t)
				var fall:=Year.downfall(island,t,year)
				var rain:=Year.rainfall(island,t,year)
				if air==Air.HOT:assert(not fall and not rain)
				if fall:
					var snow:=Year.frozen(island,number,year)
					assert(snow==(Year.air_at(year,Year.onset(island,number))==Air.COLD) and (rain==0.)==snow)
					seen[snow]=true
				if year==Year.ALIKE:assert(fall==Year.falling(Year.cycle(island,t).y) and air!=Air.HOT)
			assert(seen.size()==(1 if land==2 else 2),str([land,seen]))

func bathhouse() -> void:
	var sim=town()
	var cell:=Shift.fit(sim,"bath",G.STEPS[0])
	var b:Dictionary=sim.s.sites[cell]
	assert(b.crew.size()==1 and sim.s.people[b.crew[0]].role=="Bath keeper" and sim.Blueprint.size_of("bath")==sim.Blueprint.Size.MEDIUM)
	# Spring: nothing to do and nothing on order.
	at(sim,0)
	assert(not sim.wanted(cell) and not sim.missing(cell) and sim.status(cell)=="Closed until winter")
	# Autumn: the store fills with whichever fuel the Hall holds more of.
	at(sim,4)
	var hall:Dictionary=sim.s.sites[G.HOME].stock
	hall.log=30
	hall.coal=2
	assert(sim.wanted(cell)=={"log":6})
	hall.coal=40
	assert(sim.wanted(cell)=={"coal":6} and sim.status(cell).contains("logs or coal"))
	sim.s.portions={"coal":{"bath":0}}
	assert(sim.wanted(cell)=={"log":6})
	sim.s.erase("portions")
	b.stock.log=2
	assert(sim.wanted(cell)=={"coal":4} and not sim.missing(cell) and sim.status(cell)=="Ready for winter")
	sim.work(cell)
	assert(not b.has("lit") and b.stock.log==2)
	# Winter: one piece at a time, without a gap between two.
	at(sim,6)
	var cold:=0
	var from:int=sim.s.tick
	for i in 2*Climate.BURN:
		sim.s.tick+=1
		Climate.refresh(sim)
		cold+=int(not sim.cosy)
		sim.work(cell)
	assert(cold==1 and b.output==2+int(b.lit>from+1+2*Climate.BURN) and b.stock.log==0,str([cold,b.output,b.stock]))
	assert(valid(sim.s))
	# Water does not burn, and an empty store goes out.
	b.stock.water=3
	while Climate.lit(sim.s,b):sim.s.tick+=1
	sim.work(cell)
	Climate.refresh(sim)
	assert(not Climate.lit(sim.s,b) and not sim.cosy and b.stock.water==3 and not sim.missing(cell).is_empty())
	at(sim,11)
	sim.work(cell)
	Climate.refresh(sim)
	assert(Climate.lit(sim.s,b) and b.stock.water==2 and sim.wanted(cell)=={"water":6} and sim.status(cell).begins_with("Cools"))
	assert(sim.cosy.has(cell) and sim.cosy.size()==G.within(cell,9).size())
	# What is saved says when the fire goes out, and the rest follows.
	var back:=Town.new()
	back.restore(bytes_to_var(var_to_bytes(sim.s)))
	assert(back.air==Air.HOT and back.cosy==sim.cosy)
	for wrong in [-1,1.5,sim.s.tick+9999]:
		var state:Dictionary=sim.s.duplicate(true)
		state.sites[cell].lit=wrong
		assert(not valid(state))
	var state:Dictionary=sim.s.duplicate(true)
	state.sites[G.HOME].lit=1
	assert(not valid(state))
	# A paused bathhouse goes out as well.
	b.paused=true
	while Climate.lit(sim.s,b):
		sim.s.tick+=1
		sim.work(cell)
	assert(b.stock.water==2)

# How far a building gets in five seconds.
func pace(sim,cell:int) -> float:
	var b:Dictionary=sim.s.sites[cell]
	var before:float=b.progress
	for i in 50:sim.work(cell)
	return b.progress-before

func speed() -> void:
	for kind in ["loom","tanner","potter"]:
		var gains:=[]
		for day in [0,7,11]:
			for warm in [false,true]:
				var sim=town()
				var cell:=Shift.fit(sim,kind,G.STEPS[0])
				at(sim,day)
				if warm:sim.cosy={cell:true}
				gains.append(pace(sim,cell))
				assert(is_equal_approx(sim.pace(cell),gains[-1]/5.),str([kind,day,warm,sim.pace(cell),gains]))
				assert(Climate.hardship(sim,cell)==("" if gains[-1]==gains[0] else "Too cold: half speed" if day==7 else "Too hot: half speed"),str([kind,day,warm,gains,Climate.hardship(sim,cell)]))
		var fire:bool=kind=="potter"
		for i in 6:assert(is_equal_approx(gains[i]/gains[0],.5 if i==4 or i==2 and not fire else 1.),str([kind,gains]))
	# Builders, and a site near a bathhouse.
	var sim=town()
	var cell:=-1
	for n in G.near(G.HOME,7.5):
		if not sim.can_build(n,"loom"):
			cell=n
			break
	assert(sim.build(cell,"loom")=="")
	sim.s.sites[cell].stock=Book.COST.loom.duplicate()
	Shift.staff(sim,cell)
	at(sim,0)
	var usual:=pace(sim,cell)
	at(sim,7)
	assert(is_equal_approx(pace(sim,cell)*2,usual) and Climate.hardship(sim,cell)=="Too cold: half speed")
	sim.cosy={cell:true}
	assert(is_equal_approx(pace(sim,cell),usual))

# The longest step of a carrier on the way to a workshop with a load.
func carrier() -> void:
	var steps:=[]
	for i in 3:
		var sim=town()
		var cell:=Shift.fit(sim,"loom",G.STEPS[0])
		for k in 600:sim.advance()
		at(sim,[0,7,7][i])
		if i==2:sim.cosy=Climate.around(sim.s,[G.HOME])
		sim.s.sites[G.HOME].stock.wool=9
		sim.s.freight.clear()
		sim.request(G.HOME,cell,"wool")
		var longest:=0.
		for k in 300:
			Crews.move(sim)
			for p in sim.s.carriers:longest=maxf(longest,absf(p.velocity))
		steps.append(longest)
	assert(steps[0]>0. and is_equal_approx(steps[1]*2,steps[0]) and is_equal_approx(steps[2],steps[0]),str(steps))

func soldiers() -> void:
	var sim=town()
	# Romans, Saffron League, Fjord Clans, Jade Rivers, Torc Kindred.
	at(sim,7)
	assert(range(5).map(func(c):return Climate.vigour(sim.air,c,false))==[3,3,5,3,4])
	assert(range(5).map(func(c):return Climate.vigour(sim.air,c,true))==[4,4,5,4,4])
	# Three blows to five would be 375; the weaker side always gets two in five.
	var odds:=func(one:int,two:int,sheltered:bool):return Mettle.odds(sim.s,Mettle.NOWHERE,one,two,sheltered)
	assert(odds.call(0,2,false)==400 and odds.call(2,0,true)==556 and odds.call(0,0,false)==500 and odds.call(4,0,false)==571)
	at(sim,11)
	assert(range(5).map(func(c):return Climate.vigour(sim.air,c,false))==[4,5,3,4,3])
	at(sim,0)
	assert(odds.call(0,2,false)==500)
	# The odds shown are the odds fought with.
	for pair in [[3,3,400],[5,3,429],[3,7,600]]:
		var won:=0
		for key in 6000:won+=int(Clash.outcome(key*7919+13,pair[0],pair[1],pair[2]).x>0)
		assert(absf(won/6000.-Clash.chance(pair[0],pair[1],pair[2]))<.025)
		assert(is_equal_approx(Clash.chance(pair[0],pair[1],pair[2])+Clash.chance(pair[1],pair[0],1000-pair[2]),1.))
	for key in 200:assert(Clash.outcome(key,4,5)==Clash.outcome(key,4,5,500))
	# A duel keeps the odds it began with, and a save carries them.
	at(sim,7)
	var one:={"guards":[{"id":0,"rank":0,"wins":0}],"crew":[0],"s":{"seed":1,"culture":0}}
	var two:={"guards":[{"id":0,"rank":0,"wins":0}],"crew":[0],"s":{"seed":2,"culture":2}}
	var fight:=Skirmish.fresh()
	Skirmish.step(sim,sim.front(G.HOME),fight,one,two,1,sim.s.tick)
	assert(fight.duels[0].odds==400 and Skirmish.valid(fight,one,two,1,sim.s.tick))
	var ends:=Skirmish.result(one,two,fight.duels[0])
	at(sim,0)
	assert(Skirmish.result(one,two,fight.duels[0])==ends)
	for wrong in [500,0,1000,"a"]:
		fight.duels[0].odds=wrong
		assert(not Skirmish.valid(fight,one,two,1,sim.s.tick+7*DAY))
	fight=Skirmish.fresh()
	Skirmish.step(sim,sim.front(G.HOME),fight,one,two,1,sim.s.tick)
	assert(not fight.duels[0].has("odds"))

# One letter a season ahead, only to a town that has something to do.
func letter() -> void:
	var sim=town()
	var cell:=Shift.fit(sim,"loom",G.STEPS[0])
	var heard:=func():return sim.notices.filter(func(n):return n.text.contains("bathhouse")).size()
	sim.s.tick=4*DAY-1
	sim.s.tick+=1
	Climate.advance(sim)
	assert(heard.call()==1 and sim.notices[-1].text=="Winter comes in 15 minutes. 1 of 1 workplaces have no bathhouse nearby.",str(sim.notices[-1]))
	sim.s.tick+=1
	Climate.advance(sim)
	at(sim,5)
	Climate.advance(sim)
	assert(heard.call()==1)
	Shift.fit(sim,"bath",G.STEPS[0])
	at(sim,12)
	Climate.advance(sim)
	assert(heard.call()==1 and Climate.survey(sim,Air.COLD)==[[cell],[]])

# A rival wants a bathhouse once three of its workplaces would be cold, in
# their midst, and never more than one for so many.
func rivals() -> void:
	for seasons in [true,false]:
		var options:Dictionary=Town.Options.STANDARD.duplicate()
		if seasons:options.seasons=true
		var sim:=Town.new()
		sim.begin_free(144,"battle",0,options,[{"level":2,"culture":2}])
		var rival=sim.rivals[0]
		var works:=[]
		for i in 6:
			at(rival,3)
			assert(not Planner.lacking(rival,9).has("bath"),"Nothing to prepare for in summer")
			at(rival,5)
			assert(Planner.lacking(rival,9).has("bath")==(seasons and i>=Planner.COLD),str([seasons,i]))
			if i<5:
				var before:Array=rival.s.sites.keys()
				assert(rival.attempt("saw",0),"No plot for number %d"%i)
				for n in rival.s.sites:
					if n not in before:
						rival.s.sites[n].ready=true
						works.append(n)
		if not seasons:continue
		assert(rival.quarter("bath") in works)
		assert(rival.attempt("bath",0))
		# One that is only planned counts already.
		assert(Planner.exposed(rival).size()<Planner.COLD and not Planner.lacking(rival,9).has("bath"))

func _init() -> void:
	calendar()
	rivals()
	showers()
	bathhouse()
	speed()
	carrier()
	soldiers()
	letter()
	print("PASS seasons by landscape, fuel and water, half speed for workshops, builders and carriers, soldiers' odds, rivals' plans, the autumn letter and saves")
	quit()
