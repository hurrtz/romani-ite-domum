extends SceneTree

const Town = preload("voyage.gd")
const Atlas = Town.Landmarks
const Party = Town.Expedition
const Exchange = Party.Exchange
const G = Town.G
const Disk = preload("../storage/saves.gd")
const Partner = preload("../tests/partner.gd")

func _init() -> void:
	preserve_last_mule()
	for culture in preload("res://core/communities.gd").NAMES.size():
		var town := Town.new()
		var pair := Partner.meet(town,culture)
		Partner.ally(town,pair,"offer" if culture%2==0 else "battle")
		# Keep the five imported fish in the measured inventory between
		# visits. Residents still haul cargo while supper orders are off.
		town.s.sites[town.of_kind("terrace")].paused=true
		var survey: Dictionary = pair.place.duplicate()
		var guards: int = town.s.guards.size()
		var permits := {}
		for round_id in 4:
			assert(pair.place.get("trades",0)==round_id)
			permits[Exchange.deal(pair.place).name] = true
			exchange(town,pair)
			for key in survey:
				assert(pair.place[key]==survey[key])
			assert(town.s.guards.size()==guards and town.relics.size()==1)
		assert(permits.size()==3)
		check_cancel(town,pair)
	print("PASS all 15 rotating trades, donkeys, cargo ledger, recall, gifts, repeat visits and save phases")
	quit()

func preserve_last_mule() -> void:
	var town := Town.new()
	var pair := Partner.meet(town)
	Partner.ally(town,pair)
	# Exercise a spare road crew exactly when a free mule enters the Hall.
	for key in town.sections.owner:
		town.s.fortified[key] = true
	for key in town.sections.owner:town.s.paving[key]=true
	town.Relay.harness(town)
	assert(town.s.carriers.any(func(p):return town.PackTrains.capacity(town.s,p)>town.PackTrains.assigned(p).size()))
	assert(Party.begin(town,pair.cell,pair.post,"caravan")=="")
	Partner.add(town,{"mule":1})
	var teams: int = town.s.team
	town.Relay.harness(town)
	assert(town.s.team==teams and town.available(G.HOME,"mule")==1)
	assert(Party.cancel(town)=="")
	town.Relay.harness(town)
	assert(town.s.team==teams+1 and town.amount(G.HOME,"mule")==0)

func check_cancel(town, pair: Dictionary) -> void:
	var cell: int = pair.cell
	var post: int = pair.post
	assert(Party.begin(town,cell,post,"caravan")=="")
	Partner.add(town,{"mule":1})
	for i in 80:
		town.advance()
		if town.amount(post,"mule"):
			break
	assert(town.amount(post,"mule")>0 or town.incoming(post,"mule")==1)
	assert(town.s.mission.stage=="packing")
	var stock: Dictionary = town.total_stock()
	var mule_total: int = stock.mule+town.s.team
	assert(Party.cancel(town)=="")
	for i in 900:
		town.advance()
		if town.s.freight.is_empty() and town.s.tick%5==0:
			break
	assert(town.amount(post,"mule")==0 and pair.place.trades==4)
	assert(town.amount(G.HOME,"mule")+town.s.team==mule_total)
	assert(town.total_stock().get("coin",0)==stock.coin)

func exchange(town, pair: Dictionary) -> void:
	var e: Dictionary = pair.place
	var deal := Exchange.deal(e)
	var outward := Exchange.packs(e,false)
	var back := Exchange.packs(e,true)
	var post: int = pair.post
	var cell: int = pair.cell
	assert(Party.begin(town,cell,post,"caravan",1,[0])!="")
	assert(Party.begin(town,cell,post,"caravan")=="")
	assert(Party.supplies(town.s)==outward)
	Partner.add(town,outward)
	var start: Dictionary = town.total_stock()
	start.mule+=town.s.team
	var final := start.duplicate()
	for good in outward:
		final[good]-=outward[good]
	for good in back:
		final[good]+=back[good]
	var checked := {}
	var disk := Disk.new()
	var copy := Town.new()
	copy.restore(bytes_to_var(var_to_bytes(town.s)))
	for i in 2400:
		var m: Dictionary = town.s.mission
		if m.is_empty():
			break
		var stage: String = m.stage
		if not checked.has(stage):
			var envelope := {"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(envelope),stage)
			var bad := envelope.duplicate(true)
			bad.state.mission.pack={"mule":5}
			assert(not disk.valid(bad))
			bad = envelope.duplicate(true)
			bad.state.landmarks[cell].trades=-1
			assert(not disk.valid(bad))
			assert(town.s==copy.s)
			copy.restore(bytes_to_var(var_to_bytes(town.s)))
			checked[stage]=true
		if stage!="packing":
			assert(Party.cancel(town)!="")
			assert(m.pack==(back if stage=="back" else outward))
			for item in m.pack:
				var record: Dictionary = town.stock_report(item)
				assert(record.moving==m.pack[item])
				assert(record.free+record.held+record.moving+record.booked==town.total_stock()[item])
		var actual: Dictionary = town.total_stock()
		actual.mule+=town.s.team
		assert(actual==(final if stage=="back" else start))
		assert(not town.s.has("shells"))
		town.advance()
		copy.advance()
	assert(checked.size()==4 and town.s.mission.is_empty() and copy.s==town.s)
	assert(town.s.report.result=="caravan")
	assert(not deal.bring.is_empty() and e.trades>0)
	var total: Dictionary = town.total_stock()
	total.mule+=town.s.team
	assert(total==final)
	for good in back:
		assert(town.amount(post,good)==back[good])
	for i in 1300:
		town.advance()
		if town.s.tick%5==0 and town.s.freight.is_empty():
			break
	for good in back:
		assert(town.amount(post,good)==0)
	assert(town.s.freight.is_empty())
