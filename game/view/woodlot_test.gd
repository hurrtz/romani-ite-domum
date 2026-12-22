extends "../tests/play_scene.gd"

const Wood = preload("forestry.gd")
const Grove = Wood.Grove
const Phase = Wood.Wood.Phase

func run() -> void:
	start()
	var observed := {}
	for r in Grove.HABITATS.size():
		var options := G.Options.STANDARD.duplicate()
		G.Options.choose_coast(options,r)
		for seed_value in [144,960,1145,2132,2151,91,16,24,7,9,67,81]:
			var land := G.generate(seed_value,options)
			var sample := {"seed":seed_value,"options":options}
			for cell in land:
				if land[cell]!="tree":continue
				var shape := Grove.form(sample,cell)
				assert(shape%Grove.TYPES in Grove.HABITATS[r])
				observed[shape]=true
		var town = game.Sim.new()
		var number: int = [144,960,1145,2132,2151][r]
		town.begin(number,"village",r%4,options)
		game.replace_game(town,Vector2.ZERO,3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var cell:int=town.of_kind("lodge")
		var moments:={}
		var anchored:=-1
		var felled:=-1
		for i in 360:
			game.sim.advance()
			var s:Dictionary=game.sim.s
			var b:Dictionary=s.sites[cell]
			if b.output:
				assert(s.stumps.has(anchored))
				await frame("cleared%d"%r)
				assert(s.land[anchored]=="" and not game.world.life.trees.has(anchored))
				assert(not game.sim.field_trips().has(cell))
				break
			if not b.has("harvest"):continue
			if anchored<0:
				anchored=b.harvest.tree
				felled=Grove.form(s,anchored)
			assert(anchored==b.harvest.tree and Grove.form(s,anchored)==felled)
			var foot:=Wood.root(s,anchored)
			var w:=Wood.job(game.sim,cell,foot,0)
			var stage:int=w.phase
			if stage==Phase.TRIM and w.fraction>.75:stage=6
			if moments.has(stage) or w.fraction<.41:continue
			game.center=foot+Vector2(22*w.side,-36)
			var label:="grove%d-%d"%[r,stage]
			moments[stage]=true
			await frame(label)
			var trail:PackedVector2Array=Wood.Field.motion(s,b.kind,b.harvest,0.,foot).route
			assert(trail[0]==G.pos(cell)+Wood.Doors.entry(s,cell))
			# Out by the building’s own flag, as every road leads there.
			assert(trail[1]==G.pos(game.sim.front(cell)))
			assert(trail[-1].distance_to(foot)<19.)
			if stage==Phase.FALL:
				await restore_shot(label,"reopen%d"%r)
		assert(moments.size()==Phase.size()+1,str(moments))
		print(G.Shores.NAMES[r],"   ",Grove.Trees.NAMES[felled%Grove.TYPES],"   ",anchored)
	assert(observed.size()==Grove.MODELS)
	assert(Grove.Trees.BANDS.size()==Grove.MODELS)
	for shape in Grove.MODELS:
		var cut:=Grove.Frames.bounds(Grove.STANDING,shape)
		assert(cut==Grove.Frames.bounds(Grove.STANDING,shape+2*Grove.MODELS))
		var silhouette: Array = Grove.Trees.BANDS[shape]
		assert(silhouette.size()>=7)
		for band in silhouette:
			assert(Rect2(-80,-132,160,132).encloses(band))
		for sign_value in 2:
			var first:int=shape%Grove.TYPES*Grove.FALL.PER_BANK+(shape/Grove.TYPES)*32+sign_value*16
			for i in 16:
				var dry:=Grove.Frames.bounds(Grove.FALL,first+i)
				assert(dry==Grove.Frames.bounds(Grove.FALL,first+i+Grove.FALL.PER_BANK/2))
				assert(dry.has_point(Grove.FALL.PIVOT+Vector2(4,-11)))
	print("PASS all 120 regional tree shapes, exposed trunks, mirrored cuts, exact mid-fall reloads and reusable clearings")
	await finish()
