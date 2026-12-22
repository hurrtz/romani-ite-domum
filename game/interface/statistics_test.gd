extends "../tests/play_scene.gd"

const Annals = preload("../core/annals.gd")
const Statistics = preload("statistics.gd")
const Disk = preload("../storage/saves.gd")

func press(key: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}

func run() -> void:
	start()
	var sim = game.sim
	sim.begin(144,"village")
	game.set_speed(0)
	var s: Dictionary = sim.s
	records(sim,s)
	await pages(sim,s)
	await two_towns()
	print("PASS statistics: entries every 30 seconds in four charts, counters, both pages, two towns in one chart")
	await finish()

# Thirty seconds at normal speed are a hundred ticks.
func records(sim, s: Dictionary) -> void:
	assert(Annals.STEP==100 and not s.has("annals") and Annals.valid(s))
	assert(Annals.line(sim,0).size()==1)
	sim.advance()
	assert(s.annals.charts.map(func(chart):return chart.size())==[1,1,1,1])
	var first: PackedInt32Array = s.annals.charts[0][0]
	assert(first[Annals.PEOPLE]==sim.population() and first[Annals.BUILDINGS]==s.sites.size() and first[Annals.LAND]==sim.territory.size())
	assert(first[Annals.COINS]==0 and first[Annals.BEATEN]==0 and first[Annals.WORK]==0)
	assert(first[Annals.GOODS]==sim.total_stock().values().reduce(func(a,b):return a+b,0))
	while s.tick<400:sim.advance()
	assert(s.annals.charts.map(func(chart):return chart.size())==[5,2,1,1])
	# A soldier is worth a point more with every rank.
	var before := Annals.might(s)
	assert(before==s.guards.size())
	s.guards[0].rank += 2
	assert(Annals.might(s)==before+2)
	s.guards[0].rank -= 2
	# What is made counts from step to step, tools by their own tally.
	var logs: int = Annals.NAMES.size()
	s.made.log = s.made.get("log",0)+7
	Annals.count(s,"tools")
	Annals.count(s,"beaten")
	var now := Annals.entry(sim)
	assert(now[logs]-s.annals.charts[0][-1][logs]==7 and now[logs+Annals.TOOLS]==1 and now[Annals.BEATEN]==1)
	assert(Disk.new().valid(envelope(s)))
	# The charts keep thirty steps, and the longest reaches back sixteen hours.
	var row: PackedInt32Array = s.annals.charts[0][-1]
	for span in 4:
		s.annals.charts[span].clear()
		for i in Annals.KEPT+1:
			var old := row.duplicate()
			old[Annals.LAND] = 100+i*i/6
			old[Annals.WORK] = 20+(i*7)%60
			old[Annals.BEATEN] = i/9
			for k in Annals.MADE.size():old[logs+k] = i*(k%4)+(i*i/20 if k%3==0 else 0)
			s.annals.charts[span].append(old)
	s.tick = Annals.step(3)*40
	s.made.clear()
	for k in Annals.MADE.size():
		var total: int = s.annals.charts[3][-1][logs+k]+k%3
		if k==Annals.TOOLS:s.annals.tools = total
		else:s.made[Annals.MADE[k][2][0]] = total
	sim.advance()
	for span in 4:
		var points := Annals.line(sim,span)
		assert(s.annals.charts[span].size()==Annals.KEPT+1 and points.back()[0]==0)
		assert(points.front()[0]<=Annals.KEPT*Annals.step(span) and points.size()==Annals.KEPT+1)
	assert(Annals.step(3)*Annals.KEPT*3/10==16*3600)
	assert(Disk.new().valid(envelope(s)))
	var broken: Dictionary = s.duplicate(true)
	broken.annals.charts[2][0].resize(4)
	assert(not Annals.valid(broken))

func pages(sim, s: Dictionary) -> void:
	press(KEY_G)
	await frame("town")
	assert(game.modal=="statistics")
	for i in Annals.NAMES.size():
		hit("figure/%d"%i)
		await frame("figure-%d"%i)
		assert(Statistics.figure==i)
	hit("figure/0")
	for i in 4:
		hit("span/%d"%i)
		await frame("span-%d"%i)
		assert(Statistics.span==i)
	hit("statistics/goods")
	await frame("goods")
	assert(Statistics.page=="goods" and game.modal=="statistics")
	hit("close")
	assert(game.modal=="")
	assert(Statistics.ceiling(3)==4 and Statistics.ceiling(37)==40 and Statistics.ceiling(101)==200 and Statistics.ceiling(1000)==1000)
	assert(Statistics.past(100)=="1 min ago" or Statistics.past(100)=="Less than a minute ago")
	assert(Statistics.past(0)=="Now" and Statistics.past(12000)=="1 h ago" and Statistics.past(15000)=="1 h 15 min ago")
	Statistics.page = "town"
	Statistics.span = 0
	# The menu and the ledger lead here as well.
	for from in ["menu","ledger"]:
		game.act(from)
		await frame(from)
		hit("statistics")
		assert(game.modal=="statistics")
		game.act("close")

func two_towns() -> void:
	game.sim.begin(144,"race")
	for i in 1500:game.sim.advance()
	assert(game.sim.rival.s.annals.charts[0].size()==16)
	game.act("statistics")
	await frame("rivals")
	assert(Statistics.towns(game.hud).size()==2)
