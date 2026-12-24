extends SceneTree

const Fleet = preload("fleet.gd")
const Pen = preload("brush.gd")
const Frames = Pen.Frames

func check_sheet(sheet, size: Vector2, pivot: Vector2) -> void:
	assert(sheet.SIZE==size*sheet.DENSITY and sheet.PIVOT==pivot*sheet.DENSITY)
	var frame := Rect2(Vector2.ONE,sheet.SIZE-Vector2(2,2))
	assert(sheet.TEXTURES.size()*sheet.PER_BANK==sheet.COLUMNS*sheet.ROWS)
	var areas := []
	for i in sheet.TEXTURES.size():
		var file: String = sheet.TEXTURES[i]
		var first: int = i*sheet.PER_BANK
		assert(Frames.path(sheet,first)==file and Frames.path(sheet,first+sheet.PER_BANK-1)==file)
		var art := Frames.texture(sheet,first)
		assert(art.get_width()<=4096 and art.get_height()<=4096)
		areas.append(Rect2(Vector2.ONE,art.get_size()-Vector2(2,2)))
	assert(sheet.FRAMES.size()==2*sheet.COLUMNS*sheet.ROWS)
	for i in sheet.COLUMNS*sheet.ROWS:
		var cut := Frames.bounds(sheet,i)
		assert(cut.has_area() and frame.encloses(cut))
		var texture: Rect2 = areas[floori(float(i)/sheet.PER_BANK)]
		assert(texture.encloses(Rect2(Frames.origin(sheet,i),cut.size)))
	Frames.release()

# The room for them is added above; the ground stays where it is.
func check_yard(sheet) -> void:
	var above:float=sheet.SIZE.y/sheet.DENSITY-72.
	assert(above>=0. and above<=28.,str([sheet.TEXTURES[0],above]))
	check_sheet(sheet,Vector2(128,72+above),Vector2(64,53+above))

func check_cast(kind:String,sheet) -> void:
	var shop = preload("workshop.gd")
	var team = preload("colleagues.gd")
	var roles := [shop.ROLE[kind]]
	roles.append_array(team.ROLES.get(kind,[]))
	assert(sheet.CAST.size()==roles.size() and roles.size()==preload("../core/assignments.gd").jobs({"ready":true,"kind":kind}).size())
	for role in roles:
		assert(sheet.CAST[role].size()==sheet.PER_BANK and sheet.CAST[role][0]==null)
		for frame in range(1,sheet.PER_BANK):
			if kind=="barracks" and role==18 and frame>=sheet.LEAVING:
				assert(sheet.CAST[role][frame]==null)
				continue
			var foot:Vector2=sheet.CAST[role][frame]
			if frame>1:
				var last:Vector2=sheet.CAST[role][frame-1]
				assert(last.distance_to(foot)<4.5,str([kind,frame,role,last,foot]))
			var sample:Vector2=sheet.PIVOT+(foot-Vector2(0,12))*sheet.DENSITY
			for culture in 4:
				var pose:int=frame+culture*sheet.PER_BANK
				assert(Frames.bounds(sheet,pose).has_point(sample),str([kind,frame,role]))

func check_workers() -> void:
	var craft=preload("craft.gd")
	check_cast("barracks",craft.ARCHERY)
	for kind in craft.YARDS:
		check_cast(kind,craft.YARDS[kind])
	var build = preload("construction.gd").WORKERS
	for part in [96,192]:
		for role in [6,1]:
			for f in 95:assert(build.CAST[role][part+f] is Vector2)
			assert(build.CAST[role][part+95]==null)

