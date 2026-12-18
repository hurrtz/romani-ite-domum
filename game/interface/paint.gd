extends Control

const Pen = preload("../view/brush.gd")
const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const INK := Color("141e21")
const SHADOW := Color("0d171aad")
const DEEP := Color("142b30")
const OCEAN := Color("203e41")
const JADE := Color("29615b")
const LINE := Color("56716a")
const IVORY := Color("fff1cb")
const GOLD := Color("f6c76c")
const BRASS := Color("bd8a49")
const FAINT := Color("b4c5b7")
const MINT := Color("93dbab")
const ORANGE := Color("ff9c6e")
const L := HORIZONTAL_ALIGNMENT_LEFT
const C := HORIZONTAL_ALIGNMENT_CENTER
const R := HORIZONTAL_ALIGNMENT_RIGHT

var normal := SystemFont.new()
var heavy := SystemFont.new()
var display := SystemFont.new()
var pointer := Vector2(-1, -1)
var hits := []
var hint := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for font in [normal, heavy]:
		font.font_names = PackedStringArray(["Avenir Next", "Verdana", "DejaVu Sans"])
	heavy.font_weight = 650
	display.font_names = PackedStringArray(["Georgia", "Palatino", "DejaVu Serif"])
	display.font_weight = 700

func length_of(words: String, pt := 16, font: Font = null) -> float:
	var face := normal if not font else font
	return face.get_string_size(words, L, -1, pt).x

# Only narrow shelf slots abbreviate stock. Round down so the display
# never promises more goods than are available.
static func shelf_count(n: int) -> String:
	if n<10000:return str(n)
	if n<1000000:return "%dk"%floori(n/1000.0)
	if n<1000000000:return "%dM"%floori(n/1000000.0)
	return "%dB"%floori(n/1000000000.0)

func write(words: String, x: float, y: float, pt := 16, tint := IVORY, font: Font = null, align := L, width := -1.0) -> void:
	var face := normal if not font else font
	var origin := Vector2(x, y).round()
	draw_string(face, origin, words, align, width, pt, tint)

func centered(words: String, rect: Rect2, pt := 16, tone := IVORY, face: Font = null) -> void:
	var font := heavy if not face else face
	write(words, rect.position.x, rect.get_center().y + (font.get_ascent(pt) - font.get_descent(pt)) / 2, pt, tone, font, C, rect.size.x)

func lines(words: String, x: float, y: float, width: float, pt := 16, tone := FAINT, spacing := 21.0) -> float:
	var line := ""
	for word in words.split(" "):
		var next := line + " " + word if line != "" else word
		if length_of(next, pt) > width and line != "":
			write(line, x, y, pt, tone)
			line = word
			y += spacing
		else:
			line = next
	write(line, x, y, pt, tone)
	return y + spacing

func plate(rect: Rect2, fill: Color, cut := 5.0) -> void:
	var a := rect.position.round()
	var b := rect.end.round()
	draw_colored_polygon(PackedVector2Array([
		a + Vector2(cut, 0), Vector2(b.x-cut, a.y), Vector2(b.x, a.y+cut),
		b - Vector2(0, cut), b - Vector2(cut, 0), Vector2(a.x+cut,b.y),
		Vector2(a.x,b.y-cut), a + Vector2(0, cut)
	]), fill)

func border(rect: Rect2, tone := DEEP, fancy := false) -> void:
	plate(Rect2(rect.position + Vector2(0, 4), rect.size), SHADOW, 7)
	plate(rect, INK, 7)
	plate(rect.grow(-2), BRASS if fancy else Color("958059"), 6)
	plate(rect.grow(-3), INK, 5)
	plate(rect.grow(-5), tone, 4)
	draw_line(rect.position + Vector2(9, 5), Vector2(rect.end.x - 9, rect.position.y + 5), Color("63827790"))
	if fancy:
		for i in [rect.position.x+9, rect.end.x-9]:
			for j in [rect.position.y+9, rect.end.y-9]:
				draw_circle(Vector2(i, j), 3, INK)
				draw_circle(Vector2(i, j), 2, BRASS)
				draw_circle(Vector2(i-1, j-1), 1, GOLD)

func progress_bar(box: Rect2, ratio: float, tint := GOLD) -> void:
	draw_rect(box, INK)
	draw_rect(box.grow(-1), OCEAN)
	var length := roundf((box.size.x - 2) * clampf(ratio, 0.0, 1.0))
	if length > 0:
		draw_rect(Rect2(box.position + Vector2.ONE, Vector2(length, box.size.y - 2)), tint)
		draw_rect(Rect2(box.position + Vector2.ONE, Vector2(length, 1)), Color("fff6b886"))

func register(box: Rect2, command: String, title := "") -> bool:
	hits.append([box, command, title])
	return box.has_point(pointer)

func hit(point: Vector2) -> String:
	for i in range(hits.size()-1, -1, -1):
		if hits[i][0].has_point(point):
			return hits[i][1]
	return ""

func tip() -> String:
	for i in range(hits.size()-1, -1, -1):
		if hits[i][0].has_point(pointer):
			return hits[i][2]
	return ""

func button(box: Rect2, caption: String, command: String, selected := false, title := "", icon := "", pt := 16) -> void:
	var hot := register(box, command, title)
	plate(box, GOLD if selected else (BRASS if hot else LINE), 4)
	plate(box.grow(-1), Color("884e28") if selected else (JADE if hot else OCEAN), 3)
	if selected:
		draw_line(box.position + Vector2(5, 2), Vector2(box.end.x-5, box.position.y+2), Color("e8a446"))
	if icon != "":
		Pen.icon(self, icon, Vector2(box.position.x + 22, box.get_center().y), 28)
		box.position.x += 32
		box.size.x -= 36
	centered(caption, box, pt, GOLD if hot and not selected else IVORY)

func window(rect: Rect2, title: String, command := "close") -> void:
	register(rect, "block")
	border(rect, DEEP, true)
	write(title, rect.position.x + 24, rect.position.y + 42, 26, IVORY, display)
	button(Rect2(rect.end.x - 54, rect.position.y + 15, 36, 36), "×", command, false, "Close  ·  Esc", "", 25)
	draw_line(rect.position + Vector2(21,62), Vector2(rect.end.x - 21,rect.position.y+62), LINE)

func tooltip(words: String, point: Vector2, tone := IVORY) -> void:
	if words.is_empty():
		return
	var w := ceilf(length_of(words, 15, heavy)) + 30.0
	var x := clampf(point.x + 14, 8, size.x - w - 8)
	var y := point.y + 24 if point.y < size.y - 80 else point.y - 55
	var box := Rect2(x, y, w, 37)
	plate(box, INK, 5)
	plate(box.grow(-1), DEEP, 4)
	centered(words, box, 15, tone)
