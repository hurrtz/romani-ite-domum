extends SceneTree

# Artist's contact sheets. Use a fresh island for each building so the
# second image gets its real workers, facing, stock and entrances.
const Island=preload("../island.tscn")
const Town=preload("../core/voyage.gd")
const G=Town.G
const Shift=preload("shift.gd")
const SIZE:=Vector2i(344,248)
var game
var album:=""
var sheet:Image
var page:=0
var count:=0
var row:=[]
var only:=PackedStringArray()
var shores:=[0,1,2,3]

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--album="):album=arg.trim_prefix("--album=")
		if arg.begins_with("--only="):only=arg.trim_prefix("--only=").split(",")
		if arg.begins_with("--culture="):shores=[int(arg.trim_prefix("--culture="))]
	assert(album)
	run.call_deferred()

func capture(column:int) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var screen:=root.get_texture().get_image()
	if not sheet:sheet=Image.create(SIZE.x*4,SIZE.y*4,false,screen.get_format())
	var corner:=Vector2i((count%2)*2+column,floori(count/2.))*SIZE
	sheet.blit_rect(screen,Rect2i((screen.get_size()-SIZE)/2,SIZE-Vector2i.ONE),corner)

func save(culture:int) -> void:
	print("Shore ",culture," page ",page," ",row)
	assert(sheet.save_png(album.path_join("shore%d-%02d.png"%[culture,page]))==OK)
	sheet=null
	page+=1
	count=0
	row.clear()

func building(kind:String,culture:int) -> void:
	var sim=game.sim
	sim.begin(144,"village",culture)
	var cell:=G.at(4,2) if kind in Town.Book.COASTAL else G.at(-2,0)
	if kind=="hall":cell=G.HOME
	else:sim.put(cell,kind,true,true,-G.SIDE if cell==G.at(4,2) else G.SIDE)
	sim.reindex()
	var b:Dictionary=sim.s.sites[cell]
	game.center=G.pos(cell)+Vector2(0,-35)
	game.magnification=1.82 if kind!="hall" else 1.18
	game.selected=cell
	game.close_up=false
	await capture(0)
	if kind=="stall":
		assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
		b.sale.pair=true
	if kind=="factor":assert(sim.commission(cell,0,true)=="")
	if kind=="pavilion":assert(sim.Fair.request(sim,cell,culture)=="")
	if kind=="barracks":assert(sim.train_as(cell,"sword")=="")
	if kind in sim.Trades.JOBS or kind in ["barracks","factor","pavilion","stall","yard"]:
		b.stock=sim.needs(b).duplicate()
		Shift.staff(sim,cell)
		if kind=="pavilion":sim.work(cell)
		if kind in ["lodge","forester","quarry","hunter"]:sim.work(cell)
		b.progress=sim.work_seconds(b)*.54
	await capture(1)
	count+=1
	row.append(kind)
	if count==8:save(culture)

func run() -> void:
	game=Island.instantiate()
	game.isolated=true
	root.add_child(game)
	game.set_process_input(false)
	game.set_speed(0)
	game.hidden_ui=true
	for n in shores:
		page=0
		for k in Town.Book.NAMES:
			if only and k not in only:continue
			if k in Town.Book.CIVIC and Town.Book.CIVIC[k].shore!=n:continue
			await building(k,n)
		if count:save(n)
	print("PASS building review")
	await game.shutdown()
