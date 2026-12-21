extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G
const R=Sim.Relief
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func surface() -> void:
	var sim:=Sim.new()
	var options:=Sim.Options.STANDARD.duplicate()
	var peak:=0
	var tested:=0
	var gap:=64.
	var cliffs:=0
	for region in 5:
		G.Options.choose_coast(options,region)
		for size in 3:
			options["size"]=size
			for number in [144,960,913996,1145,0]:
				sim.begin(number,"village",region%4,options)
				var s:=sim.s
				assert(s.rise==R.form(s) and s.rise[G.HOME]==0)
				var top:=0
				for cell in s.land:
					top=maxi(top,s.rise[cell])
					if G.coast(s.land,cell):assert(s.rise[cell]==0)
					# Meadow stays gentle; only edges on a mountain are steep, and
					# there more than three steps can lie between neighbours.
					for d in G.AXES+[1+G.SIDE]:
						var change:=absi(s.rise[cell]-s.rise[cell+d])
						var steep:=rock(s,cell) and rock(s,cell+d)
						assert(change<=(R.STEEP if steep else R.MAX_STEP))
						if change>3*Sim.Lots.ALTITUDE:cliffs+=1
					# Only house-sized sites are levelled, never on a mountain.
					if number!=144 or rock(s,cell):continue
					if cell%3==0:s.earth[cell]=R.flat()
					elif cell%3==1:s.earth[cell]=PackedByteArray([0,40,80,120,160,200,240,255,100])
				assert(top>15 and top<=R.SUMMIT,str([number,region,size,top]))
				peak=maxi(top,peak)
				if number!=144:continue
				for cell in s.land:
					var v:=G.offset(cell)
					var point:=G.pos(cell)+Vector2(posmod(cell,37)-18,posmod(cell,17)-9)
					var screen:=R.lift(s,point)
					assert(R.pos(s,cell).distance_to(R.lift(s,G.pos(cell)))<.001)
					assert(R.flatten(s,screen).distance_to(point)<.025)
					assert(G.pick(R.flatten(s,screen))==cell)
					for k in 9:
						var x:=int(v.x*3)+k%3-1
						var y:=int(v.y*3)+floori(k/3.)-1
						var rise:=R.sample(s,x+1,y+1)-R.sample(s,x,y)
						gap=minf(gap,64./3.-rise)
						assert(gap>.1,str([cell,v,k,rise]))
					tested+=1
	assert(cliffs>0)
	print("PASS 75 relief maps, %d inverse picks, %.2f minimum vertical triangle span, %d highest summit, %d mountain edges over three steps"%[tested,gap,peak,cliffs])

static func rock(s:Dictionary,cell:int) -> bool:
	var T:=Sim.Geology.Terrain
	return T.touches(s,cell,T.MOUNTAIN) or T.touches(s,cell,T.SNOW) or T.touches(s,cell,T.LAVA)

# An open plot that takes a house-sized building, with uneven ground
# beside it (or level ground when asked) away from its flag.
func plot(town,kind:String,uneven:bool) -> Array:
	var order:Array=town.open_land.keys()
	order.sort_custom(func(a,b):return G.distance_squared(a,G.HOME)<G.distance_squared(b,G.HOME))
	for cell in order:
		if town.can_build(cell,kind)!="":continue
		var link:Array=town.Entrances.plan(town,cell,true,town.Entrances.AUTO,kind)
		if Sim.Blueprint.uneven(town.s,cell,kind,link[1]-cell)==uneven:return [cell,link[1]-cell]
	return []

# Permanent levelling as in RttR: a house-sized site on uneven ground
# sends a leveller who sets the five points beside it, all but the flag,
# to the site's height for good. Huts and level sites start building.
func worksite() -> void:
	var town:=Sim.new()
	town.begin(144,"shore")
	var s:=town.s
	var d:=Disk.new()
	var hut:=plot(town,"well",false)
	assert(town.build(hut[0],"well")=="")
	assert(not Sim.Blueprint.grading(s.sites[hut[0]]) and s.sites[hut[0]].progress==0. and Sim.Blueprint.grade("well")==0)
	var flat:=plot(town,"mill",false)
	if flat:
		assert(town.build(flat[0],"mill")=="")
		assert(not Sim.Blueprint.grading(s.sites[flat[0]]) and s.sites[flat[0]].progress==Sim.Blueprint.grade("mill"))
	var found:=plot(town,"mill",true)
	assert(found,"no uneven medium plot")
	var site:int=found[0]
	var flag:int=site+found[1]
	var ring:=Sim.Blueprint.ring(found[1])
	var heights:={}
	for n in G.FAN:heights[site+n]=s.rise[site+n]
	assert(town.build(site,"mill")=="")
	var b:Dictionary=s.sites[site]
	assert(Sim.Blueprint.grading(b) and b.facing==found[1] and Sim.Blueprint.grade("mill")==13)
	assert(Shift.until(town,func():return b.progress>=4.))
	assert(s.people[b.crew[0]].tool=="spade")
	assert(s.levelled.size()<=2 and s.rise[flag]==heights[flag])
	var record:={"version":d.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(d.valid(record))
	b.paused=true
	var held:PackedByteArray=s.rise.duplicate()
	for i in 100:town.advance()
	assert(s.rise==held)
	for bad in [null,{},[],PackedByteArray(),PackedByteArray([255])]:
		var broken:=record.duplicate(true)
		broken.state.earth[site]=bad
		assert(not d.valid(broken))
	var moved:=record.duplicate(true)
	moved.state.rise[site]+=1
	assert(not d.valid(moved))
	if s.levelled:
		var undone:=record.duplicate(true)
		undone.state.levelled.clear()
		assert(not d.valid(undone))
	# Work already done stays when the site is given up; nothing burns.
	var cancelled:=Sim.new()
	cancelled.restore(bytes_to_var(var_to_bytes(s)))
	assert(cancelled.retire(site)=="")
	assert(not cancelled.s.get("burns",{}).has(site))
	assert(Shift.until(cancelled,func():return not cancelled.s.sites.has(site)))
	assert(cancelled.s.rise==held)
	b.paused=false
	assert(Shift.until(town,func():return not Sim.Blueprint.grading(b)))
	for n in ring:
		if s.land.has(site+n) and not G.coast(s.land,site+n):assert(s.rise[site+n]==s.rise[site])
	assert(s.rise[flag]==heights[flag] and s.earth[site]==R.flat())
	var changed:=0
	for n in heights:
		if heights[n]!=s.rise[n]:
			changed+=1
			assert(s.levelled[n]==s.rise[site])
	assert(changed>0 and changed==s.levelled.size())
	assert(d.valid(record) and s.rise==R.surface(s))
	# The new heights count for plot sizes and walking at once.
	var steep:=0
	for n in ring:
		if absi(heights[site+n]-s.rise[site])>2*Sim.Lots.ALTITUDE:steep+=1
	print("PASS %d points levelled for good beside a mill (%d were steep), flag untouched, huts and level sites skip the leveller"%[changed,steep])

func _init() -> void:
	surface()
	worksite()
	quit()
