extends "../tests/workbench.gd"

func origin(kind:String,culture:int,id:String,repetition:int) -> Vector2:
	var bench:Dictionary=Pen.Measurements.BENCHES[kind]
	if kind=="mint" and id=="coins" and repetition==1:return bench.at+Vector2(32,-16)
	if (kind!="mint" and id=="fire") or (kind=="pan" and id=="water") or (kind=="kiln" and id=="rake"):
		var mouth:Vector2=Pen.Measurements.MACHINES[kind][culture]
		assert(mouth.x<0 and mouth.y<16)
		return mouth
	var pin:Vector2=bench[id]
	if kind=="kiln" and id=="sift":pin=Vector2([-18,-2,14][repetition],[2,5,8][repetition])
	if kind=="mine":
		if id=="pail":return Vector2([-35.5,-8.5,-10.5,-33.5][culture],[-7,-7,-7,-5.5][culture])
		if id=="sift":pin=Vector2(11,7) if repetition==0 else Vector2(28,8)
	if kind=="smith" and id=="planks":pin=Vector2(24,-5) if repetition==0 else Vector2(42,0)
	if kind=="glassworks" and id=="crystal":pin=Vector2(24,-9)+Vector2(6,4)*repetition
	return bench.at+pin

func completed(kind:String,units:int,sounds:Array) -> void:
	match kind:
		"kiln":
			assert(units==3 and sounds==["planks","fire","rake","rake","rake","rake","fire","sift","sift","sift"])
		"mine":
			var batch:=["winch","pail","granite","granite","granite","sift"]
			assert(units==2 and sounds==batch+batch)
		"foundry":
			assert(units==1 and sounds==["fire","fire","pour","sizzle","anvil"])
		"smith":
			var unit:=["fire","anvil","anvil","anvil","anvil","hammer","planks"]
			assert(units==2 and sounds==unit+unit)
		"pan":
			assert(units==1 and sounds==["water","sift","sift","water","sift","sift","coins"])
		"mint":
			assert(units==2 and sounds==["fire","hammer","coins","fire","hammer","coins"])
		"glassworks":
			var pane:=["fire","breath","scrape","crystal"]
			assert(units==3 and sounds==pane+pane+pane)
		_:assert(false,kind)

func run() -> void:
	await compare(["kiln","mine","foundry","smith","pan","mint","glassworks"])
