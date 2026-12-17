extends "../interface/paint.gd"

# These captions belong to the recording. Keep the actual game UI for
# the controls and use this unobtrusive legend only for scenic views.
var scene
var heading := ""
var title := ""
var reveal := 0.0
var wipe := 0.0
var frontier := false

func arrival() -> void:
	var sim = scene.sim
	for guard in sim.s.guards:
		if guard.station!=scene.post or not guard.path:continue
		var point: Vector2=scene.Watch.road(sim.s,guard,scene.game.accumulator/sim.STEP)
		var feet: Vector2=scene.game.world.to_global(point)
		draw_set_transform(feet,0.,Vector2(1.,.51))
		draw_arc(Vector2.ZERO,26.,0.,TAU,48,INK,5.,true)
		draw_arc(Vector2.ZERO,26.,0.,TAU,48,GOLD,3.,true)
		draw_set_transform(Vector2.ZERO)
	for plot in sim.territory:
		if scene.origin.has(plot):continue
		var pos:Vector2=scene.game.world.to_global(G.pos(plot))
		draw_circle(pos,6.,INK)
		draw_circle(pos,4.,MINT)

func note(label: String, words: String) -> void:
	heading = label
	title = words
	reveal = 0.0

func _draw() -> void:
	var game = scene.game
	if frontier:arrival()
	if game.hidden_ui and title:
		# A shadow and two keylines follow the same bevel as the ledger.
		var w := ceilf(maxf(length_of(title,27,display),length_of(heading,15,heavy)))+62.
		assert(w<720.,title)
		var x := 38.
		var y := 40.+roundf(9.*(1.-smoothstep(0.,.26,reveal)))
		var box := Rect2(x,y,w,93)
		plate(Rect2(box.position+Vector2(3,5),box.size),SHADOW)
		border(box,Color("11282ef1"),true)
		draw_line(Vector2(x+16,y+18),Vector2(x+16,y+75),GOLD,3.)
		write(heading,x+31,y+33,15,GOLD,heavy)
		write(title,x+30,y+69,27,IVORY,display)
	if game.hidden_ui and game.sound.narrator.subtitle:
		var actor: String = game.sound.narrator.speaker
		var line: String = game.sound.narrator.subtitle
		var width := length_of(line,21,heavy)+72.
		assert(width<1380.,line)
		var box := Rect2((1440.-width)*.5,767.,width,93.)
		plate(box,Color("091e23e9"))
		centered(actor,Rect2(box.position+Vector2(0,8),Vector2(width,30)),16,GOLD)
		centered(line,Rect2(box.position+Vector2(0,34),Vector2(width,46)),21,IVORY)
	if wipe>0.:
		draw_rect(Rect2(0,0,1440,900),Color(INK,wipe))