# Whoever works anywhere has the dress of that trade, in every pose the
# game asks for, with the hands where the goods and the tools are drawn.
func check_dress(culture:int) -> void:
	var Dress=Pen.Dress
	var sheet=Pen.DRESS[culture]
	check_sheet(sheet,Vector2(48,52),Vector2(24,47))
	var rows:int=Dress.BASE.size()
	var places=preload("../core/workplaces.gd")
	for kind in Dress.KINDS:
		for role in Dress.KINDS[kind]:
			assert(Pen.resident(Pen.dressed(kind,role))==role)
	for kind in places.ROLE.keys()+places.OUTDOORS.keys():
		if kind=="barracks":continue
		assert(Pen.dressed(kind,places.job(kind,0))>=24,kind)
		for role in places.ROLES.get(kind,[]):assert(Pen.dressed(kind,role)>=24,kind)
	for role in preload("brigade.gd").CAST:assert(Pen.dressed("builder",role)>=24)
	for row in rows:
		var role:=Pen.RESIDENTS+row
		var used:={}
		for dir in 8:
			for f in 12:
				var held:=Pen.bearer(role,dir,f)
				assert(not used.has(held))
				used[held]=true
				assert(Frames.bounds(sheet,held).has_area())
				assert(Frames.bounds(Pen.SLEEVES,(culture*rows+row)*96+dir*12+f).has_area())
			for pose in Pen.Pose.size():
				if row>=Dress.OUTDOORS and pose>=Pen.Pose.IDLE:continue
				for f in 8:
					var index:=Pen.body(role,dir,pose,f)
					assert(index<sheet.COLUMNS*sheet.ROWS and not used.has(index),str([row,dir,pose,f]))
					used[index]=true
					if pose==Pen.Pose.LADEN:
						assert(Frames.bounds(sheet,index).has_point(sheet.PIVOT+Pen.palm(culture,role,dir,f)*sheet.DENSITY),str([culture,row,dir,f]))

func check_grips(sheet, culture: int) -> void:
	for f in 8:
		for dir in 8:
			for role in 24:
				for pose in [Pen.Pose.LADEN,Pen.Pose.TOW,Pen.Pose.STRIKE]:
					if pose==Pen.Pose.STRIKE and dir>=2:continue
					var grip:Vector2
					if pose==Pen.Pose.STRIKE:
						grip=Pen.Hands.STRIKE[f]*Vector2(-1 if dir==1 else 1,1)
					else:
						var track:Array=Pen.Hands.TOW if pose==Pen.Pose.TOW else Pen.Hands.LADEN
						grip=Pen.palm(culture,role,dir,f,track)
					var cut:=Frames.bounds(sheet,Pen.body(role,dir,pose,f))
					assert(cut.has_point(sheet.PIVOT+grip*sheet.DENSITY),str([culture,pose,f,dir,role,grip]))

class Large:
	# Two packed origins carrying high bits for all four measurements.
	const FRAMES := [(1027<<16)|(3<<12)|305,0x15133f02,(6<<16)|(12<<12)|4094,0x0b02122a]

