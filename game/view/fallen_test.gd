extends SceneTree

const Fallen:=preload("fallen.gd")
const Duels:=preload("duels.gd")
const Shade:=preload("shade.gd")
const Pen:=preload("brush.gd")
const Frames:=Pen.Frames
const DUEL:=Fallen.DUEL
const REMAINS:=Fallen.REMAINS
const COLLAPSE:=Fallen.COLLAPSE
# How far the ground reaches in a picture for somebody 64 pixels long, seen
# from thirty degrees above: half as far up and down as along it.
const ALONG:=32

class Field extends Node2D:
	var frost:=0.
	var soil_offset:=Vector2.ZERO
	var shade:CanvasGroup
	var now:=0.
	var drawn:=0
	func _draw() -> void:
		Frames.shade=shade
		Frames.casting=Frames.Casts.FOLK
		for origin in 5:for face in 12:for side in [-1,1]:
			Fallen.draw(self,Vector2(60+face*90+side*20,60+origin*120),{"origin":origin,"face":face,"side":side,"since":0,"bones":400,"gone":900},now)
			Fallen.draw(self,Vector2(60+face*90+side*20,90+origin*120),{"origin":origin,"face":face,"side":side,"since":0,"bones":400,"gone":900,"trade":"Helper" if face%2 else "Baker"},now)
			assert(Frames.casting==Frames.Casts.FOLK)
			drawn+=1
		Frames.shade=null
		Frames.casting=Frames.Casts.NONE

func _init() -> void:
	timing()
	pictures()
	wanderers()
	run.call_deferred()

func timing() -> void:
	var last:=Fallen.clip_frame(0.)
	assert(last==int(DUEL.HIT*DUEL.RATE.fall+.001),"It begins with the blow that hits")
	for i in 200:
		var frame:=Fallen.clip_frame(i*.05)
		assert(frame-last in [0,1],"No frame of the fall is skipped")
		last=frame
	assert(last==DUEL.COUNT.fall-1 and Fallen.clip_frame(1e6)==last)
	# They are down before the round is over.
	assert(Fallen.clip_frame(Duels.Duel.TICKS-Duels.Duel.LAST[1]-1.)>=Fallen.DOWN)
	var body:={"since":100,"bones":7000,"gone":13000}
	var before:=Vector2(1,0)
	for i in range(100*4,13000*4+1):
		var seen:=Fallen.presence(body,i*.25)
		assert(seen.distance_to(before)<.02,str(["A jump",i*.25,before,seen]))
		if i*.25<body.gone-Fallen.PASSING:assert(maxf(seen.x,seen.y)==1.,"The ground shines through")
		before=seen
	assert(before==Vector2.ZERO)
	assert(Fallen.presence(body,6900)==Vector2(1,0) and Fallen.presence(body,7100)==Vector2(0,1))

func pictures() -> void:
	assert(REMAINS.FOLK and REMAINS.DENSITY==DUEL.DENSITY and REMAINS.PIVOT==DUEL.PIVOT and REMAINS.SIZE==DUEL.SIZE)
	assert(REMAINS.VARIANTS>=3 and REMAINS.SHROUD+5*Pen.WATCH.size()*2==REMAINS.LOST and REMAINS.LOST+2*REMAINS.SNOW==REMAINS.COLUMNS*REMAINS.ROWS)
	for origin in 5:
		var kinds:={}
		for face in 24:for side in [-1,1]:
			var frames:={}
			for f in DUEL.COUNT.fall:
				var index:=Fallen.fall(origin,face,side,f)
				# The same picture as Duels.figure takes for the clip.
				assert(index==Duels.picture(origin,face,side,"fall",f) and Frames.bounds(DUEL,index).has_area())
				frames[Frames.origin(DUEL,index)]=true
			assert(frames.size()>DUEL.COUNT.fall*.8)
			var corpse:=Frames.bounds(DUEL,Fallen.fall(origin,face,side,DUEL.COUNT.fall-1))
			var start:=Frames.bounds(DUEL,Fallen.fall(origin,face,side,0))
			var bones:=Frames.bounds(REMAINS,Fallen.bones(origin,face,side))
			kinds[Fallen.bones(origin,face,side)]=true
			for cut in [corpse,bones]:
				assert(cut.end.y<=DUEL.PIVOT.y+ALONG*.6 and cut.position.y>=DUEL.PIVOT.y-ALONG-3,str(["Not on the ground",origin,face,side,cut]))
				assert(cut.size.x>1.8*cut.size.y,str(["Not lying",origin,face,side,cut]))
			assert(start.size.y>1.2*start.size.x and corpse.size.y<.62*start.size.y)
			assert(bones.get_center().distance_to(corpse.get_center())<14.,str(["Bones elsewhere",origin,face,side,corpse,bones]))
			# He falls away from the opponent: the head lies where nobody stands.
			assert((corpse.get_center().x-DUEL.PIVOT.x)*side>0.)
			# Snow lies on them and nowhere else.
			assert(corpse.encloses(Frames.bounds(REMAINS,Fallen.shroud(origin,face,side))))
			assert(bones.encloses(Frames.bounds(REMAINS,REMAINS.SNOW+Fallen.bones(origin,face,side))))
		assert(kinds.size()==REMAINS.VARIANTS*2)

