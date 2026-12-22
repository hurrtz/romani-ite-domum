extends "../tests/play_scene.gd"

const Log=preload("../core/reports.gd")
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")

func run() -> void:
	start()
	var town=game.sim
	town.begin(144,"village")
	var s:Dictionary=town.s
	# A geologist's find beside a mountain, then the nearest sawmill plot.
	var flag:=Shift.ridge(town)
	Shift.survey(town,flag)
	var finds:Array=s.get("reports",[]).filter(func(e):return e.topic=="Land" and G.hops(e.cell,flag)<=town.Patrol.SEARCH)
	assert(flag>=0 and finds.size()>0)
	var mill:=-1
	for cell in G.near(G.HOME,6.):
		if town.can_build(cell,"saw")=="":
			mill=cell
			break
	assert(town.build(mill,"saw")=="")
	var plot:int=finds[0].cell
	assert(Shift.until(town,func():return s.sites[mill].output>0,3300))
	assert(s.reports.any(func(e):return e.topic=="Town" and e.cell==mill))
	var b:Dictionary=s.sites[mill]
	assert(Log.summary(b).percent>0)
	b.paused=true
	# The last plank still goes out to the flag.
	assert(Shift.until(town,func():return not b.has("errand"),60))
	for i in 600:town.advance()
	assert(Log.summary(b)=={"percent":0,"time":60,"delay":"Paused"})
	var copy:={"kind":"saw","closing":false}
	for i in 60:Log.sample(town,mill,copy,true)
	assert(Log.summary(copy).percent==100 and Log.summary(copy).time==60)
	var disk:=Disk.new()
	var data:={"version":disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(data))
	data.state.reports[0].cell=-1
	assert(not disk.valid(data))
	game.act("ledger")
	await frame("ledger")
	hit("reports")
	await frame("all")
	for topic in ["Town","Council","Watch"]:
		hit("reports/"+topic)
		await frame("filter-"+topic)
		assert(game.reports.filter==topic and game.reports.page==0)
		for row in game.reports.rows(town):assert(row.topic==topic)
	hit("reports/Land")
	await frame("land")
	var old:int=s.reports.size()
	hit("locate/"+str(plot))
	assert(game.center==G.pos(plot) and game.modal=="" and s.reports.size()==old)
	await frame("location")
	game.act("reports")
	await frame("back")
	hit("reports/Workshops")
	await frame("workshops")
	hit("locate/"+str(mill))
	assert(game.selected==mill and game.center==G.pos(mill))
	for i in 90:town.notice("Town",mill,"Sawmill completed")
	assert(s.reports.size()==Log.Limit)
	game.act("reports")
	await frame("history")
	hit("reportpage/1")
	assert(game.reports.page==1)
	print("PASS real survey and construction reports, filtering, location, recent production, paused shop and retention")
	await finish()
