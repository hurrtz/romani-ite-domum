extends "../tests/play_scene.gd"

const Book = preload("../core/catalog.gd")
const Graph = preload("recipes.gd")

func run() -> void:
	start()
	for i in 81:
		game.sim.advance()
	var tick: int = game.sim.s.tick
	for good in Book.GOODS:
		game.act("stock/"+good)
		await frame("source-"+good)
		# Boats have no recipe: the shipyard builds one when a ferry asks.
		if Book.producers(good).is_empty():
			assert(game.modal=="stock" and not game.hud.hits.any(func(row):return row[1]=="chain/"+good))
			game.cancel()
			continue
		hit("chain/"+good)
		await frame("map-"+good)
		var graph = game.recipes
		assert(graph.focus == good and graph.nodes.back().good == good)
		assert(game.modal == "recipes" and game.sim.s.tick == tick)
		var panel: Rect2 = game.hud.hits.filter(func(row): return row[1]=="block").back()[0]
		assert(Rect2(Vector2.ZERO,game.hud.size).encloses(panel))
		assert(game.hud.length_of(graph.uses,15,game.hud.heavy) <= panel.size.x-56,graph.uses)
		var areas := []
		for node in graph.nodes:
			var report: Dictionary = graph.reports[node.good]
			assert(report.producer == node.kind)
			assert(report == game.sim.stock_report(node.good))
			var inputs: Dictionary=Book.RECIPES[node.kind].needs
			if graph.folded and node.level==1:
				assert(node.children.is_empty() and not graph.nodes.back().children.is_empty())
				if inputs:
					var action: String="trace/"+node.good
					assert(game.hud.hits.any(func(row): return row[1]==action and game.hud.hit(row[0].get_center())==action))
			else:
				assert(node.children.size()==inputs.size())
			for child in node.children:
				assert(Book.RECIPES[node.kind].needs[child.good]>0)
			var card: Rect2 = graph.card(node,game.hud.size/2+Vector2(0,27))
			assert(panel.encloses(card))
			var output := Book.quantity(node.good,Book.products(node.kind)[node.good]).capitalize()
			assert(game.hud.length_of(output,Graph.text_size(game.hud,output),game.hud.heavy) <= Graph.CARD.x-66,output)
			for prior in areas:
				assert(not card.intersects(prior))
			areas.append(card)
			assert(game.hud.hit(card.position+Vector2(15,18)) == "stock/"+node.good)
			var command: String = game.hud.hit(card.position+Vector2(30,81))
			assert(command.begins_with("inspect/") if not report.workshops.is_empty() else command=="choose/"+node.kind)
		for next in graph.related:
			assert(game.hud.hits.any(func(row): return row[1]=="chain/"+next and game.hud.hit(row[0].get_center())==row[1]))
		hit("stock/"+good)
		assert(game.modal=="stock" and game.commodity==good)
	# The chart room needs a compass, which in turn needs a pane of
	# glass. Keep all earlier maps when returning from this second split.
	for input in ["glass","copper","iron"]:
		game.act("chain/charts")
		await frame("charts")
		hit("trace/compass")
		await frame("compass")
		assert(game.recipes.folded and game.recipes.previous=="chartroom")
		hit("trace/"+input)
		await frame("input-"+input)
		assert(game.recipes.previous=="compassmaker" and game.recipes.focus==input)
		hit("chain/compass/compassmaker")
		await frame("compass-again")
		assert(game.recipes.previous=="chartroom" and game.recipes.focus=="compass")
		hit("chain/charts/chartroom")
		await frame("charts-again")
		assert(game.recipes.previous=="" and game.recipes.focus=="charts")
	hit("trace/ink")
	await frame("ink")
	assert(game.recipes.previous=="chartroom")
	hit("stock/ink")
	await frame("ink-supply")
	hit("chain/ink")
	assert(game.recipes.previous=="" and game.recipes.focus=="ink")
	game.act("chain/water")
	await frame("water")
	hit("chain/mule")
	await frame("mule")
	game.act("chain/harness")
	await frame("harness")
	hit("stock/leather")
	assert(game.allocation.producer=="tanner")
	await frame("links")
	hit("chain/leather")
	await frame("tanner")
	# The tannery takes hides from hunters or the butcher.
	game.act("chain/hide/butcher")
	await frame("butcher")
	hit("choose/ranch")
	assert(game.modal=="" and game.kind=="ranch")
	game.act("chain/bread")
	await frame("tools")
	hit("inspect/"+str(game.sim.of_kind("farm")))
	assert(game.modal=="" and game.selected==game.sim.of_kind("farm"))
	game.sim.begin(144,"race")
	game.visit()
	game.act("chain/coin")
	await frame("visitor")
	assert(not game.hud.hits.any(func(row): return row[1].begins_with("choose/")))
	print("PASS every recipe, stock, input count, output links, card layout, plan, inspect and visitor")
	await finish()
