extends SceneTree

const Sim = preload("../core/voyage.gd")
const Story = Sim.Lanterns
const Disk = preload("saves.gd")
# Hash the ordered playable plots of every pre-landscape chapter. Renewed
# for the equilateral Settlers II lattice (0.12.0 coasts were square-grid).
# The chapters now play on larger islands, but Free play saves from these
# coasts still load.
const SIZES := [1,0,1,2,2]
const MEADOW := [43380241,3707429149,1880131407,286345744,1255632429]

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var disk := Disk.new()
	for i in Story.PORTS.size():
		var c: Dictionary = Story.PORTS[i]
		var town := Sim.new()
		var old: Dictionary = c.settings.duplicate()
		old.erase("landscape")
		old["size"]=SIZES[i]
		town.begin(c.seed,c.mode,Story.culture(i,0),old,old["size"]==2)
		assert(hash(town.s.land.keys().map(Sim.G.seed_key))==MEADOW[i])
		assert(disk.valid(envelope(town.s)))
		town.s.options.landscape = maxi(i,1)
		assert(not disk.valid(envelope(town.s)))
		Story.start(town,i,0)
		var fresh := envelope(town.s)
		assert(disk.valid(fresh))
		if i==0:continue
		fresh.state.options.erase("landscape")
		assert(not disk.valid(fresh))
		town.begin(c.seed,"race",i%4,c.settings)
		for j in 470:town.advance()
		var both := envelope(town.s)
		assert(disk.valid(both))
		var copy := Sim.new()
		copy.restore(bytes_to_var(var_to_bytes(town.s)))
		for j in 275:
			town.advance()
			copy.advance()
		assert(copy.s==town.s)
		both.state.opponent.land[0]=""
		assert(not disk.valid(both))
		both = envelope(town.s)
		for wrong in [false,"3",0,-1,5,1.0,1+i%4]:
			both.state.options.landscape=wrong
			both.state.opponent.options.landscape=wrong
			assert(not disk.valid(both))
	print("PASS all original campaign coasts, new shores, swapped landscape rejection and two-town resumes")
	quit()
