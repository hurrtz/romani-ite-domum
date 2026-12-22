extends "../tests/play_scene.gd"

# A harbour's panel, the card of a ship and the shipyard's choice, clicked
# through from the first planks on the quay to the colony.
const Ports=preload("../core/harbours.gd")
const Ships=preload("../core/ships.gd")
const Shift=preload("../tests/shift.gd")
const Citizen=preload("citizen.gd")
const Errands=preload("../view/errands.gd")
const Shipping=preload("../view/shipping.gd")

var sim
var s:Dictionary

func offers(command:String) -> bool:
	return game.hud.hits.any(func(row):return row[1]==command)

func until(limit:int,done:Callable) -> bool:
	for i in limit:
		if done.call():return true
		sim.advance()
	return done.call()

func vessel(id:int,at:int) -> Dictionary:
	s.next_ship=id+1
	s.ships.append({"id":id,"at":Ports.dock(sim.waters(),at),"path":[],"position":0.,"phase":"idle","task":"","home":-1,"goal":-1,"until":0,"travelled":0,"cargo":Ports.load_of()})
	return s.ships.back()

func run() -> void:
	start()
	sim=game.Sim.new()
	var options:Dictionary=sim.Options.STANDARD.duplicate()
	options["size"]=2
	sim.begin(144,"shore",0,options)
	s=sim.s
	var home:int=Ports.points(s)[0]
	var flag:int=Ports.plot(sim,home)
	sim.put(home,"harbour",true,false,flag-home)
	s.roads[flag]=true
	s.markers[flag]=true
	sim.reindex()
	sim.receive(s.sites[home],{"board":40,"stone":40})
	game.replace_game(sim,G.pos(home),1.5)
	game.set_speed(0)
	game.selected=home
	await frame("harbour")
	assert(offers("prepare/colony") and offers("prepare/explore") and offers("stores"))
	hit("prepare/colony")
	await frame("preparing")
	assert(s.sites[home].has("colony") and offers("standdown/colony") and not offers("prepare/colony"))
	hit("standdown/colony")
	await frame("called_off")
	assert(not s.sites[home].has("colony") and sim.amount(home,"board")==40)
	hit("prepare/colony")
	assert(until(4000,func():return Ports.complete(s,home,"colony")))
	var first:=vessel(0,home)
	var second:=vessel(1,home)
	await frame("moored")
	# Two ships at one quay lie apart and each can be clicked.
	var a:Vector2=Shipping.pose(sim,first,0.).pos
	var b:Vector2=Shipping.pose(sim,second,0.).pos
	assert(a.distance_to(b)>80.,str([a,b]))
	assert(Shipping.at(sim,a,0.)==0 and Shipping.at(sim,b,0.)==1)
	game.act("close")
	game.selected=-1
	game.center=a
	await frame("clear")
	click(game.world.to_global(a+Vector2(0,-20)))
	await frame("ship")
	assert(game.skipper.id==0 and game.selected==-1)
	assert(offers("followship") and not offers("homeward"))
	hit("followship")
	assert(not game.skipper.following)
	assert(until(400,func():return first.phase=="ready"))
	game.act("inspect/%d"%home)
	await frame("orders")
	assert(game.skipper.id<0 and offers("ship/0"))
	hit("ship/0")
	await frame("card")
	# Whoever is aboard can be found from the list of residents.
	var sailor:Dictionary=s.people[first.cargo.people[0]]
	assert(Citizen.task(sim,sailor)=="On board" and Citizen.station(s,sailor)=="Fortuna")
	assert(Errands.locate(s,sailor,0.).distance_to(Shipping.pose(sim,first,0.).pos)<40.)
	var to:Dictionary=Ships.ways(sim,first,0)
	assert(not to.is_empty() and offers("homeward") and not offers("colony"))
	for point in Ports.points(s):assert(offers("course/%d"%point)==(point in to.values()))
	hit("course/%d"%to.values()[0])
	await frame("under_way")
	assert(first.phase=="sailing" and game.skipper.following and not offers("homeward"))
	var before:Vector2=game.center
	for i in 60:sim.advance()
	for i in 6:await frame("following")
	assert(game.center.distance_to(before)>20.)
	assert(until(6000,func():return first.phase=="ready"))
	await frame("arrived")
	assert(offers("colony") and offers("homeward"))
	hit("colony")
	await frame("founded")
	var colony:int=game.selected
	assert(colony==to.values()[0] and s.sites[colony].has("sea") and game.skipper.id<0)
	assert(sim.connected(colony) and not sim.status(colony).contains("road"),sim.status(colony))
	assert(until(4000,func():return s.sites[colony].ready))
	await frame("colony")
	assert(offers("prepare/colony"))
	# Escape and a second selection both put the card away.
	game.act("ship/1")
	assert(game.skipper.id==1)
	game.cancel(true)
	assert(game.skipper.id<0)
	yard()
	await frame("yard")
	hit("slipmode/ships")
	await frame("yard_ships")
	assert(s.sites[game.selected].has("ships") and sim.status(game.selected).contains("ship"))
	hit("slipmode/boats")
	await frame("yard_boats")
	assert(not s.sites[game.selected].has("ships"))
	print("PASS expedition, moorings, ship card with its courses, colony and the shipyard's choice")
	await finish()

func yard() -> void:
	sim=game.Sim.new()
	sim.begin(144,"village")
	s=sim.s
	var cell:=Shift.fit(sim,"yard",sim.Entrances.AUTO)
	game.replace_game(sim,G.pos(cell),1.5)
	game.set_speed(0)
	game.selected=cell
