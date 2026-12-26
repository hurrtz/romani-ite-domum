extends RefCounted

# What a lost duel leaves on the ground: the fall itself, the one who fell,
# later the bones, and then nothing. All of it follows from the saved record
# of the fallen and the clock, so it looks the same after loading.
const DUEL:=preload("../art/duel_atlas.gd")
const Duel:=preload("../core/duel.gd")
const REMAINS:=preload("../art/remains_atlas.gd")
const COLLAPSE:=preload("../art/collapse_atlas.gd")
const Errands:=preload("errands.gd")
const Pen:=preload("brush.gd")
const Frames:=Pen.Frames
# The fall is one clip with the blow in it. Of its pictures he is no longer up
# in the last ones, and throws the shadow of a thing that lies.
const FRAMES:int=DUEL.COUNT.fall
const DOWN:=FRAMES-11
# When he lies still, in ticks after the blow.
const LYING:=(FRAMES/float(DUEL.RATE.fall)-DUEL.HIT)*Duel.SECOND
# How long a body takes to turn into bones, and the bones to go.
const CHANGE:=60.
const PASSING:=60.
# Somebody exhausted (artwork/exhausted.mjs) lies still after this many ticks, and
# throws the shadow of a thing that lies in the last pictures.
const SPENT:=(COLLAPSE.COUNT-1)/float(COLLAPSE.RATE)*Duel.SECOND
const SUNK:=COLLAPSE.COUNT-5
# How high somebody lying there is, and what is left of them.
const HEIGHT:=3.
const LOW:=1.4

# → the picture so many ticks after the deadly blow.
static func clip_frame(age:float) -> int:
	return clampi(floori((DUEL.HIT+age/Duel.SECOND)*DUEL.RATE.fall+.001),0,FRAMES-1)

static func fall(origin:int,face:int,side:int,frame:int) -> int:
	return origin*DUEL.PER_BANK+((face%Pen.WATCH.size())*2+int(side>0))*DUEL.COLUMNS+DUEL.START.fall+frame

# The bones wear the helmet of the one who fell, as far as there is one.
static func bones(origin:int,face:int,side:int) -> int:
	var row:int=face%Pen.WATCH.size()
	var variant:int=row if row<REMAINS.VARIANTS else floori(face/float(Pen.WATCH.size()))%REMAINS.VARIANTS
	return (origin*REMAINS.VARIANTS+variant)*2+int(side>0)

static func shroud(origin:int,face:int,side:int) -> int:
	return REMAINS.SHROUD+(origin*Pen.WATCH.size()+face%Pen.WATCH.size())*2+int(side>0)

# How much there is to see of the body and of the bones. The bones appear
# under the body before it goes: the ground never shines through both.
static func presence(body:Dictionary,now:float) -> Vector2:
	var turn:float=(now-body.bones)/CHANGE+.5
	var left:float=smoothstep(0.,1.,(body.gone-now)/PASSING)
	return Vector2(1.-smoothstep(.5,1.,turn),smoothstep(0.,.5,turn))*left

# The figure of somebody without a weapon, by what they did in their town.
static func look(who:Dictionary) -> int:
	return Pen.WATCH[who.id%Pen.WATCH.size()] if who.trade==Errands.Residents.Trades.WATCH else Errands.figure(who)

static func spent(origin:int,who:Dictionary,side:int,frame:int) -> int:
	var one:=look(who)
	var row:int=one if one<Pen.RESIDENTS else one-Pen.RESIDENTS+COLLAPSE.PLAIN
	return origin*COLLAPSE.PER_BANK+(row*2+int(side<0))*COLLAPSE.COLUMNS+frame

# Whoever ran until they dropped sinks down where they stood.
static func drop(on,p:Vector2,body:Dictionary,now:float) -> void:
	var age:float=now-body.since
	var who:={"id":body.face,"trade":body.trade}
	var frame:=clampi(floori(age/Duel.SECOND*COLLAPSE.RATE+.001),0,COLLAPSE.COUNT-1)
	var index:=spent(body.origin,who,body.side,frame)
	if frame<SUNK:
		Frames.draw(on,COLLAPSE,index,p)
		return
	var seen:=presence(body,now)
	var snow:float=on.frost*clampf((age-SPENT)/CHANGE,0.,1.) if "frost" in on else 0.
	var left:int=REMAINS.LOST+(body.origin*REMAINS.VARIANTS+body.face%REMAINS.VARIANTS)*2+int(body.side<0)
	if seen.y>0.:lie(on,REMAINS,left,p,seen.y,LOW)
	if seen.y>0. and snow>0.:lie(on,REMAINS,left+REMAINS.SNOW,p,seen.y*snow,0.)
	if seen.x>0.:lie(on,COLLAPSE,index,p,seen.x,HEIGHT)
	if seen.x>0. and snow>0.:lie(on,COLLAPSE,spent(body.origin,who,body.side,COLLAPSE.COUNT),p,seen.x*snow,0.)

# p is where the soldier stood in the duel, the point of Duels.figure.
static func draw(on,p:Vector2,body:Dictionary,now:float) -> void:
	if now>=body.gone:return
	if body.has("trade"):
		drop(on,p,body,now)
		return
	var age:float=now-body.since
	var frame:=clip_frame(age)
	if frame<DOWN:
		Frames.draw(on,DUEL,fall(body.origin,body.face,body.side,frame),p)
		return
	var seen:=presence(body,now)
	var snow:float=on.frost*clampf((age-LYING)/CHANGE,0.,1.) if "frost" in on else 0.
	if seen.y>0.:lie(on,REMAINS,bones(body.origin,body.face,body.side),p,seen.y,LOW)
	if seen.y>0. and snow>0.:lie(on,REMAINS,REMAINS.SNOW+bones(body.origin,body.face,body.side),p,seen.y*snow,0.)
	if seen.x>0.:lie(on,DUEL,fall(body.origin,body.face,body.side,frame),p,seen.x,HEIGHT)
	if seen.x>0. and snow>0.:lie(on,REMAINS,shroud(body.origin,body.face,body.side),p,seen.x*snow,0.)

# A picture of something that lies flat. The ordinary shadow would stand it
# up on its foot.
static func lie(on,sheet,index:int,p:Vector2,alpha:float,height:float) -> void:
	var casting:=Frames.casting
	Frames.casting=Frames.Casts.NONE
	Frames.draw(on,sheet,index,p,1.,Color(1,1,1,alpha))
	Frames.casting=casting
	if not Frames.shade or casting==Frames.Casts.NONE or not "shade" in on or height<=0. or alpha<.5:return
	var local:=Frames.bounds(sheet,index)
	var factor:float=Frames.size(on,sheet)/sheet.DENSITY
	var corner:Vector2=(p-sheet.PIVOT*factor).round()
	Frames.shade.low(Frames.texture(sheet,index),Rect2(corner+local.position*factor,local.size*factor),
		Rect2(Frames.origin(sheet,index),local.size),height*Frames.scale(on),Frames._now.translated(Frames.offset(on)))
