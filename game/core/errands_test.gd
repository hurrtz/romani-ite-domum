extends SceneTree

const Sim=preload("voyage.gd")
const Crews=preload("../tests/crews.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const G=Sim.G
const Book=Sim.Book
const Leg=Sim.Doorstep.Leg
var disk:=Disk.new()
var walks:=0
var steps:=0

func valid(s:Dictionary) -> bool:
	return disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

# Everyone who makes a good takes it out to the building's flag, whatever
# the trade. A game saved on the way there goes on the same. Somebody
# called away on the way leaves the good in the building.
func _init() -> void:
	var kinds:Array=Book.RECIPES.keys()
	for i in kinds.size():
		var kind:String=kinds[i]
		var goods:Array=["kit/"+Book.RECIPES[kind].tool] if Book.RECIPES[kind].has("tool") else Book.products(kind).keys()
		if goods.is_empty():continue
		exercise(kind,goods[0],i%5)
	claimed()
	assert(walks>=40,str(walks))
	print("PASS %d trades carry their goods to the flag, %d steps, saved on the way and called away on the way"%[walks,steps])
	quit()

func step(sim,cell:int) -> void:
	Crews.move(sim)
	sim.carry_out(cell)
	steps+=1

func lying(s:Dictionary,cell:int,good:String,flag:int) -> bool:
	return s.freight.values().any(func(q):return q.from==cell and q.good==good and q.aboard and q.path[q.cursor]==flag)

func exercise(kind:String,good:String,culture:int) -> void:
	var sim:=Sim.new()
	sim.begin(144,"village",culture)
	var cell:=Shift.fit(sim,kind,G.STEPS[1])
	var s:=sim.s
	var b:Dictionary=s.sites[cell]
	for other in s.sites.values():other.paused=true
	b.stock={good:1}
	var flag:int=sim.front(cell)
	var total:int=sim.total_stock().get(good,0)
	for i in 40:
		step(sim,cell)
		if b.has("errand") and b.errand.leg==Leg.OUT and b.errand.step>0:break
	assert(b.has("errand") and b.errand.leg==Leg.OUT and b.errand.step>0,str([kind,b]))
	assert(b.stock[good]==1 and not lying(s,cell,good,flag),kind)
	var worker:int=b.crew.filter(func(id):return sim.Doorstep.away(b,s.people[id])).front()
	assert(valid(s),kind)
	var saved:PackedByteArray=var_to_bytes(s)
	# Called away: the good stays, and the walk home starts on the spot.
	var other:=Sim.new()
	other.restore(bytes_to_var(saved))
	var p:Dictionary=other.s.people[worker]
	other.Assignments.release(other,other.s.sites[cell])
	assert(p.phase=="back" and p.has("stride") and not other.s.sites[cell].has("errand"),kind)
	assert(other.s.sites[cell].stock[good]==1 and not lying(other.s,cell,good,flag) and valid(other.s),kind)
	for i in 900:
		if p.phase=="idle":break
		Crews.move(other)
	assert(p.phase=="idle" and not p.has("stride") and valid(other.s),str([kind,p]))
	# The same if the building is torn down: a game can be saved at any time.
	other=Sim.new()
	other.restore(bytes_to_var(saved))
	other.raze(cell)
	for i in 60:
		assert(valid(other.s),str([kind,i,other.s.people.get(worker)]))
		if not other.s.people[worker].has("stride"):break
		other.advance()
	# Loaded again, the walk ends at the same moment and in the same state.
	var next:=Sim.new()
	next.restore(bytes_to_var(saved))
	for i in 60:
		if not b.has("errand"):break
		step(sim,cell)
		step(next,cell)
		assert(sim.total_stock().get(good,0)==total,kind)
	assert(not b.has("errand") and b.stock.get(good,0)==0 and valid(s),str([kind,b]))
	assert(s==next.s,kind)
	assert(s.freight.values().any(func(q):return q.from==cell and q.good==good and q.aboard and q.cursor>=1),kind)
	walks+=1

# A carrier fetches goods from a building without a crew. When the crew
# comes in while the carrier is on the way, the good is already theirs
# and nobody else takes it out.
func claimed() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var mill:=G.at(-4,0)
	assert(sim.pave(G.at(0,1),G.at(-4,1))=="")
	s.land[mill]=""
	sim.put(mill,"saw",true)
	sim.reindex()
	for i in 900:
		sim.advance()
		if sim.Assignments.ready(s.sites[mill]):break
	var b:Dictionary=s.sites[mill]
	assert(sim.Assignments.ready(b))
	for other in s.sites.values():other.paused=true
	b.stock={"board":1}
	b.present=0
	sim.request(mill,G.HOME,"board")
	var q:Dictionary=s.freight[s.serial-1]
	for i in 200:
		if q.runner>=0:break
		# Hold the crew back until a carrier has set out for the board.
		b.present=0
		sim.advance()
	assert(q.runner>=0 and not q.aboard,str(q))
	b.present=(1<<b.crew.size())-1
	assert(sim.Assignments.ready(b))
	assert(sim.unclaimed(mill,"board")==0,str(s.freight))
	var all:int=sim.total_stock().board
	var key:int=s.freight.find_key(q)
	for i in 300:
		assert(not sim.carry_out(mill) and not b.has("errand"))
		assert(sim.total_stock().board==all and s.freight.values().filter(func(o):return o.good=="board").size()<=1)
		if not s.freight.has(key):break
		Crews.move(sim)
	assert(not s.freight.has(key) and b.stock.board==0)
