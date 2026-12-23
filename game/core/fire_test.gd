extends SceneTree

const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const Fire=Town.Fire

func _init() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"shore")
	var s:=sim.s
	var cell:=G.at(-3,0)
	var gate:=cell+G.SIDE
	assert(sim.build(cell,"lodge",false,G.SIDE)=="")
	assert(sim.retire(cell)=="" and not s.has("burns"))
	# A building site leaves no fire either, however far it has come.
	sim.put(cell,"lodge",false,true,G.SIDE)
	s.sites[cell].progress=20.
	sim.reindex()
	assert(sim.retire(cell)=="" and not s.has("burns") and not s.sites.has(cell))
	assert(Fire.CLEAR==616 and Fire.FLAMES==410)
	sim.put(cell,"lodge",true,true,G.SIDE)
	s.sites[cell].stock.log=4
	sim.reindex()
	assert(not sim.connected(cell))
	assert(sim.retire(cell)=="" and not sim.count("lodge") and not s.sites.has(cell))
	assert(sim.can_build(cell,"lodge",false,G.SIDE).begins_with("Burning"))
	var disk:=Disk.new()
	var save:={"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}
	assert(disk.valid(save))
	s.burns[cell].start+=1
	assert(not disk.valid(save))
	s.burns[cell].start-=1
	for i in Fire.FLAMES:
		sim.advance()
	assert(sim.can_build(cell,"lodge",false,G.SIDE).begins_with("Cooling"))
	assert(not sim.capacity(cell) and not sim.road_point(cell) and sim.add_flag(cell)!="")
	assert(disk.valid(save))
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	for i in Fire.CLEAR-Fire.FLAMES:
		assert(not sim.open_land.has(cell))
		sim.advance()
		copy.advance()
	assert(s==copy.s and not s.has("burns") and s.markers.has(gate))
	assert(sim.build(cell,"lodge",false,G.SIDE)=="")
	douse()
	showers()
	print("PASS dry fire, rain, snow, save and recovery, flag retention and the full cooling period")
	quit()

# Seed 144 has rain from 91 to 113 game seconds. Destroy a finished
# workshop just before it arrives, then save while the flames die back.
func douse() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"shore")
	var cell:=G.at(-3,0)
	var s:=sim.s
	for i in 900:sim.advance()
	sim.put(cell,"lodge",true,true,G.SIDE)
	sim.reindex()
	assert(sim.retire(cell)=="")
	var fire:Dictionary=s.burns[cell]
	var forecast:=Fire.remaining(s.seed,s.tick,0)
	var started:int=s.tick
	var disk:=Disk.new()
	var save:={"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.}
	assert(not fire.has("soaked") and disk.valid(save))
	for i in 10:sim.advance()
	assert(Fire.age(fire,s.tick)==10)
	for i in 30:sim.advance()
	var wet:int=fire.soaked
	assert(wet>0 and disk.valid(save))
	for bad in [-1,0.5,Fire.FLAMES]:
		fire.soaked=bad
		assert(not disk.valid(save))
	fire.soaked=wet
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	while Fire.age(fire,s.tick)<Fire.FLAMES:
		sim.advance()
		copy.advance()
	var burning:int=s.tick-started
	assert(burning>40 and burning<110)
	assert(Fire.age(fire,s.tick)==Fire.FLAMES and s==copy.s)
	assert(Fire.status(s,cell)=="Cooling embers. The ground clears in 1:02")
	assert(forecast==burning+Fire.CLEAR-Fire.FLAMES)
	assert(disk.valid(save))
	for i in Fire.CLEAR-Fire.FLAMES:
		assert(not sim.open_land.has(cell) and not sim.road_point(cell))
		sim.advance()
		copy.advance()
	assert(not s.has("burns") and s==copy.s)
	assert(sim.build(cell,"lodge",false,G.SIDE)=="")
	print("Rain reached the plot after 10 ticks, rubble at %d, cleared at %d"%[burning,forecast])

func showers() -> void:
	var sim:=Town.new()
	sim.begin_free(144,"shore")
	var s:=sim.s
	var cell:=G.at(-3,0)
	# The last two seconds of a shower help without finishing the fire.
	s.tick=1110
	Fire.ignite(s,cell,"lodge")
	var fire:Dictionary=s.burns[cell]
	for i in 20:sim.advance()
	var wet:int=fire.soaked
	assert(wet>0 and Fire.age(fire,s.tick)<Fire.FLAMES)
	for i in 15:sim.advance()
	assert(fire.soaked==wet and Fire.age(fire,s.tick)==35+wet)
	# The eighth shower starts at 945 seconds, in winter.
	s.tick=9490
	assert(sim.raining() and sim.season()==3)
	Fire.ignite(s,cell,"lodge")
	for i in 50:sim.advance()
	assert(Fire.age(s.burns[cell],s.tick)==50)
	assert(Fire.remaining(s.seed,s.tick,50)==Fire.CLEAR-50)
	# Once the rain is steady even the lightest shower puts out a new
	# blaze within 18 real seconds. Heavier showers finish sooner.
	var slow:=0
	var quick:=Fire.FLAMES
	for seed in 90:
		var tick:=(104-seed%45)*Town.HZ
		var duration:=Fire.remaining(seed,tick,0)-(Fire.CLEAR-Fire.FLAMES)
		slow=maxi(slow,duration)
		quick=mini(quick,duration)
	assert(quick>=35 and slow<=60 and slow-quick>15)
	print("Blaze in steady rain across 90 seeds: %d to %d ticks"%[quick,slow])
