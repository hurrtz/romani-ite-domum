extends SceneTree

const Town=preload("voyage.gd")
const Siege=Town.Siege
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")
var disk:=Disk.new()
var checks:=0

func valid(s:Dictionary) -> bool:
	checks+=1
	return disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func play(seed_value:int,delay:int) -> void:
	var t:=Town.new()
	t.begin(seed_value,"race")
	Modest.shrink(t)
	Modest.shrink(t.rival)
	var s:Dictionary=t.s
	for i in delay:t.advance()
	for shore in [s,t.rival.s]:
		var place:Dictionary=shore.landmarks.values()[0]
		place.found=0
		place.resolved=shore.tick
		place.choice="search"
		place.hall=G.HOME
		shore.sites[G.HOME].stock.gold=17
	t.update_sight()
	t.rival.update_sight()
	assert(valid(s))
	var bread:=t.available(G.HOME,"bread")
	if bread<1:
		assert(Siege.challenge(t)!="")
		s.sites[G.HOME].stock.bread+=1
	assert(Siege.challenge(t)=="")
	assert(Siege.challenge(t)!="" and valid(s))
	var m:Dictionary=s.siege
	var men:=[t.Garrison.living(s).size(),t.Garrison.living(t.rival.s).size()]
	var crews:=[m.ours.size(),m.theirs.size()]
	while m.stage=="duel":
		t.advance()
		if m.elapsed%50==7:assert(valid(s))
	assert(s.tick==delay and t.rival.s.tick==delay)
	assert(0 in [m.ours.size(),m.theirs.size()] and m.ours.size()+m.theirs.size()>0)
	var winner=t if Siege.won(s) else t.rival
	var loser=t.rival if Siege.won(s) else t
	assert(valid(s) and t.winner() and loser.relics.is_empty())
	assert(loser.s.guards.is_empty() and loser.s.burns.has(G.HOME) and loser.s.sites.size()==1 and loser.s.strays.size()>2)
	var side:=0 if winner==t else 1
	assert(winner.Garrison.living(winner.s).size()==men[side]-crews[side]+[m.ours,m.theirs][side].size())
	var spoils:Dictionary=loser.s.sites[G.HOME].stock.duplicate()
	assert(spoils.gold==17)
	for i in 12:t.advance()
	assert(loser.s.sites[G.HOME].stock==spoils and m.stage=="ruins")
	if winner==t:
		var bows:int=s.equipment.bow
		s.equipment.bow=0
		Siege.send(t)
		for i in 15:t.advance()
		assert(s.salvage.person==-1 and valid(s))
		s.equipment.bow=bows
	var replay
	var stages:={}
	for i in 700:
		t.advance()
		if replay:
			replay.advance()
			assert(replay.s==s)
		if m.stage=="claimed":break
		if m.stage!="voyage":continue
		var recovery:Dictionary=winner.s.salvage
		if not stages.has(recovery.stage):
			print(seed_value," ",delay,"  ",t.winner()," ",recovery.stage)
			stages[recovery.stage]=true
			assert(valid(s))
		assert(not winner.s.has("spoils"))
		if recovery.stage in ["back","deposit"]:
			assert(loser.s.sites[G.HOME].stock.is_empty() and recovery.goods==spoils)
			assert(winner.stock_report("gold").moving>=17 and winner.total_stock().gold==34)
			if not replay:
				var broken:=s.duplicate(true)
				(broken.opponent if Siege.won(s) else broken).sites[G.HOME].stock.gold=17
				assert(not valid(broken))
				replay=Town.new()
				replay.restore(bytes_to_var(var_to_bytes(s)))
		else:assert(loser.s.sites[G.HOME].stock==spoils and not recovery.goods)
	assert(m.stage=="claimed" and stages.size()==4 and valid(s))
	assert(winner.amount(G.HOME,"gold")==34 and winner.s.spoils==[0] and winner.relics.size()==1)
	assert(loser.s.tick==winner.s.tick and not loser.total_stock().gold)
	for i in 120:t.advance()
	assert(valid(s) and winner.amount(G.HOME,"gold")==34)

func _init() -> void:
	for seed_value in [144,143]:
		for delay in [0,11,45,138,209]:play(seed_value,delay)
	print("PASS both defeats, in-flight reservations, real scout and bow shortage, frozen ruins, replay, one transfer and %d validations"%checks)
	quit()
