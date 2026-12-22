extends SceneTree

const Sim=preload("voyage.gd")
const Story=Sim.Lanterns
const Gate=Story.Gate
const Disk=preload("../storage/saves.gd")
const G=Sim.G

func _init() -> void:
	var disk:=Disk.new()
	var last:=0
	for port in Story.PORTS.size():
		var town:=Sim.new()
		Story.start(town,port,0)
		var s:=town.s
		var cell:=Gate.at(s)
		var ring:=Gate.ground(cell)
		# Asleep in the fog, on seven points of its own in a clearing.
		assert(ring.size()==7 and ring.all(func(n):return s.land[n]==Gate.LAND))
		assert(s.land.values().count(Gate.LAND)==7)
		for n in G.within(cell,Gate.CLEARING):assert(s.land.get(n)!="tree")
		assert(not Gate.found(s) and not Gate.awake(s) and not town.charted(cell) and not Gate.covers(s,cell))
		# Every chapter's gate lies further out than the one before.
		var gap:=Gate.gap(town)
		assert(gap>last and gap==town.territory.keys().map(func(n):return G.hops(n,cell)).min())
		last=gap
		# Its ground takes nothing, not even once it is ours.
		for n in G.within(cell,2):town.territory[n]=true
		town.border={}
		town.refresh_land()
		for n in ring:
			assert(not town.open_land.has(n) and town.capacity(n)==town.Blueprint.Size.NONE)
			assert(town.can_build(n,"picket")=="The old gate stands here" and town.flag_issue(n))
			assert(not town.Patrol.ground(s).has(n) and not town.Wildlife.clear(s,n))
		town.reindex()
		assert(not town.territory.has(cell))
		# Finding it tells the player and keeps it in sight, no more.
		var other:=town.s.duplicate(true)
		for i in 3:town.advance()
		assert(s.campaign.found<0)
		s.sight[cell]=s.tick
		town.notices.clear()
		town.advance()
		assert(s.campaign.found==s.tick and s.campaign.done<0 and Gate.covers(s,ring[3]))
		assert(town.notices.any(func(n):return n.event=="discovery" and "gate" in n.text))
		assert(town.sees(cell) and s.reports[0].cell==cell)
		var envelope:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
		assert(disk.valid(envelope))
		# The letter's requests never end a chapter, and the gate alone does.
		for i in 40:town.advance()
		assert(s.campaign.done<0 and Story.outstanding(s)==0)
		town.territory[cell]=true
		town.advance()
		assert(s.campaign.done==s.tick and Gate.awake(s) and Gate.gap(town)==0 and Story.outstanding(s)==0)
		var won:int=s.campaign.done
		# Losing the ground later changes nothing.
		town.reindex()
		assert(not town.territory.has(cell))
		for i in 20:town.advance()
		assert(s.campaign.done==won and disk.valid(envelope))
		var copy:=Sim.new()
		copy.restore(bytes_to_var(var_to_bytes(s)))
		assert(Gate.awake(copy.s) and copy.sees(cell))
		# A save with a gate out of place, a piece missing or one too many.
		for bad in 3:
			var wrong:Dictionary=envelope.duplicate(true)
			match bad:
				0:wrong.state.campaign.gate+=1
				1:wrong.state.land[ring[2]]=""
				2:wrong.state.land[cell+3]=Gate.LAND
			assert(not disk.valid(wrong))
		other.erase("campaign")
		assert(not disk.valid({"version":Disk.VERSION,"state":other,"center":Vector2.ZERO,"zoom":1.0}))
	print("PASS five sleeping gates in the fog, their ground, finding, waking on ownership alone, and save checks")
	quit()
