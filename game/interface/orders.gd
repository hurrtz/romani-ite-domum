extends RefCounted

# Orders that concern one place on the island. Every command carries its
# place, so it means the same whatever window it was given from.

const Lens=preload("../view/lens.gd")
const Book=preload("../core/catalog.gd")
const G=preload("../core/grid.gd")
const Works=preload("../core/roadworks.gd")

const ALL:=["build","flag","unflag","cut","path","water","trail","pave","recall","raze_now","stop","coins",
	"weapon","slip","skiff","expedition","standdown","course","colony","homeward","sell","unsell","merchant","service","buy","study","found","foundhall"]

static func handle(game,words:Array) -> bool:
	if words[0] not in ALL:return false
	if game.read_only():
		game.tell("Return to your island to give orders" if game.watching else "This island takes no more orders")
		return true
	var cell:=int(words[1]) if words.size()>1 and words[1].is_valid_int() else -1
	var arg:String=words[2] if words.size()>2 else ""
	var why:=run(game,words,cell,arg)
	if why:game.tell(why)
	else:game.sound.cue("place")
	return true

static func run(game,words:Array,cell:int,arg:String) -> String:
	var sim=game.sim
	var s:Dictionary=sim.s
	var b:Dictionary=s.sites.get(cell,{})
	match words[0]:
		"build":
			var why:String=sim.build(cell,arg,false,int(words[3]) if words.size()>3 else sim.Entrances.AUTO)
			if not why:game.hud.close_sort("ground")
			return why
		"flag":
			var why:String=sim.add_flag(cell)
			if not why:game.hud.close_sort("ground")
			return why
		"unflag","cut":
			if words[0]=="unflag" and Works.doors(s,cell) and arg!="now":
				game.hud.open("raze/"+str(cell),game.hud.spot(cell))
				return ""
			var why:String=sim.remove_road(cell)
			if not why:game.hud.close_sort("ground")
			return why
		"path","water":
			if not s.markers.has(cell):return "A road starts at a flag"
			if words[0]=="water" and not sim.Sea.can_launch(sim,cell):return "A waterway starts at a flag on the shore"
			game.hud.close_sort("ground")
			game.start_road(cell,words[0]=="water")
		"trail":
			if not sim.linked.has(cell):return "This flag has no road to the Hall"
			var why:String=sim.Patrol.order(sim,cell,arg)
			if not why:
				game.hud.close_sort("ground")
				why=s.patrols[cell].problem
			return why
		"pave":
			var why:String=sim.Patrol.pave(sim,cell)
			if not why:game.hud.close_sort("ground")
			return why
		"recall":sim.Patrol.recall(sim,cell)
		"raze_now":
			game.hud.close_sort("raze")
			var why:String=sim.remove_road(cell) if s.markers.has(cell) else sim.retire(cell)
			if not why:game.hud.close("house/"+str(cell))
			return why
		"stop":
			if not b:return ""
			b.paused=not b.paused
			if b.kind=="lookout":sim.update_sight()
		"coins":
			if b.get("kind") in Book.GARRISONS:sim.Garrison.accept(sim,cell,not b.coins)
		"weapon":return sim.train_as(cell,arg)
		"slip":return sim.Ships.set_mode(sim,cell,arg=="ships")
		"skiff":
			var yard:int=sim.of_kind("yard")
			if yard<0:return "A shipyard builds the boats"
			if cell==yard and s.sites[yard].has("skiff_for"):sim.Rowboats.cancel(s.sites[yard])
			else:return sim.Rowboats.order(sim,cell)
		"expedition":return sim.Harbours.prepare(sim,cell,arg)
		"standdown":return sim.Harbours.cancel(sim,cell,arg)
		"course":return sim.Ships.command(sim,cell,"sail",int(arg))
		"homeward":return sim.Ships.command(sim,cell,"home",0)
		"colony":
			var ship:Dictionary=sim.Ships.find(s,cell)
			var here:int=sim.Ships.standing(sim,ship) if ship else -1
			var why:String=sim.Ships.command(sim,cell,"found",0)
			if not why:
				game.hud.close("ship/"+str(cell))
				game.hud.open("house/"+str(here),game.hud.spot(here))
			return why
		"sell":return sim.Surplus.list_goods(sim,cell,arg,int(words[3]))
		"unsell":return sim.Surplus.list_goods(sim,cell,"",b.sale.keep)
		"merchant":return sim.commission(cell,int(arg),words.size()>3 and words[3]=="1")
		"service":return sim.order_menu(cell,arg=="1")
		"buy":return sim.barter(words[1])
		"study":return sim.Research.study(sim,words[1])
		"foundhall":
			if not game.winter:return ""
			game.hud.close_sort("ground")
			return str(sim.found_hall(cell))
	return ""
