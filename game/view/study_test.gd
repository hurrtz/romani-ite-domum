extends "../tests/play_scene.gd"

# The scholar writes while there is something to study and the goods for it,
# thinks otherwise, never jumps from one to the other, and a road paved to
# order is drawn as far as it is laid.
const Shift=preload("../tests/shift.gd")
const Study=preload("study.gd")
const Roads=preload("roads.gd")
const Research=Study.Research
const SCENE=Study.SCENE

class Page extends RefCounted:
	var model
	var elapsed:=0.
	var fraction:=0.

# Four ticks and one picture a time, as at normal speed.
func film(page:Page,cell:int,count:int) -> Array:
	var list:=[]
	for i in count:
		page.elapsed+=1./Study.RATE
		page.fraction+=1./(Study.RATE*.3)
		while page.fraction>=1.:
			page.fraction-=1.
			page.model.advance()
		list.append(Study.frame(page,cell,page.model.s.sites[cell]))
	return list

func writing(f:int) -> bool:
	return f in range(1,SCENE.WORK+1)

func scholar(culture:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",culture,{"size":2,"resources":2,"supplies":2})
	Research.bring(sim)
	var cell:int=Shift.fit(sim,"academy",G.STEPS[0])
	var b:Dictionary=sim.s.sites[cell]
	var page:=Page.new()
	page.model=sim
	Study.waits.clear()
	assert(film(page,cell,40).all(func(f):return f>SCENE.WORK+SCENE.RISE),"Nothing chosen, nothing written")
	b.stock={"leather":4,"board":4}
	assert(Research.study(sim,"salvage")=="")
	# The hand comes down to the desk, then the pen goes on line by line.
	var reel:=film(page,cell,SCENE.RISE+90)
	var first:=range(reel.size()).filter(func(i):return writing(reel[i]))[0] as int
	assert(first in range(SCENE.RISE-1,SCENE.RISE+2),str(reel.slice(0,14)))
	for i in range(first+1,reel.size()):
		var step:int=reel[i]-reel[i-1]
		assert(writing(reel[i]) and (step in range(0,4) or step<-200),str([culture,i,reel[i-1],reel[i]]))
	assert(reel[-1]-reel[first]>40 or reel.min()<reel[first])
	# Out of goods it rests; a paused house too.
	b.paused=true
	reel=film(page,cell,60)
	assert(reel.slice(SCENE.RISE+1).all(func(f):return f>SCENE.WORK+SCENE.RISE) and not writing(reel[0]))
	assert(SCENE.PER_BANK*5<=SCENE.COLUMNS*SCENE.ROWS and 1+SCENE.WORK+SCENE.RISE+SCENE.PONDER<=SCENE.PER_BANK)
	# In the game the same figure stands at the desk, from every side.
	b.paused=false
	for turn in 2:
		game.replace_game(sim,G.pos(cell),3.,turn*3)
		game.set_speed(0)
		game.hidden_ui=true
		await frame("scholar-%d-%d"%[culture,turn])

func street() -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village")
	Research.bring(sim)
	Research.learn(sim,"paving")
	var line:Array=sim.sections.lines.filter(func(way):return way.size()>2 and sim.Patrol.bare(sim.s,way)>1).front()
	assert(sim.Patrol.pave(sim,line[1])=="")
	var trip:Dictionary=sim.s.patrols.values()[0]
	var seen:={}
	for i in 2000:
		if not sim.s.has("patrols"):break
		sim.advance()
		var halves:Dictionary=sim.Patrol.halves(sim.s)
		for k in range(1,trip.line.size()):
			var key:int=G.edge(trip.line[k-1],trip.line[k])
			var bits:=Roads.code(sim.s,key,halves)&(Roads.FIRST|Roads.LAST)
			var laid:=clampi(trip.laid-(k-1)*2,0,2)
			if trip.phase=="back":laid=2
			# The half that is there lies on the side the work came from.
			assert(bits==[0,Roads.FIRST if trip.line[k-1]<trip.line[k] else Roads.LAST,Roads.FIRST|Roads.LAST][laid],str([trip.laid,k,bits]))
			seen[laid]=true
	assert(seen.size()==3 and not sim.s.has("patrols"))

func run() -> void:
	start()
	for culture in 5:await scholar(culture)
	street()
	print("PASS five scholars at their desks, the way to a pause and back, and a road that grows by half links")
	await finish()
