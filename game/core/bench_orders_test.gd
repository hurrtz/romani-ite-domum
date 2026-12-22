extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
const Modest = preload("../tests/modest.gd")

func envelope(s:Dictionary,version:=Disk.VERSION) -> Dictionary:
	return {"version":version,"state":s,"center":Vector2.ZERO,"zoom":1.}

func _init() -> void:
	var disk:=Disk.new()
	for kind in ["smith","toolwright"]:
		var sim:=Town.new()
		sim.begin(144,"village")
		Modest.shrink(sim)
		var s:=sim.s
		for site in s.sites.values():site.paused=true
		var cell:=Shift.fit(sim,kind,G.SIDE)
		var b:Dictionary=s.sites[cell]
		var kit:="axe" if kind=="smith" else "rod"
		var cargo:="kit/"+kit
		s.equipment[kit]=0
		var site:=sim.of_kind("lodge" if kind=="smith" else "pier")
		s.sites[site].paused=false
		var stock:Dictionary=s.sites[G.HOME].stock
		stock.iron=24
		stock.board=24
		b.paused=true
		assert(Shift.until(sim,func():return s.sites[site].get("lacking")==kit,20))
		assert(not s.equipment[kit] and not s.has("tool_orders"))
		# Settlers II tools are drawn by lot, so a player orders the one missing.
		sim.Residents.toggle(sim,kit)
		b.paused=false
		assert(Shift.until(sim,func():return b.has("making"),600))
		assert(b.making==kit and b.output==0 and b.progress>0)
		assert(disk.valid(envelope(s)))
		var bad:=s.duplicate(true)
		bad.sites[cell].making="rod" if kind=="smith" else "axe"
		assert(not disk.valid(envelope(bad)))
		var replay:=Town.new()
		replay.restore(bytes_to_var(var_to_bytes(s)))
		var seen:={}
		for i in 2000:
			sim.advance()
			replay.advance()
			for q in s.freight.values():
				if q.good!=cargo:continue
				assert(q.from==cell and q.to==G.HOME)
				# Hiring runs a few ticks after the tool arrives; meanwhile the
				# bench may already send a replacement for its empty shelf.
				if s.equipment[kit]:continue
				var stage:="shelf" if not q.aboard else ("flag" if q.has("slot") else "road")
				if not seen.has(stage):
					seen[stage]=true
					assert(disk.valid(envelope(s)))
					bad=s.duplicate(true)
					bad.freight.values().filter(func(order):return order.good==cargo)[0].good="kit/invalid"
					assert(not disk.valid(envelope(bad)))
			if s.sites[site].has("crew"):break
		# Settlers II: the smith sets the finished tool down at his flag at
		# once (economy.carry_out), so it never waits on the shelf.
		assert(seen.has_all(["road","flag"]),str(seen))
		assert(s==replay.s and s.sites[site].has("crew") and disk.valid(envelope(s)))
		assert(s.equipment[kit]==1 and sim.Residents.unclaimed(s,kit)==0)
		assert(not b.stock.get(cargo,0))
		# An issue can immediately trigger replenishment of the empty shelf.
		if b.get("making")==kit:assert(sim.ToolOrders.supply(s)[kit]==1)
		assert(not sim.total_stock().has("nails") and not sim.total_stock().has("peg"))
	print("PASS two missing tools requested, made and carried through a flag before issue, exact replay and invalid cargo rejection")
	quit()
