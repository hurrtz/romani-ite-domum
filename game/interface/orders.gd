extends RefCounted

const Lens=preload("../view/lens.gd")

const Watch = preload("../core/garrison.gd")
const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")

var cell := -1
var posts := []
var suggestion := {}
var post := -1
var squad := 0
var people := []
var force:={}
var company_page:=0
var approach := "offer"
var following := false
const PAGE := 7
var outgoing := -1
var reserve := -1
var reserve_page := 0

func change_watch(game, action: String, arg: String) -> void:
	var sim = game.sim
	var station: int = game.selected
	var s: Dictionary = sim.s
	if action == "change" and game.modal == "garrison":
		var standby := Watch.standby(sim,station)
		var present := Watch.roster(s,station)
		outgoing = present.front().id if present.size()==1 else -1
		reserve = standby.front().id if standby.size()==1 else -1
		reserve_page = 0
		game.modal = "relief"
		game.message_left = 0.0
		return
	if game.modal != "relief":
		return
	match action:
		"depart": outgoing = int(arg)
		"reserve": reserve = int(arg)
		"page":
			var count := ceili(Watch.standby(sim,station).size()/float(PAGE))
			reserve_page = posmod(reserve_page + int(arg),maxi(1,count))
			reserve = -1
		"relieve":
			var reason := Watch.relieve(sim,station,outgoing,reserve)
			if not reason.is_empty():
				game.tell(reason)
				return
			game.modal = ""
			game.tell("Relief sent  ·  The guard on duty will wait at the post")
			game.sound.cue("place")

func view(game, target: int) -> void:
	var sim = game.sim
	if not sim.s.landmarks.has(target):
		return
	game.modal = "council"
	game.message_left = 0.0
	cell = target
	var e: Dictionary = sim.s.landmarks[cell]
	posts = Atlas.posts(sim,cell)
	suggestion = {}
	force={}
	company_page=0
	post = -1
	people = []
	squad = 0
	approach = "search" if e.id < Atlas.CULTURE else ("caravan" if e.resolved>=0 else "offer")
	if not sim.s.mission.is_empty():
		if sim.s.mission.cell == cell:
			departure(sim,sim.s.mission.post)
		return
	if e.id<Atlas.CULTURE and e.found>=0:
		if e.resolved<0:post=G.HOME
		posts=[]
		return
	if e.found>=0 and e.resolved<0 and e.id>=Atlas.CULTURE:
		force=Party.army(sim,cell)
		if posts.is_empty() and force.ids:
			approach="battle"
			departure(sim,force.paths.keys().front())
			return
	if e.found < 0 or posts.is_empty():
		suggestion = Atlas.suggest(sim,cell)
	else:
		departure(sim,posts.front())

func departure(sim, site: int) -> void:
	post = site
	if approach=="battle":
		people=force.ids.duplicate()
		squad=force.limit
		company_page=0
		return
	people = Party.muster(sim.s,site)
	squad = maxi(0,people.size()-1)

func maximum() -> int:
	return force.limit if approach=="battle" else maxi(0,people.size()-1)

func selected() -> Array:
	return people.slice(0,squad)

func toggle_guard(game,id: int) -> void:
	var index := people.find(id)
	if index<0:
		return
	if index<squad:
		people.remove_at(index)
		people.append(id)
		squad-=1
	elif squad<maximum():
		var home:int=game.sim.s.guards[id].station
		if approach=="battle" and selected().filter(func(at):return game.sim.s.guards[at].station==home).size()>=force.share[home]:
			game.tell("The rest of this garrison stays at home. Take somebody out of the party first.")
			return
		people.remove_at(index)
		people.insert(squad,id)
		squad+=1
	else:
		game.tell("Leave one guard here. Remove a traveller from the party first.")
		return
	game.message_left=0

func handle(game, action: String, arg: String) -> void:
	var sim = game.sim
	var s: Dictionary = sim.s
	if action == "council":
		var target := -1
		if not s.mission.is_empty():
			target = s.mission.cell
		else:
			var first := -1
			for key in s.landmarks:
				var e: Dictionary = s.landmarks[key]
				if e.resolved < 0:
					if first < 0:
						first = key
					if e.found >= 0:
						target = key
						break
			if target < 0:
				target = first if first >= 0 else s.landmarks.keys().front()
		view(game,target)
		return
	if action == "treasury" and s.landmarks.has(cell):
		game.modal = "treasury"
		return
	if action == "exhibit" and game.modal == "treasury":
		if s.landmarks.has(int(arg)):
			cell = int(arg)
		return
	if action == "landmark":
		view(game,int(arg))
		return
	if action == "journey":
		if s.mission.is_empty():
			return
		game.modal = ""
		game.reset_tools()
		following = true
		game.center = game.Landscape.Life.Visits.point(s.mission,0.0,s)
		game.magnification = 2.8
		return
	if game.modal not in ["council","battle"] or not s.landmarks.has(cell):
		return
	match action:
		"showland":
			game.modal = ""
			game.reset_tools()
			game.center = Lens.pos(cell)
			game.magnification = 2.25
		"frontier":
			if suggestion.is_empty():
				game.act("choose/post")
			elif suggestion.placed:
				game.act("inspect/"+str(suggestion.cell))
			else:
				game.act("choose/"+suggestion.kind)
				game.suggested = suggestion.cell
				game.center = Lens.pos(suggestion.cell)
				game.magnification = game.DEFAULT_ZOOM
				game.tell("Gold marks a suggested plot")
		"switchpost":
			if approach!="battle" and not posts.is_empty():
				departure(sim,posts[(posts.find(post)+1)%posts.size()])
		"approach":
			if Party.allowed(s.landmarks[cell],arg) and game.modal=="council":
				if arg=="offer" and posts.is_empty():
					game.tell("Bring this village within a post’s border to send an envoy")
					return
				approach = arg
				if approach in ["battle","offer"]:departure(sim,post)
		"company":
			if game.modal=="battle":company_page=posmod(company_page+int(arg),maxi(1,ceili(people.size()/float(PAGE))))
		"party":
			if approach=="battle" and game.modal=="council" and maximum()>0:
				squad=clampi(int(arg),1,maximum())
		"squad":
			if maximum()>0:squad=clampi(squad+int(arg),1,maximum())
		"crew":
			if game.modal=="battle":
				toggle_guard(game,int(arg))
		"review":
			if game.modal=="battle":
				game.modal="council"
				game.message_left=0
				if squad<1:
					departure(sim,post)
		"strongest","recruits":
			if game.modal=="battle":
				if approach=="battle":
					force=Party.army(sim,cell,action=="recruits")
					people=force.ids.duplicate()
					company_page=0
					squad=mini(squad,maximum()) if squad else force.limit
				elif action=="strongest":departure(sim,post)
				game.message_left = 0
		"send":
			if approach in Party.MATCHES and game.modal == "council" and squad > 0:
				game.modal = "battle"
				return
			var reason := Party.begin(sim,cell,post,approach,squad,selected() if approach in Party.MATCHES else [])
			if not reason.is_empty():
				game.tell(reason)
				return
			game.modal = ""
			game.reset_tools()
			game.center = Lens.pos(s.mission.post)
			game.magnification = game.DEFAULT_ZOOM
			game.sound.cue("place")
		"recall":
			var reason := Party.cancel(sim)
			if reason.is_empty():
				view(game,cell)
				game.tell("Order cancelled  ·  Unused supplies will return")
			else:
				game.tell(reason)
