extends "../tests/play_scene.gd"

const Plan=preload("../tests/fairgrounds.gd")
const Guests=preload("guests.gd")
const Fair=Guests.Fair
const Way=Guests.Way
var samples:=0
var peak:=0.

func run() -> void:
	start()
	for i in 4:
		await visit(i)
	print("PASS two visitors out and back on four streets and four entry sides at %d samples, peak step %.2f px, close camera and reload"%[samples,peak])
	await finish()

func visit(culture: int) -> void:
	game.hidden_ui=false
	game.reset_tools()
	var sim=game.Sim.new()
	var pair:=Plan.neighbours(sim,culture,culture%2==0,G.STEPS[culture])
	var site: int=pair.site
	var s: Dictionary=sim.s
	assert(s.sites[site].facing==G.STEPS[culture])
	game.replace_game(sim,G.pos(site),1.5)
	game.set_speed(0)
	assert(Fair.request(sim,site,pair.guest)=="")
	Plan.Partner.add(sim,Fair.EVENTS[pair.guest].cost)
	assert(Plan.Shift.until(sim,func():return s.fair.stage=="arriving",3500))
	game.act("inspect/"+str(site))
	var f: Dictionary=s.fair
	var n:=str(culture)
	var start:=G.pos(pair.cell)+Guests.host(s.tick*sim.STEP)
	assert(Guests.position(s,0,s.tick).distance_to(start)<.03)
	await frame(n+"-arrival")
	hit("watch")
	game.hidden_ui=true
	var distance: int=Fair.duration(f)
	var home:int=Fair.duration(f,"leaving")
	var old:=[Vector2.INF,Vector2.INF]
	var passed:=[false,false]
	var indoors:=[0,0]
	var before: Vector2=game.center
	for j in distance+home+Fair.SECONDS*sim.HZ-1:
		assert(s.fair==f and Guests.away(s,pair.cell))
		# A tick is 0.3 seconds: 18 frames at 60 Hz.
		for q in 18:
			var moment: float=s.tick+q/18.
			for i in 2:
				var p:=Guests.position(s,i,moment)
				if old[i]!=Vector2.INF:
					var d:=p.distance_to(old[i])
					assert(d<3.8,str([i,d,moment,f.stage,p,old[i],s.sites[site].facing]))
					peak=maxf(peak,d)
				old[i]=p
				if p.distance_to(G.pos(site)+Way.Doors.entry(s,site))<2:passed[i]=true
				if p.is_equal_approx(G.pos(site)+Way.Doors.entry(s,site)):indoors[i]+=1
				samples+=1
		if j in [4,floori(distance/3.),distance-18,distance+95,distance+Fair.SECONDS*sim.HZ+22,distance+home+Fair.SECONDS*sim.HZ-15]:
			var label:=n+"-"+str(j)
			await frame(label)
			if f.stage!="open":
				var centre:=Guests.centre(s,0)
				assert((game.center-Vector2(39,-24)).distance_to(centre)<1 and game.close_up)
				assert(game.world.life.sight.has_area())
			assert(game.center!=before)
			before=game.center
			if j==floori(distance/3.) or j==distance+95:
				var during: bool=j==distance+95
				if during:assert(f.stage=="open" and s.sites[site].progress>0)
				game.act("watch")
				game.center=Guests.centre(s,0)
				game.magnification=2.2
				var stamp:=n+"-music" if during else n
				await frame(stamp+"-still")
				await restore_shot(stamp+"-still",stamp+"-restored")
				assert(game.sim.s==s)
				sim=game.sim
				s=sim.s
				f=s.fair
				game.act("inspect/"+str(site))
				game.act("watch")
		if j==distance+164:
			assert(f.stage=="open" and s.sites[site].progress>15.)
			await frame(n+"-toast")
		sim.advance()
	assert(indoors.min()>=12)
	assert(passed==[true,true] and not s.has("fair") and not Guests.away(s,pair.cell))
	assert(old[0].distance_to(G.pos(pair.cell)+Guests.host(s.tick*sim.STEP))<3.8)
	await frame(n+"-home")
	assert(game.center.distance_to(G.pos(site)+Vector2(39,-11))<1)
