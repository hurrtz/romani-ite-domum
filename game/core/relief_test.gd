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
					elif cell%3==1:R.grade(s,cell,8,2.4)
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

func roughness(s:Dictionary,site:int) -> float:
	var result:=0.
	for i in 9:result+=absf(R.vertex(s,site,i)-s.rise[site])
	return result

func worksite() -> void:
	var town:=Sim.new()
	town.begin(144,"shore")
	var s:=town.s
	var site:=G.at(-2,2)
	var across:=site+1
	var before:=roughness(s,site)
	var next:=roughness(s,across)
	assert(before>1. and not s.earth.has(site))
	assert(town.build(site,"well")=="")
	var b:Dictionary=s.sites[site]
	assert(Shift.until(town,func():return b.progress>=1.))
	assert(s.people[b.crew[0]].tool=="spade")
	var half:=roughness(s,site)
	assert(half>0. and half<before and next==roughness(s,across))
	assert(s.earth[site][6]>s.earth[site][2])
	var held:PackedByteArray=s.earth[site].duplicate()
	b.paused=true
	for i in 100:town.advance()
	assert(s.earth[site]==held)
	var d:=Disk.new()
	var record:={"version":d.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(d.valid(record))
	for bad in [null,{},[],PackedByteArray(),PackedByteArray([255])]:
		var broken:=record.duplicate(true)
		broken.state.earth[site]=bad
		assert(not d.valid(broken))
	var moved:=record.duplicate(true)
	moved.state.rise[site]+=1
	assert(not d.valid(moved))
	var cancelled:=Sim.new()
	cancelled.restore(bytes_to_var(var_to_bytes(s)))
	assert(cancelled.retire(site)=="")
	assert(Shift.until(cancelled,func():return not cancelled.s.sites.has(site)))
	assert(cancelled.s.earth[site]==held and half==roughness(cancelled.s,site))
	b.paused=false
	assert(Shift.until(town,func():return not Sim.Blueprint.grading(b)))
	assert(roughness(s,site)==0. and s.earth[site]==R.flat())
	assert(roughness(s,across)==next and d.valid(record))
	print("PASS shovel, pause and restored cancellation, total departures from level %.1f to %.1f to zero, adjacent plot preserved"%[before,half])

func _init() -> void:
	surface()
	worksite()
	quit()
