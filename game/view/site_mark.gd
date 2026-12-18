extends RefCounted

# A cottage, a tall guildhall a pair of towers and a domed court. The roofs are
# distinguishable in silhouette, including on the smallest site cards.
const SHAPES:=[
	[],
	[
		".....o.....",
		"....oho....",
		"...ohhaoo..",
		"..ohhaaso..",
		".ohhaaasso.",
		"ohhaaaassso",
		".ossssssso.",
		".owwddwwbo.",
		".owwddwwbo.",
		".obbddbbbo.",
		".ooooooooo.",
	],[
		"......o...oo.",
		".....oho..obo",
		"....ohhaooobo",
		"...ohhhaaaaso",
		"..ohhhhaaaaso",
		".ohhhhaaaasso",
		"oohssssssoooo",
		".owwdwwdwbbo.",
		".owwdwwdwbbo.",
		".obbbbbbbbbo.",
		".owwddwwwdbo.",
		".owwddwwwdbo.",
		".ooooooooooo.",
	],[
		".......o.......",
		"......ohhoo....",
		"......oaaao....",
		"......oo.......",
		".oo.oo.o.oo.oo.",
		"ohhohhooohoohho",
		"oaaaaaassaaaaao",
		".ossssohosssso.",
		".owdwbaaabwdwo.",
		".owdwbsssbwdwo.",
		".obbbwwwwwbbbo.",
		".owwwbdddbwwwo.",
		".owdwdddddwdwo.",
		".obbbdddddbbbo.",
		".ooooooooooooo.",
	],[
		"........o........",
		".......oho.......",
		"......ohhao......",
		".....ohhaaao.....",
		"..o.ohhhaaaao.o..",
		".ohohhaaaaassobo.",
		".oaoooooooooooso.",
		"ohhooowwwwwooosso",
		"ohaowwwooowwwosso",
		"osoowooooooowooso",
		".owowwodddowwowo.",
		".owowwodddowwowo.",
		".owowwodddowwowo.",
		".obobbodddobbobo.",
		".ooooooooooooooo.",
		"oowwwwwwwwwwwwwoo",
		"ooooooooooooooooo",
	]
]
const ROOFS:=[[],["ccffdf","61d99d","22816f"],["fffbc0","ffbf53","bd632e"],["fff5ff","c2acff","7256ac"],["fff6c1","ff806f","b53c52"]]
static var textures:={}

static func texture(category:int) -> Texture2D:
	if not textures.has(category):
		var rows:Array=SHAPES[category]
		var roof:Array=ROOFS[category]
		var paint:={"o":"122535","d":"2c3949","b":"bc8d58","w":"fff2c3","h":roof[0],"a":roof[1],"s":roof[2]}
		var image:=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
		for y in rows.size():
			var line:String=rows[y]
			assert(line.length()==image.get_width())
			for x in line.length():
				if line[x]!=".":image.set_pixel(x,y,Color(paint[line[x]]))
		textures[category]=ImageTexture.create_from_image(image)
	return textures[category]

static func rect(pos:Vector2,category:int,zoom:float,card:=false) -> Rect2:
	var pixels:=1.6 if card else clampf(zoom*1.65,1.3,2.4)/zoom
	var size:Vector2=Vector2.ONE*SHAPES[category].size()*pixels
	var centre:=pos if card else pos-Vector2(0,size.y*.5+2.5/zoom)
	return Rect2((centre-size*.5).round(),size)

static func draw(on:CanvasItem,pos:Vector2,category:int,zoom:float,card:=false) -> void:
	if category<=0:return
	var box:=rect(pos,category,zoom,card)
	if not card:
		on.draw_set_transform(pos,0.,Vector2(1.,.32))
		on.draw_circle(Vector2.ZERO,box.size.x*.47,Color("1324339c"))
		on.draw_circle(Vector2.ZERO,box.size.x*.24,Color("fff0bcaa"))
		on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect(texture(category),box,false)
