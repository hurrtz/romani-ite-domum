extends "../tests/play_scene.gd"

const Shift = preload("../tests/shift.gd")
const Roster = preload("crewbook.gd")
const Workers = preload("../view/workers.gd")
const Book = preload("../core/catalog.gd")

func run() -> void:
	start()
	var residents:=0
	var cell:=G.at(-2,2)
	for kind in Book.NAMES:
		var b:={"kind":kind,"ready":true,"closing":false}
		var shop:bool = kind not in Book.HOMES and kind not in Book.GARRISONS and kind not in ["hall","light","store","harbour"] and kind not in Book.CIVIC
		assert(Roster.available(b)==shop,kind)
		if shop:
			residents+=Roster.slots(kind,Workers.SHOP)
		if kind=="hall":continue
		for team in [Workers.SHOP,Workers.BUILD]:
			b.ready=team==Workers.SHOP
			if b.ready and not shop:continue
			assert(Roster.available(b))
			for c in 4:
				var sim=game.Sim.new()
				sim.begin(144,"village",c)
				sim.put(cell,kind,team==Workers.SHOP)
				sim.reindex()
				var s:Dictionary=sim.s
				var post:Dictionary=s.sites[cell]
				if not post.ready:post.progress=float(sim.Blueprint.grade(kind))
				assert(Roster.name_for(s,cell,0,team)=="Vacant")
				Shift.staff(sim,cell)
				assert(post.crew.size()==Roster.slots(kind,team))
				var crew:Array=post.crew.duplicate()
				var cast:={}
				var named:={}
				for i in Roster.slots(kind,team):
					var role:=Roster.cast(kind,i,team)
					assert(role in range(24) and not cast.has(role),kind)
					cast[role]=true
					var who:=Vector3i(cell,role,team)
					assert(Roster.identify(s,who)==i)
					var title:=Roster.job(kind,i,team)
					var person:=Roster.name_for(s,cell,i,team)
					assert(not named.has(person))
					named[person]=true
					assert(person==Roster.name_for(bytes_to_var(var_to_bytes(s)),cell,i,team))
					assert(game.hud.length_of(title,14)<145, title)
					assert(game.hud.length_of(person,15,game.hud.heavy)<167, person)
					if post.ready and kind in Roster.Errands.Workshop.Craft.YARDS:
						assert(role in Roster.Errands.Workshop.Craft.YARDS[kind].CAST)
				sim.Assignments.release(sim,post)
				if team==Workers.BUILD:
					for i in crew.size():
						assert(Roster.resident(s,cell,i,Workers.RETURN)==crew[i])
						assert(Roster.name_for(s,cell,i,Workers.RETURN) in named)
		b.closing=true
		assert(not Roster.available(b))
	assert(residents>70)
	print("PASS %d trade posts, all building crews and workshop portraits in four communities"%residents)
	await finish()
