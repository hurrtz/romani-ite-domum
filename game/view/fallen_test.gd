extends SceneTree

const Fallen:=preload("fallen.gd")
const Duels:=preload("duels.gd")
const Shade:=preload("shade.gd")
const Pen:=preload("brush.gd")
const Frames:=Pen.Frames
const DUEL:=Fallen.DUEL
const REMAINS:=Fallen.REMAINS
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
			assert(Frames.casting==Frames.Casts.FOLK)
			drawn+=1
		Frames.shade=null
		Frames.casting=Frames.Casts.NONE

func _init() -> void:
	timing()
	pictures()
	run.call_deferred()

func timing() -> void:
	assert(DUEL.CLIPS.has("fall") and Fallen.FALL.size()==DUEL.BEATS)
	var last:=0
	for i in 200:
		var frame:=Fallen.clip_frame(i*.05)
		assert(frame-last in [0,1],"No frame of the fall is skipped")
		last=frame
	assert(Fallen.clip_frame(0.)==0 and last==DUEL.BEATS-1 and Fallen.clip_frame(1e6)==last)
	# He is down before the winner has done cheering.
	assert(Fallen.FALL[-1]<Duels.Duel.BLOW-Duels.Duel.CONTACT+Duels.Duel.CLOSE)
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
	assert(REMAINS.VARIANTS>=3 and REMAINS.SHROUD+5*Pen.WATCH.size()*2==REMAINS.COLUMNS*REMAINS.ROWS)
	for origin in 5:
		var kinds:={}
		for face in 24:for side in [-1,1]:
			var frames:={}
			for f in DUEL.BEATS:
				var index:=Fallen.fall(origin,face,side,f)
				# The same picture as Duels.figure takes for the clip.
				var move:int=(face%Pen.WATCH.size())*DUEL.CLIPS.size()+DUEL.CLIPS.find("fall")
				assert(index==origin*DUEL.PER_BANK+(move*2+int(side>0))*DUEL.BEATS+f and Frames.bounds(DUEL,index).has_area())
				frames[Frames.origin(DUEL,index)]=true
			assert(frames.size()==DUEL.BEATS)
			var corpse:=Frames.bounds(DUEL,Fallen.fall(origin,face,side,DUEL.BEATS-1))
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