# The people of a fallen town: every trade sinks down in its own dress.
func wanderers() -> void:
	assert(COLLAPSE.FOLK and COLLAPSE.DENSITY==DUEL.DENSITY and COLLAPSE.PIVOT==DUEL.PIVOT and COLLAPSE.COLUMNS==COLLAPSE.COUNT+1)
	var trades:={}
	var book:=Fallen.Errands.Residents.Trades
	for trade in book.BUILD+book.SINGLE.values()+["Geologist","Helper",book.WATCH]:trades[trade]=true
	for kind in book.JOBS:for trade in book.JOBS[kind]:trades[trade]=true
	assert(trades.size()>60)
	var rows:={}
	for origin in 5:for trade in trades:for id in 12:for side in [-1,1]:
		var who:={"id":id,"trade":trade}
		var one:=Fallen.look(who)
		# Nobody ends up in the clothes of others.
		assert(one<COLLAPSE.PLAIN or one>=Pen.RESIDENTS)
		assert(floori(Fallen.spent(origin,who,side,0)/float(COLLAPSE.PER_BANK))==origin and Fallen.spent(origin,who,side,COLLAPSE.COUNT)<(origin+1)*COLLAPSE.PER_BANK)
		var cuts:=range(COLLAPSE.COUNT).map(func(f):return Frames.bounds(COLLAPSE,Fallen.spent(origin,who,side,f)))
		var first:Rect2=cuts[0]
		var corpse:Rect2=cuts[-1]
		rows[Fallen.spent(origin,who,side,0)]=true
		assert(first.size.y>1.2*first.size.x and corpse.size.x>1.8*corpse.size.y and corpse.size.y<.62*first.size.y,str([origin,who,side,first,corpse]))
		# They drop the way they were going, and the feet stay where they were.
		assert((corpse.get_center().x-COLLAPSE.PIVOT.x)*side>0.)
		for f in range(1,cuts.size()):
			assert(cuts[f].size.y<=cuts[f-1].size.y+3. and absf(cuts[f].end.y-cuts[f-1].end.y)<9.,str(["A jump",origin,who,side,f]))
		var snow:=Frames.bounds(COLLAPSE,Fallen.spent(origin,who,side,COLLAPSE.COUNT))
		assert(corpse.encloses(snow))
		var left:int=REMAINS.LOST+(origin*REMAINS.VARIANTS+id%REMAINS.VARIANTS)*2+int(side<0)
		var bones:=Frames.bounds(REMAINS,left)
		assert(bones.get_center().distance_to(corpse.get_center())<14. and bones.encloses(Frames.bounds(REMAINS,left+REMAINS.SNOW)),str(["Bones elsewhere",origin,who,side,corpse,bones]))
	assert(rows.size()>5*2*60 and rows.keys().max()<5*COLLAPSE.PER_BANK)

func run() -> void:
	var field:=Field.new()
	var shade:=Shade.new()
	field.shade=shade
	root.add_child(shade)
	root.add_child(field)
	shade.refresh((Shade.RISE+.5*Shade.DAYLIGHT)*Shade.Calendar.DAY,0.,0.,Rect2(0,0,1200,800))
	for frost in [0.,.5,1.]:
		for now in [0.,1.,2.5,4.,100.,385.,400.,420.,700.,870.,900.,2000.]:
			field.frost=frost
			field.now=now
			field.queue_redraw()
			await process_frame
	assert(field.drawn>=5*12*2*30)
	field.free()
	shade.free()
	Frames.release()
	print("PASS the fallen go down, lie on the ground and leave bones in all five peoples")
	quit()
