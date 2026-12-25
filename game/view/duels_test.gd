extends SceneTree

const Duels:=preload("duels.gd")
const Pen:=preload("brush.gd")
const Fray:=preload("fray.gd")
const Frames:=Pen.Frames
const Duel:=Duels.Duel
const SHEET:=Duels.SHEET
const MARCH:=Duels.MARCH

func _init() -> void:
	pictures()
	rounds()
	print("PASS every movement of a duel runs to its end and nobody jumps")
	quit()

# Every movement has its pictures for all peoples, faces and both sides.
func pictures() -> void:
	for clip in Duel.STROKES+["high","low","parry","dodge","shoved","hit","fall","cheer","wait","drum","hail","ready","prowl"]:
		assert(SHEET.COUNT[clip]>1 and SHEET.RATE[clip]>0.,clip)
		for people in 5:for role in 4:for side in [-1,1]:
			var seen:={}
			for frame in SHEET.COUNT[clip]:
				var index:=Duels.picture(people,role,side,clip,frame)
				assert(Frames.bounds(SHEET,index).has_area(),str([clip,people,role,side,frame]))
				seen[Frames.origin(SHEET,index)]=true
			assert(seen.size()>1,"A movement that stands still: "+clip)
	for people in 5:for role in 4:for way in 8:for step in 8:
		assert(Frames.bounds(MARCH,people*MARCH.PER_BANK+role*64+way*8+step).has_area())

func rounds() -> void:
	# From the farthest place of those who wait to the farthest pair of core/clash.gd.
	assert(Fray.PACE*(Duel.FIRST[0]-Duel.CONTACT)>1.1+.14*sqrt(109.)+.4+.15*sqrt(179.),"A stroke at somebody still on the way")
	for key in 300:
		var fight:=Duel.plan(key,key%2==0,[key%5,(key/5)%5])
		# Both are on guard again before the next stroke begins: the last
		# picture of a movement is the first of the next one.
		for i in fight.blows.size()-1:
			var room:float=fight.blows[i+1].lands-fight.blows[i].lands
			for clip in [fight.blows[i].stroke,fight.blows[i].answer]:
				assert(Duels.along(clip,room)>=SHEET.COUNT[clip]-1,str(["Cut short",clip,room,SHEET.COUNT[clip]]))
		for side in [-1,1]:
			var before:=Duels.drift(fight,Duel.beat(fight,0.),side)
			assert(before==0.)
			var last:=[]
			for t in Duel.TICKS*8:
				var tick:=t*.125
				if side!=fight.winner and tick>=Duel.deadly(fight):break
				var beat:=Duel.beat(fight,tick)
				var pose:=Duels.stance(fight,beat,side)
				assert(SHEET.COUNT.has(pose[0]) and pose[1]>=0)
				# No picture of a movement that has begun is taken back.
				if last and last[0]==pose[0] and last[2]==beat.x and pose[0] not in ["ready","prowl"]:assert(pose[1]>=last[1])
				last=[pose[0],pose[1],beat.x]
				var way:=Duels.drift(fight,beat,side)
				# The ground won in a push is carried by the drawing until its
				# last picture; then the foot point follows in one go.
				assert(absf(way-before)<=SHEET.PUSH*Duels.DOT+.01)
				before=way
			assert(absf(before)<.01,"They end where they began")
