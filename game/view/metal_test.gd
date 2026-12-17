extends "../tests/workbench.gd"

func origin(kind:String,culture:int,id:String,repetition:int) -> Vector2:
	var bench:Dictionary=Pen.Measurements.BENCHES[kind]
	if id=="fire" or (kind=="kiln" and id=="rake"):
		var mouth:Vector2=Pen.Measurements.HEARTHS[kind][culture]
		assert(mouth.x<0 and mouth.y<16)
		return mouth
	var pin:Vector2=bench[id]
	if kind=="kiln" and id=="sift":pin=Vector2([-18,-2,14][repetition],[2,5,8][repetition])
	return bench.at+pin

func completed(kind:String,units:int,sounds:Array) -> void:
	match kind:
		"kiln":
			assert(units==3 and sounds==["planks","fire","rake","rake","rake","rake","fire","sift","sift","sift"])
		_:assert(false,kind)

func run() -> void:
	await compare(["kiln"])