func _init() -> void:
	var turn:=Frames._plane
	for scale in [1.,Frames.SMALL]:
		Frames._plane=Transform2D(0.,Vector2.ONE*scale,0.,Vector2(12.,-7.))
		var parcel:=Frames.local_width(Pen.PARCEL_WIDTH)
		assert(is_equal_approx(parcel*scale,16.))
	Frames._plane=turn
	var grove=preload("grove.gd")
	check_sheet(preload("forestry.gd").CHOP,Vector2(80,64),Vector2(40,49))
	check_sheet(Pen.NATURE,Vector2(128,160),Vector2(64,128))
	check_sheet(Pen.STONE,Vector2(108,96),Vector2(54,68))
	check_sheet(grove.STANDING,Vector2(160,160),Vector2(80,132))
	Frames.prepare(grove.FALL,0)
	Frames.prepare(grove.FALL,1)
	if DisplayServer.get_name()=="headless":
		assert(Frames._loading.is_empty() and Frames._ready_art.keys()==[Frames.path(grove.FALL,0)])
	else:
		assert(Frames._loading.size()==1 and Frames._ready_art.is_empty())
	var falling := Frames.texture(grove.FALL,3)
	assert(Frames._loading.is_empty() and falling==Frames.texture(grove.FALL,0))
	Frames.prepare(grove.FALL,0)
	assert(Frames._loading.is_empty())
	# Quit or change island while a tree is still standing.
	Frames.prepare(grove.FALL,grove.FALL.PER_BANK)
	Frames.release()
	assert(Frames._loading.is_empty() and Frames._ready_art.is_empty())
	check_sheet(grove.FALL,Vector2(240,208),Vector2(70,138))
	assert(grove.Trees.NAMES.size()==grove.TYPES)
	assert(grove.STANDING.PER_BANK==4*grove.MODELS and grove.FALL.PER_BANK==64*grove.FORMS)
	assert(grove.FALL.ROWS==grove.MODELS*8)
	check_workers()
	assert(Frames.origin(Large,0)==Vector2(305,1027))
	assert(Frames.bounds(Large,0)==Rect2(258,319,19,21))
	assert(Frames.origin(Large,1)==Vector2(4094,6))
	assert(Frames.bounds(Large,1)==Rect2(42,18,258,267))
	var inn=preload("craft.gd")
	for kind in inn.SECOND:
		for sheet in inn.SECOND[kind]:
			assert(sheet.PER_BANK==inn.YARDS[kind].PER_BANK)
			check_sheet(sheet,Vector2(128,72),Vector2(64,53))
		assert(inn.SECOND[kind][0].CAST==inn.YARDS[kind].CAST)
	for herd in preload("craft.gd").ANIMALS.values():
		check_sheet(herd,Vector2(128,72),Vector2(64,53))
	# Some work reaches higher than the common picture: the windlass of the
	# well, the donkey behind the mill, the staff in the olive tree, the sieve
	# on its poles, the brewer on his step, the hooks of butcher and saddler.
	for kind in preload("craft.gd").HELD:
		var paused=preload("craft.gd").HELD[kind]
		assert(paused.TEXTURES.size() in [1,Pen.HOUSES.size()])
		assert(paused.PER_BANK==preload("craft.gd").YARDS[kind].PER_BANK)
		assert(paused.SIZE==preload("craft.gd").YARDS[kind].SIZE)
		check_yard(paused)
	for sheet in inn.YARDS.values()+[inn.ARCHERY,preload("construction.gd").WORKERS]:
		check_yard(sheet)
	check_sheet(preload("tracker.gd").FLIGHT,Vector2(28,16),Vector2(20,8))
	for sheet in [preload("tracker.gd").HANDS,preload("nursery.gd").HANDS]:
		check_sheet(sheet,Vector2(80,64),Vector2(40,49))
	assert(Pen.GOODS.get_size()==Vector2(4,Pen.ITEMS.size()/4.0)*Pen.ICON)
	for good in preload("../core/catalog.gd").GOODS:
		assert(Pen.ITEMS.count(good)==1,good)
	assert(Pen.FLAGS.get_size()==Vector2(96*8,96*Pen.HOUSES.size()))
	assert(Pen.MULES.get_size()==Vector2(128*24,112*16))
	var tether = preload("../art/tether.gd")
	for points in [tether.RING,tether.MUZZLE]:
		assert(points.size()==24*16)
		for index in points.size():
			var left: bool = floori(index/24.0)%2==1
			# Coming or going, the head is in the middle.
			if floori(index/24.0) in [10,11,14,15]:assert(absf(points[index].x)<5.)
			else:assert((points[index].x<0)==left)
			assert(points[index].y<0 and Rect2(-31,-44,62,54).has_point(points[index]))
	assert(tether.SADDLE.size()==24*16 and tether.SADDLE.all(func(p):return absf(p.x)<6. and p.y<-20. and p.y>-36.))
	check_sheet(preload("pack.gd").DRIVERS,Vector2(48,52),Vector2(24,44))
	check_sheet(preload("breaks.gd").PEOPLE,Vector2(48,52),Vector2(24,44))
	check_sheet(preload("porches.gd").PEOPLE,Vector2(64,56),Vector2(32,46))
	for gear in [Fleet.GEAR,preload("slipway.gd").GEAR]:
		check_sheet(gear,Vector2(80,64),Vector2(40,49))
	check_sheet(Fleet.BUILD,Fleet.FRAME,Fleet.PIVOT)
	assert(Fleet.BUILD.PER_BANK==144 and Fleet.BUILD.TEXTURES.size()==2*Pen.HOUSES.size())
	assert(Fleet.BUILD.TACKLES.size()==128*Pen.HOUSES.size())
	for i in Fleet.BUILD.TACKLES.size():
		var pin=Fleet.BUILD.TACKLES[i]
		var frame:=i%64
		if pin==null:
			assert(frame<8)
			continue
		var art:=floori(i/64.)*Fleet.BUILD.PER_BANK+64+frame
		assert(Frames.bounds(Fleet.BUILD,art).has_point(Fleet.BUILD.PIVOT+pin*2))
	for sheet in Fleet.FLEETS:
		check_sheet(sheet,Fleet.FRAME,Fleet.PIVOT)
		assert(sheet.COLUMNS==8 and sheet.ROWS==Fleet.Stage.size()*2)
	for team in [preload("porters.gd").BODIES,preload("porters.gd").ARMS,preload("games.gd").PEOPLE]:
		check_sheet(team,Vector2(48,48),Vector2(24,43))
	check_sheet(preload("hearth.gd").PLUMES,Vector2(72,72),Vector2(19,65))
	check_sheet(preload("doors.gd").Leaves,Vector2(24,50),Vector2(12,42))
	check_sheet(preload("../art/stockwood_atlas.gd"),Vector2(64,40),Vector2(32,20))
	check_sheet(preload("freight.gd").CARGO,Vector2(72,68),Vector2(36,34))
	check_sheet(preload("construction.gd").CLIMBERS,Vector2(48,52),Vector2(24,43))
	check_sheet(preload("../art/builders_atlas.gd"),Vector2(64,58),Vector2(32,49))
	check_sheet(preload("stockyard.gd").Supply,Vector2(44,40),Vector2(22,32))
	var kit = preload("construction.gd").KIT
	check_sheet(kit,Vector2(176,184),Vector2(88,132))
	assert(kit.COLUMNS==8 and kit.ROWS==6)
	for i in 24:
		assert(Frames.bounds(kit,i)==Frames.bounds(kit,i+24))
	check_sheet(Pen.BELL,Vector2(24,20),Vector2(12,5))
	check_sheet(Pen.LINES,Vector2(104,64),Vector2(52,45))
	check_sheet(Pen.STANDARDS,Vector2(28,24),Vector2(2,20))
	var poles := {}
	for site in Pen.Measurements.MASTS:
		var nation := floori(float(site)/Pen.Measurements.STRIDE)
		var outline := Pen.silhouette(Pen.TYPES[site%Pen.Measurements.STRIDE],nation)
		for mast in Pen.Measurements.MASTS[site]:
			assert(not poles.has(mast.z))
			poles[mast.z]=true
			for phase in 8:
				var cut := Frames.bounds(Pen.STANDARDS,mast.z*8+phase)
				var point := Vector2(mast.x,mast.y)+(cut.position-Pen.STANDARDS.PIVOT)/2
				assert(outline.encloses(Rect2(point,cut.size/2)))
	assert(poles.size()==Pen.STANDARDS.ROWS)
	check_sheet(Pen.LAMPLIGHT,Vector2(272,284),Vector2(152,228))
	for culture in Pen.FACADES.size():
		var sheet = Pen.FACADES[culture]
		check_sheet(sheet,Vector2(272,284),Vector2(152,228))
		assert(sheet.DENSITY==2)
		for i in Pen.TYPES.size():
			# The places of the two buildings that are gone stay empty.
			if not Pen.TYPES[i]:continue
			var bounds := Frames.bounds(sheet,i)
			var pivot := Vector2(152,188 if Pen.TYPES[i]=="sails" else 228)
			var visible := Rect2(bounds.position/2-pivot,bounds.size/2)
			assert(Pen.Measurements.BOUNDS[culture*Pen.TYPES.size()+i]==visible)
	for culture in Pen.PEOPLE.size():
		var sheet = Pen.PEOPLE[culture]
		check_sheet(sheet,Vector2(48,52),Vector2(24,47))
		assert(sheet.DENSITY==2)
		check_grips(sheet,culture)
		var cells := {}
		for role in 24:
			for dir in 8:
				for pose in Pen.Pose.size():
					for f in 8:
						var index := Pen.body(role,dir,pose,f)
						assert(index>=0 and index<sheet.COLUMNS*sheet.ROWS)
						assert(not cells.has(index))
						cells[index] = true
		assert(cells.size()==sheet.COLUMNS*sheet.ROWS)
		check_dress(culture)
	print("PASS complete pose banks, correct pivots and sampling within trimmed textures")
	quit()
