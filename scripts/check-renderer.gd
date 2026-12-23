extends SceneTree

# Exercise the engine in a fresh process. Old Godot releases could give a
# canvas buffer the same generation used by empty slots in other RID owners.
# Reaching this boundary by drawing a town takes hours. Only the last few
# IDs need to belong to real objects. Never forge or free an unrelated RID.
const RESERVED := 0x7fffffff

func _initialize() -> void:
	var start := rid_allocate_id()
	if start < 0 or start >= RESERVED - 32:
		push_error("Run the renderer check in a fresh process")
		quit(1)
		return
	for i in RESERVED - start - 32:
		rid_allocate_id()
	var previous := 0
	for i in 64:
		var item := RenderingServer.canvas_item_create()
		var generation := item.get_id() >> 32
		RenderingServer.free_rid(item)
		if generation == RESERVED:
			push_error("Canvas item received the reserved RID validator 0x7fffffff")
			quit(1)
			return
		if previous == RESERVED - 1 and generation == 1:
			print("PASS renderer skipped the reserved RID validator")
			quit()
			return
		previous = generation
	push_error("Did not observe the canvas resource counter roll over")
	quit(1)
